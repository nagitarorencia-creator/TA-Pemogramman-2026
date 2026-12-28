-- ============================================================================
-- SIPERFAS CWE / HI TEK CWE — Sample Seed Data (Sementara sebelum 2 File Excel)
-- Idempoten: aman dijalankan ulang (ON CONFLICT DO NOTHING)
-- ============================================================================

INSERT INTO public.gedung (kode_gedung, nama_gedung) VALUES
    ('GD1', 'Gedung 1 (Utama / Staf & Dosen)'),
    ('GD2', 'Gedung 2 (Ruang Kelas)'),
    ('OUT', 'Area Luar Ruangan'),
    ('WKS', 'Area Praktik / Workshop')
ON CONFLICT (kode_gedung) DO NOTHING;

INSERT INTO public.lantai (gedung_id, nama_lantai, urutan)
SELECT g.id, v.nama_lantai, v.urutan
FROM public.gedung g
JOIN (VALUES
    ('GD1', 'Lantai 1', 1),
    ('GD1', 'Lantai 2', 2),
    ('GD2', 'Lantai 1', 1),
    ('GD2', 'Lantai 2', 2),
    ('OUT', 'Area Terbuka', 1),
    ('WKS', 'Lantai Dasar Workshop', 1)
) AS v(kode_gedung, nama_lantai, urutan)
ON g.kode_gedung = v.kode_gedung
ON CONFLICT (gedung_id, nama_lantai) DO NOTHING;

INSERT INTO public.ruangan (lantai_id, kode_ruangan, nama_ruangan)
SELECT l.id, v.kode_ruangan, v.nama_ruangan
FROM public.lantai l
JOIN public.gedung g ON g.id = l.gedung_id
JOIN (VALUES
    ('GD1', 'Lantai 1', 'GD1-R101', 'Ruang SDM & Keuangan'),
    ('GD1', 'Lantai 2', 'GD1-LAB2', 'Lab Komputer 2'),
    ('GD2', 'Lantai 1', 'GD2-B104', 'Ruang Kelas B-104'),
    ('GD2', 'Lantai 2', 'GD2-PERPUS', 'Perpustakaan CWE'),
    ('OUT', 'Area Terbuka', 'OUT-TAMAN', 'Taman Kampus & Air Mancur'),
    ('WKS', 'Lantai Dasar Workshop', 'WKS-SAWIT', 'Workshop Sawit · Area Praktik')
) AS v(kode_gedung, nama_lantai, kode_ruangan, nama_ruangan)
ON g.kode_gedung = v.kode_gedung AND l.nama_lantai = v.nama_lantai
ON CONFLICT (kode_ruangan) DO NOTHING;

INSERT INTO public.fasilitas (ruangan_id, kode_inventaris, nama_aset, kategori, kondisi)
SELECT r.id, v.kode_inventaris, v.nama_aset, v.kategori, 'Baik'
FROM public.ruangan r
JOIN (VALUES
    ('GD1-R101', 'INV-AC-101', 'AC Split Daikin 2 PK', 'AC'),
    ('GD1-LAB2', 'INV-AC-201', 'AC Split Lab Komputer 2', 'AC'),
    ('GD2-B104', 'INV-PRJ-104', 'Proyektor Epson B-104', 'Proyektor / AV Kelas'),
    ('GD2-B104', 'INV-PRB-104', 'Set Meja & Kursi Kuliah B-104', 'Perabot & Bangunan'),
    ('GD2-PERPUS', 'INV-ELK-202', 'Stopkontak Dinding Ruang Baca', 'Listrik & Air'),
    ('OUT-TAMAN', 'INV-OUT-001', 'Pompa Instalasi Air Mancur', 'Area Luar'),
    ('WKS-SAWIT', 'INV-WKS-001', 'Mesin Bubut Workshop', 'Workshop')
) AS v(kode_ruangan, kode_inventaris, nama_aset, kategori)
ON r.kode_ruangan = v.kode_ruangan
ON CONFLICT (kode_inventaris) DO NOTHING;
