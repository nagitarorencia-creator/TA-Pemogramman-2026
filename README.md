# SIPERFAS CWE / HI TEK CWE — Sistem Pelaporan Fasilitas Kampus

Aplikasi web pelaporan kerusakan dan pemeliharaan fasilitas kampus untuk **Politeknik Kelapa Sawit Citra Widya Edukasi (CWE)**, Bekasi. Sistem ini menggantikan alur pelaporan manual agar setiap laporan tercatat terstruktur, terhindar dari duplikasi, serta dapat dipantau oleh pelapor, teknisi, dan Admin GA secara real-time.

---

## Fitur Utama & Alur Peran

| Peran | Halaman | Fitur Utama |
| :--- | :--- | :--- |
| **Autentikasi** | `masuk-akun.html` | Masuk menggunakan NIM / ID Pegawai, daftar akun mahasiswa baru, dan lupa kata sandi. |
| **Pelapor** (Mahasiswa/Staff) | `index.html` | Form laporan 3 langkah (**Gedung → Lantai → Ruangan → Unit Aset**), gejala cepat, deteksi duplikasi otomatis (**+1 Ikut Pantau**), kompresi foto otomatis, pelacakan status 4 tahap (*Dilaporkan → Diverifikasi → Diproses → Selesai*), foto *Before–After*, dan ulasan bintang. |
| **Teknisi** | `teknisi.html` | Daftar tugas perbaikan yang ditugaskan, pembaruan sub-status (*Sedang Dikerjakan* / *Menunggu Suku Cadang*), pengajuan kebutuhan suku cadang, unggah foto *After*, serta melihat ulasan pelapor pada pekerjaan selesai. |
| **Admin GA (Sarpras)** | `admin/antrean.html`<br>`admin/monitoring.html`<br>`admin/rekapitulasi.html`<br>`admin/teknisi.html` | Verifikasi laporan & penugasan teknisi, monitoring progres pekerjaan, rekapitulasi riwayat pemeliharaan otomatis (*export* CSV & cetak PDF beserta ulasan pelapor), dan manajemen daftar teknisi. |

---

## Teknologi yang Digunakan

- **Frontend:** HTML5, Tailwind CSS, JavaScript (ES Modules), Vite (Multi-Page App)
- **Backend & Database:** Supabase (PostgreSQL, Row Level Security / RLS, RPC transaksi atomik, Supabase Auth, Supabase Storage)
- **Utilitas Data:** Python (`scripts/excel_to_seed.py`) untuk konversi dan pengelompokan data inventaris aset resmi Gedung 1 & Gedung 2 dari Excel ke SQL seed.

---

## Struktur Direktori

```text
├── admin/                      # Halaman khusus Admin GA (antrean, monitoring, rekapitulasi, teknisi)
├── data/                       # File Excel resmi inventaris aset Gedung 1 & Gedung 2
├── docs/                       # PRD, checklist uji black-box, dan rencana implementasi
├── scripts/
│   ├── excel_to_seed.py        # Generator SQL seed terkelompok dari file Excel
│   └── load_test_100.mjs       # Uji beban 100 transaksi paralel ke Supabase
├── src/
│   ├── js/                     # Logika halaman (auth, pelapor, teknisi, admin)
│   ├── lib/                    # Klien Supabase, sanitasi HTML, dan auth guard
│   └── styles/                 # Konfigurasi Tailwind & token desain
├── supabase/
│   ├── migrations/
│   │   ├── 001_initial_schema.sql
│   │   ├── 002_rls_policies.sql
│   │   └── 003_excel_assets_alignment.sql
│   └── seed_assets.sql         # Data master Gedung 1 & Gedung 2 (hasil konversi Excel)
├── index.html                  # Portal Pelapor
├── masuk-akun.html             # Halaman Login & Pendaftaran Mahasiswa
├── teknisi.html                # Portal Teknisi
├── package.json
└── vite.config.js
```

---

## Cara Menjalankan Secara Lokal

1. **Install dependensi:**
   ```bash
   npm install
   ```

2. **Siapkan environment variables:**
   Salin `.env.example` menjadi `.env`, lalu isi `VITE_SUPABASE_URL` dan `VITE_SUPABASE_ANON_KEY` dari proyek Supabase Anda.

3. **Setup Database & Storage di Supabase:**
   - Jalankan skrip di **Supabase SQL Editor** secara berurutan:
     1. `supabase/migrations/001_initial_schema.sql`
     2. `supabase/migrations/002_rls_policies.sql`
     3. `supabase/migrations/003_excel_assets_alignment.sql`
     4. `supabase/seed_assets.sql`
   - Buat Storage bucket bernama `laporan-fotos` (Public) untuk menyimpan foto bukti kerusakan dan perbaikan.

4. **Jalankan server pengembangan atau build produksi:**
   ```bash
   npm run dev      # Mode pengembangan lokal
   npm run build    # Build produksi ke folder dist/
   ```
