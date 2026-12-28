-- ============================================================================
-- SIPERFAS CWE / HI TEK CWE — Initial PostgreSQL Schema (Supabase)
-- Target: Relational integrity, automatic maintenance_history, >= 100 concurrent tx
-- ============================================================================

-- 1. Sequence untuk penomoran tiket atomik (anti-race condition)
CREATE SEQUENCE IF NOT EXISTS public.tiket_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 10;

CREATE OR REPLACE FUNCTION public.generate_nomor_tiket()
RETURNS TEXT
LANGUAGE plpgsql
AS $$
DECLARE
    seq_val BIGINT;
BEGIN
    seq_val := nextval('public.tiket_seq');
    RETURN '#CWE-' || to_char(CURRENT_DATE, 'YYYY') || '-' || lpad(seq_val::TEXT, 4, '0');
END;
$$;

-- 2. Profil Pengguna (terhubung ke auth.users Supabase)
CREATE TABLE IF NOT EXISTS public.users_profile (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    nim_nip TEXT UNIQUE NOT NULL,
    nama_lengkap TEXT NOT NULL,
    no_telepon TEXT NOT NULL,
    role TEXT NOT NULL DEFAULT 'pelapor'
        CHECK (role IN ('pelapor', 'teknisi', 'admin_ga')),
    spesialisasi TEXT
        CHECK (spesialisasi IS NULL OR spesialisasi IN ('fisik_sipil', 'utilitas')),
    poin INTEGER NOT NULL DEFAULT 0,
    comfort_mode BOOLEAN NOT NULL DEFAULT false,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 3. Master Lokasi & Aset Kampus (Gedung -> Lantai -> Ruangan -> Fasilitas)
CREATE TABLE IF NOT EXISTS public.gedung (
    id BIGSERIAL PRIMARY KEY,
    kode_gedung TEXT UNIQUE NOT NULL,
    nama_gedung TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.lantai (
    id BIGSERIAL PRIMARY KEY,
    gedung_id BIGINT NOT NULL REFERENCES public.gedung(id) ON DELETE CASCADE,
    nama_lantai TEXT NOT NULL,
    urutan INTEGER NOT NULL DEFAULT 1,
    UNIQUE (gedung_id, nama_lantai)
);

CREATE TABLE IF NOT EXISTS public.ruangan (
    id BIGSERIAL PRIMARY KEY,
    lantai_id BIGINT NOT NULL REFERENCES public.lantai(id) ON DELETE CASCADE,
    kode_ruangan TEXT UNIQUE NOT NULL,
    nama_ruangan TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS public.fasilitas (
    id BIGSERIAL PRIMARY KEY,
    ruangan_id BIGINT NOT NULL REFERENCES public.ruangan(id) ON DELETE CASCADE,
    kode_inventaris TEXT UNIQUE NOT NULL,
    nama_aset TEXT NOT NULL,
    merek_spesifikasi TEXT,
    tahun INTEGER,
    jumlah INTEGER NOT NULL DEFAULT 1 CHECK (jumlah > 0),
    kategori TEXT NOT NULL CHECK (
        kategori IN (
            'AC',
            'Listrik & Air',
            'Proyektor / AV Kelas',
            'Komputer & Lab',
            'Perabot & Bangunan',
            'Workshop',
            'Area Luar'
        )
    ),
    kondisi TEXT NOT NULL DEFAULT 'Baik',
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 4. Transaksi Laporan Kerusakan
CREATE TABLE IF NOT EXISTS public.laporan (
    id BIGSERIAL PRIMARY KEY,
    nomor_tiket TEXT UNIQUE NOT NULL DEFAULT public.generate_nomor_tiket(),
    pelapor_id UUID NOT NULL REFERENCES public.users_profile(id),
    teknisi_id UUID REFERENCES public.users_profile(id),
    ruangan_id BIGINT NOT NULL REFERENCES public.ruangan(id),
    fasilitas_id BIGINT REFERENCES public.fasilitas(id),
    kategori TEXT NOT NULL CHECK (
        kategori IN (
            'AC',
            'Listrik & Air',
            'Proyektor / AV Kelas',
            'Komputer & Lab',
            'Perabot & Bangunan',
            'Workshop',
            'Area Luar'
        )
    ),
    judul TEXT NOT NULL,
    deskripsi TEXT NOT NULL,
    urgensi TEXT NOT NULL DEFAULT 'Normal'
        CHECK (urgensi IN ('Normal', 'Mengganggu Aktivitas', 'Darurat/Bahaya')),
    status TEXT NOT NULL DEFAULT 'Dilaporkan'
        CHECK (status IN ('Dilaporkan', 'MintaFoto', 'Ditolak', 'Diverifikasi', 'Diproses', 'Selesai')),
    sub_status TEXT
        CHECK (sub_status IS NULL OR sub_status IN ('Sedang Dikerjakan', 'Menunggu Suku Cadang')),
    estimasi_menit INTEGER CHECK (estimasi_menit IS NULL OR estimasi_menit > 0),
    jadwal_mulai TIMESTAMPTZ,
    catatan_admin TEXT,
    catatan_lapangan TEXT,
    foto_before_url TEXT,
    foto_after_url TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    started_at TIMESTAMPTZ,
    completed_at TIMESTAMPTZ,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 5. Anti-Duplikasi: Ikut Pantau (+1 Dukungan)
CREATE TABLE IF NOT EXISTS public.laporan_pendukung (
    id BIGSERIAL PRIMARY KEY,
    laporan_id BIGINT NOT NULL REFERENCES public.laporan(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES public.users_profile(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (laporan_id, user_id)
);

-- 6. Log Perubahan Status Tiket
CREATE TABLE IF NOT EXISTS public.laporan_log (
    id BIGSERIAL PRIMARY KEY,
    laporan_id BIGINT NOT NULL REFERENCES public.laporan(id) ON DELETE CASCADE,
    actor_id UUID REFERENCES public.users_profile(id),
    status_lama TEXT,
    status_baru TEXT NOT NULL,
    catatan TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 7. Pengajuan Pembelian Suku Cadang (Saat Stok Gudang Kosong)
CREATE TABLE IF NOT EXISTS public.pengadaan_sukucadang (
    id BIGSERIAL PRIMARY KEY,
    laporan_id BIGINT NOT NULL REFERENCES public.laporan(id) ON DELETE CASCADE,
    nama_barang TEXT NOT NULL,
    jumlah INTEGER NOT NULL DEFAULT 1 CHECK (jumlah > 0),
    status_pengadaan TEXT NOT NULL DEFAULT 'diajukan'
        CHECK (status_pengadaan IN ('diajukan', 'disetujui', 'tersedia')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 8. Rekam Jejak Pemeliharaan Otomatis (Pengganti Rekap Excel Manual)
CREATE TABLE IF NOT EXISTS public.maintenance_history (
    id BIGSERIAL PRIMARY KEY,
    laporan_id BIGINT UNIQUE NOT NULL REFERENCES public.laporan(id) ON DELETE CASCADE,
    ruangan_id BIGINT NOT NULL REFERENCES public.ruangan(id),
    fasilitas_id BIGINT REFERENCES public.fasilitas(id),
    teknisi_id UUID REFERENCES public.users_profile(id),
    durasi_menit INTEGER,
    suku_cadang_diganti TEXT,
    foto_before_url TEXT,
    foto_after_url TEXT,
    tanggal_selesai TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 9. Ulasan Kepuasan Pelapor
CREATE TABLE IF NOT EXISTS public.ulasan (
    id BIGSERIAL PRIMARY KEY,
    laporan_id BIGINT UNIQUE NOT NULL REFERENCES public.laporan(id) ON DELETE CASCADE,
    pelapor_id UUID NOT NULL REFERENCES public.users_profile(id),
    rating INTEGER NOT NULL CHECK (rating BETWEEN 1 AND 5),
    komentar TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ============================================================================
-- Indeks Performa & Pencegahan Duplikasi Tiket Aktif
-- ============================================================================
CREATE INDEX IF NOT EXISTS idx_laporan_status ON public.laporan(status);
CREATE INDEX IF NOT EXISTS idx_laporan_teknisi ON public.laporan(teknisi_id);
CREATE INDEX IF NOT EXISTS idx_laporan_pelapor ON public.laporan(pelapor_id);
CREATE INDEX IF NOT EXISTS idx_laporan_created_at ON public.laporan(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_fasilitas_ruangan ON public.fasilitas(ruangan_id);
CREATE INDEX IF NOT EXISTS idx_maintenance_history_tanggal ON public.maintenance_history(tanggal_selesai DESC);

-- Menjamin tidak ada 2 tiket aktif pada ruangan & kategori yang sama (aman untuk 100 tx paralel)
CREATE UNIQUE INDEX IF NOT EXISTS uq_laporan_aktif_ruangan_kategori
    ON public.laporan (ruangan_id, kategori)
    WHERE status IN ('Dilaporkan', 'MintaFoto', 'Diverifikasi', 'Diproses');

-- ============================================================================
-- Trigger Otomatis: Timestamp, Log Status & Maintenance History
-- ============================================================================
CREATE OR REPLACE FUNCTION public.handle_laporan_timestamps()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    NEW.updated_at := now();

    IF NEW.status = 'Diproses' AND (OLD.status IS DISTINCT FROM 'Diproses') AND NEW.started_at IS NULL THEN
        NEW.started_at := now();
        IF NEW.sub_status IS NULL THEN
            NEW.sub_status := 'Sedang Dikerjakan';
        END IF;
    END IF;

    IF NEW.status = 'Selesai' AND (OLD.status IS DISTINCT FROM 'Selesai') THEN
        NEW.completed_at := COALESCE(NEW.completed_at, now());
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_laporan_timestamps ON public.laporan;
CREATE TRIGGER trg_laporan_timestamps
    BEFORE UPDATE ON public.laporan
    FOR EACH ROW
    EXECUTE FUNCTION public.handle_laporan_timestamps();

CREATE OR REPLACE FUNCTION public.handle_laporan_log_and_history()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_durasi INTEGER;
    v_sukucadang TEXT;
BEGIN
    -- Catat log status saat insert atau perubahan status
    IF TG_OP = 'INSERT' THEN
        INSERT INTO public.laporan_log (laporan_id, actor_id, status_lama, status_baru, catatan)
        VALUES (NEW.id, NEW.pelapor_id, NULL, NEW.status, 'Laporan dibuat');
    ELSIF OLD.status IS DISTINCT FROM NEW.status THEN
        INSERT INTO public.laporan_log (laporan_id, actor_id, status_lama, status_baru, catatan)
        VALUES (
            NEW.id,
            COALESCE(auth.uid(), NEW.teknisi_id, NEW.pelapor_id),
            OLD.status,
            NEW.status,
            COALESCE(NEW.catatan_lapangan, NEW.catatan_admin)
        );
    END IF;

    -- Otomatis isi maintenance_history saat tiket Selesai (idempoten)
    IF NEW.status = 'Selesai' AND (TG_OP = 'INSERT' OR OLD.status IS DISTINCT FROM 'Selesai') THEN
        v_durasi := GREATEST(
            1,
            FLOOR(EXTRACT(EPOCH FROM (COALESCE(NEW.completed_at, now()) - COALESCE(NEW.started_at, NEW.created_at))) / 60)::INTEGER
        );

        SELECT string_agg(nama_barang || ' (x' || jumlah || ')', ', ')
        INTO v_sukucadang
        FROM public.pengadaan_sukucadang
        WHERE laporan_id = NEW.id;

        INSERT INTO public.maintenance_history (
            laporan_id,
            ruangan_id,
            fasilitas_id,
            teknisi_id,
            durasi_menit,
            suku_cadang_diganti,
            foto_before_url,
            foto_after_url,
            tanggal_selesai
        )
        VALUES (
            NEW.id,
            NEW.ruangan_id,
            NEW.fasilitas_id,
            NEW.teknisi_id,
            v_durasi,
            v_sukucadang,
            NEW.foto_before_url,
            NEW.foto_after_url,
            COALESCE(NEW.completed_at, now())
        )
        ON CONFLICT (laporan_id) DO NOTHING;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_laporan_log_and_history ON public.laporan;
CREATE TRIGGER trg_laporan_log_and_history
    AFTER INSERT OR UPDATE ON public.laporan
    FOR EACH ROW
    EXECUTE FUNCTION public.handle_laporan_log_and_history();
