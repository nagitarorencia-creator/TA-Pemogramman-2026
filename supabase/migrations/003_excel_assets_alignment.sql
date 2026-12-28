-- ============================================================================
-- SIPERFAS CWE / HI TEK CWE — Migration 003: Excel Assets Alignment (Opsi A)
-- 1. Membersihkan data master lokasi & aset sampel (menyisakan users_profile)
-- 2. Menambahkan kolom merek_spesifikasi, tahun, jumlah pada tabel fasilitas
-- 3. Menambahkan kategori 'Komputer & Lab' untuk aset Lab Komputer & Lab Jarkom
-- ============================================================================

-- 1. Kosongkan data master lokasi & aset sampel (serta transaksi uji yang terkait FK)
--    Catatan: Tabel users_profile dan akun login TIDAK ikut terhapus.
TRUNCATE TABLE
    public.ulasan,
    public.pengadaan_sukucadang,
    public.maintenance_history,
    public.laporan_log,
    public.laporan_pendukung,
    public.laporan,
    public.fasilitas,
    public.ruangan,
    public.lantai,
    public.gedung
RESTART IDENTITY CASCADE;

-- Reset urutan nomor tiket kembali ke #CWE-YYYY-0001 (opsional, hapus jika ingin lanjut)
ALTER SEQUENCE public.tiket_seq RESTART WITH 1;

-- 2. Sesuaikan struktur tabel fasilitas agar selaras dengan data Excel & Opsi A (Grouped)
ALTER TABLE public.fasilitas
    ADD COLUMN IF NOT EXISTS merek_spesifikasi TEXT,
    ADD COLUMN IF NOT EXISTS tahun INTEGER,
    ADD COLUMN IF NOT EXISTS jumlah INTEGER NOT NULL DEFAULT 1;

ALTER TABLE public.fasilitas
    DROP CONSTRAINT IF EXISTS fasilitas_jumlah_check;
ALTER TABLE public.fasilitas
    ADD CONSTRAINT fasilitas_jumlah_check CHECK (jumlah > 0);

-- 3. Perbarui CHECK constraint kategori pada fasilitas & laporan (+ 'Komputer & Lab')
ALTER TABLE public.fasilitas
    DROP CONSTRAINT IF EXISTS fasilitas_kategori_check;
ALTER TABLE public.fasilitas
    ADD CONSTRAINT fasilitas_kategori_check CHECK (
        kategori IN (
            'AC',
            'Listrik & Air',
            'Proyektor / AV Kelas',
            'Komputer & Lab',
            'Perabot & Bangunan',
            'Workshop',
            'Area Luar'
        )
    );

ALTER TABLE public.laporan
    DROP CONSTRAINT IF EXISTS laporan_kategori_check;
ALTER TABLE public.laporan
    ADD CONSTRAINT laporan_kategori_check CHECK (
        kategori IN (
            'AC',
            'Listrik & Air',
            'Proyektor / AV Kelas',
            'Komputer & Lab',
            'Perabot & Bangunan',
            'Workshop',
            'Area Luar'
        )
    );
