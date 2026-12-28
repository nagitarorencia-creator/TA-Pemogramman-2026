-- ============================================================================
-- SIPERFAS CWE / HI TEK CWE — Row Level Security (RLS) & Concurrency RPC
-- ============================================================================

-- Helper cek role user yang sedang login
CREATE OR REPLACE FUNCTION public.current_user_role()
RETURNS TEXT
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
    SELECT role FROM public.users_profile WHERE id = auth.uid();
$$;

-- Aktifkan RLS di seluruh tabel
ALTER TABLE public.users_profile ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.gedung ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.lantai ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ruangan ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.fasilitas ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.laporan ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.laporan_pendukung ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.laporan_log ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.pengadaan_sukucadang ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.maintenance_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ulasan ENABLE ROW LEVEL SECURITY;

-- 1. users_profile
DROP POLICY IF EXISTS "profile_select_own_or_staff" ON public.users_profile;
CREATE POLICY "profile_select_own_or_staff" ON public.users_profile
    FOR SELECT TO authenticated
    USING (
        id = auth.uid()
        OR public.current_user_role() IN ('admin_ga', 'teknisi')
    );

DROP POLICY IF EXISTS "profile_insert_self" ON public.users_profile;
CREATE POLICY "profile_insert_self" ON public.users_profile
    FOR INSERT TO authenticated
    WITH CHECK (id = auth.uid() AND role = 'pelapor');

DROP POLICY IF EXISTS "profile_update_own_or_admin" ON public.users_profile;
CREATE POLICY "profile_update_own_or_admin" ON public.users_profile
    FOR UPDATE TO authenticated
    USING (id = auth.uid() OR public.current_user_role() = 'admin_ga')
    WITH CHECK (
        (id = auth.uid() AND role = public.current_user_role())
        OR public.current_user_role() = 'admin_ga'
    );

-- 2. Master Lokasi & Aset (Semua user login bisa baca; hanya admin_ga bisa ubah)
DROP POLICY IF EXISTS "master_gedung_read" ON public.gedung;
CREATE POLICY "master_gedung_read" ON public.gedung FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "master_gedung_admin" ON public.gedung;
CREATE POLICY "master_gedung_admin" ON public.gedung FOR ALL TO authenticated
    USING (public.current_user_role() = 'admin_ga')
    WITH CHECK (public.current_user_role() = 'admin_ga');

DROP POLICY IF EXISTS "master_lantai_read" ON public.lantai;
CREATE POLICY "master_lantai_read" ON public.lantai FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "master_lantai_admin" ON public.lantai;
CREATE POLICY "master_lantai_admin" ON public.lantai FOR ALL TO authenticated
    USING (public.current_user_role() = 'admin_ga')
    WITH CHECK (public.current_user_role() = 'admin_ga');

DROP POLICY IF EXISTS "master_ruangan_read" ON public.ruangan;
CREATE POLICY "master_ruangan_read" ON public.ruangan FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "master_ruangan_admin" ON public.ruangan;
CREATE POLICY "master_ruangan_admin" ON public.ruangan FOR ALL TO authenticated
    USING (public.current_user_role() = 'admin_ga')
    WITH CHECK (public.current_user_role() = 'admin_ga');

DROP POLICY IF EXISTS "master_fasilitas_read" ON public.fasilitas;
CREATE POLICY "master_fasilitas_read" ON public.fasilitas FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "master_fasilitas_admin" ON public.fasilitas;
CREATE POLICY "master_fasilitas_admin" ON public.fasilitas FOR ALL TO authenticated
    USING (public.current_user_role() = 'admin_ga')
    WITH CHECK (public.current_user_role() = 'admin_ga');

-- 3. Laporan
-- Pelapor bisa melihat laporannya sendiri + tiket aktif di kampus (untuk cek duplikasi/ikut pantau)
DROP POLICY IF EXISTS "laporan_select_authenticated" ON public.laporan;
CREATE POLICY "laporan_select_authenticated" ON public.laporan
    FOR SELECT TO authenticated
    USING (
        pelapor_id = auth.uid()
        OR teknisi_id = auth.uid()
        OR status IN ('Dilaporkan', 'Diverifikasi', 'Diproses')
        OR public.current_user_role() = 'admin_ga'
    );

DROP POLICY IF EXISTS "laporan_insert_pelapor" ON public.laporan;
CREATE POLICY "laporan_insert_pelapor" ON public.laporan
    FOR INSERT TO authenticated
    WITH CHECK (pelapor_id = auth.uid());

DROP POLICY IF EXISTS "laporan_update_staff_or_pelapor_foto" ON public.laporan;
CREATE POLICY "laporan_update_staff_or_pelapor_foto" ON public.laporan
    FOR UPDATE TO authenticated
    USING (
        public.current_user_role() = 'admin_ga'
        OR (public.current_user_role() = 'teknisi' AND teknisi_id = auth.uid())
        OR (pelapor_id = auth.uid() AND status = 'MintaFoto')
    )
    WITH CHECK (
        public.current_user_role() = 'admin_ga'
        OR (public.current_user_role() = 'teknisi' AND teknisi_id = auth.uid())
        OR (pelapor_id = auth.uid() AND status IN ('MintaFoto', 'Dilaporkan'))
    );

-- 4. Laporan Pendukung (Ikut Pantau)
DROP POLICY IF EXISTS "pendukung_select_auth" ON public.laporan_pendukung;
CREATE POLICY "pendukung_select_auth" ON public.laporan_pendukung FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "pendukung_insert_own" ON public.laporan_pendukung;
CREATE POLICY "pendukung_insert_own" ON public.laporan_pendukung FOR INSERT TO authenticated
    WITH CHECK (user_id = auth.uid());

-- 5. Laporan Log
DROP POLICY IF EXISTS "log_select_auth" ON public.laporan_log;
CREATE POLICY "log_select_auth" ON public.laporan_log FOR SELECT TO authenticated USING (true);

-- 6. Pengadaan Suku Cadang
DROP POLICY IF EXISTS "pengadaan_select_staff" ON public.pengadaan_sukucadang;
CREATE POLICY "pengadaan_select_staff" ON public.pengadaan_sukucadang FOR SELECT TO authenticated
    USING (public.current_user_role() IN ('admin_ga', 'teknisi'));
DROP POLICY IF EXISTS "pengadaan_insert_staff" ON public.pengadaan_sukucadang;
CREATE POLICY "pengadaan_insert_staff" ON public.pengadaan_sukucadang FOR INSERT TO authenticated
    WITH CHECK (public.current_user_role() IN ('admin_ga', 'teknisi'));
DROP POLICY IF EXISTS "pengadaan_update_admin" ON public.pengadaan_sukucadang;
CREATE POLICY "pengadaan_update_admin" ON public.pengadaan_sukucadang FOR UPDATE TO authenticated
    USING (public.current_user_role() = 'admin_ga')
    WITH CHECK (public.current_user_role() = 'admin_ga');

-- 7. Maintenance History (Read-only via trigger; bisa dibaca admin_ga, teknisi, pimpinan)
DROP POLICY IF EXISTS "history_select_staff" ON public.maintenance_history;
CREATE POLICY "history_select_staff" ON public.maintenance_history FOR SELECT TO authenticated
    USING (public.current_user_role() IN ('admin_ga', 'teknisi'));

-- 8. Ulasan
DROP POLICY IF EXISTS "ulasan_select_auth" ON public.ulasan;
CREATE POLICY "ulasan_select_auth" ON public.ulasan FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "ulasan_insert_own" ON public.ulasan;
CREATE POLICY "ulasan_insert_own" ON public.ulasan FOR INSERT TO authenticated
    WITH CHECK (pelapor_id = auth.uid());

-- ============================================================================
-- RPC Concurrency-Safe: Submit Laporan atau Otomatis Ikut Pantau
-- Aman saat 100 transaksi paralel mengenai ruangan + kategori yang sama
-- ============================================================================
CREATE OR REPLACE FUNCTION public.submit_or_follow_laporan(
    p_ruangan_id BIGINT,
    p_fasilitas_id BIGINT,
    p_kategori TEXT,
    p_judul TEXT,
    p_deskripsi TEXT,
    p_urgensi TEXT DEFAULT 'Normal',
    p_foto_before_url TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_user_id UUID := auth.uid();
    v_laporan_id BIGINT;
    v_nomor_tiket TEXT;
BEGIN
    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'Unauthorized: login required';
    END IF;

    BEGIN
        INSERT INTO public.laporan (
            pelapor_id, ruangan_id, fasilitas_id, kategori,
            judul, deskripsi, urgensi, foto_before_url
        )
        VALUES (
            v_user_id, p_ruangan_id, p_fasilitas_id, p_kategori,
            p_judul, p_deskripsi, p_urgensi, p_foto_before_url
        )
        RETURNING id, nomor_tiket INTO v_laporan_id, v_nomor_tiket;

        RETURN jsonb_build_object(
            'action', 'created',
            'laporan_id', v_laporan_id,
            'nomor_tiket', v_nomor_tiket
        );
    EXCEPTION WHEN unique_violation THEN
        SELECT id, nomor_tiket INTO v_laporan_id, v_nomor_tiket
        FROM public.laporan
        WHERE ruangan_id = p_ruangan_id
          AND kategori = p_kategori
          AND status IN ('Dilaporkan', 'MintaFoto', 'Diverifikasi', 'Diproses')
        LIMIT 1;

        IF v_laporan_id IS NOT NULL THEN
            INSERT INTO public.laporan_pendukung (laporan_id, user_id)
            VALUES (v_laporan_id, v_user_id)
            ON CONFLICT (laporan_id, user_id) DO NOTHING;

            RETURN jsonb_build_object(
                'action', 'followed',
                'laporan_id', v_laporan_id,
                'nomor_tiket', v_nomor_tiket
            );
        ELSE
            RAISE;
        END IF;
    END;
END;
$$;

-- ============================================================================
-- RPC Autentikasi: Verifikasi NIM / ID Pegawai + No. Telepon (Lupa Sandi)
-- ============================================================================
CREATE OR REPLACE FUNCTION public.verify_nim_phone(
    p_nim_nip TEXT,
    p_no_telepon TEXT
)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
    SELECT EXISTS (
        SELECT 1
        FROM public.users_profile
        WHERE nim_nip = trim(p_nim_nip)
          AND no_telepon = trim(p_no_telepon)
    );
$$;

-- ============================================================================
-- Storage RLS Policies untuk bucket 'laporan-fotos'
-- ============================================================================
DROP POLICY IF EXISTS "laporan_fotos_select" ON storage.objects;
CREATE POLICY "laporan_fotos_select" ON storage.objects
    FOR SELECT TO public
    USING (bucket_id = 'laporan-fotos');

DROP POLICY IF EXISTS "laporan_fotos_insert" ON storage.objects;
CREATE POLICY "laporan_fotos_insert" ON storage.objects
    FOR INSERT TO authenticated
    WITH CHECK (
        bucket_id = 'laporan-fotos'
        AND (storage.foldername(name))[1] = auth.uid()::text
    );
