# SIPERFAS CWE / HI TEK CWE Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Membangun aplikasi web responsif SIPERFAS CWE / HI TEK CWE yang terhubung penuh ke Supabase (PostgreSQL + RLS + Storage) dengan sistem desain Stitch dan kapasitas ≥ 100 transaksi bersamaan.

**Architecture:** Frontend dibangun menggunakan HTML5 + Tailwind CSS (terkompilasi via Vite) + JavaScript ES Modular (`Pendekatan A`). Backend menggunakan Supabase PostgreSQL dengan Row Level Security (RLS), PostgreSQL `SEQUENCE` untuk penomoran tiket anti-*race condition*, trigger otomatis `maintenance_history`, Supabase Storage untuk foto *Before–After*, serta RPC/Edge Function untuk memetakan login `NIM/ID Pegawai + No. Telepon` ke Supabase Auth.

**Tech Stack:** Vite, HTML5, Tailwind CSS, JavaScript (ES Modules), `@supabase/supabase-js`, PostgreSQL (Supabase), Supavisor/PgBouncer connection pooling.

**Spec:** [PRD-SIPERFAS-HITEK-CWE.md](file:///E:/Project%202026/Project-Database-Terapan-Sem3/docs/PRD-SIPERFAS-HITEK-CWE.md)

## Global Constraints
- Kerusakan Laptop/Komputer adalah **Out-of-Scope** (cakupan perangkat kelas hanya sampai **Proyektor / AV Kelas**).
- QR Code statis hanya mengarahkan pengguna masuk ke URL sistem (tidak melakukan auto-isi ruangan).
- Perubahan status ditampilkan murni di dalam sistem (tanpa WA Bot/Gateway).
- Database wajib mampu menangani **≥ 100 transaksi bersamaan dalam 1 waktu** tanpa *deadlock* atau *race condition*.
- Seluruh input teks wajib disanitasi sebelum dirender ke DOM (anti-XSS); gambar dikompresi di sisi klien sebelum upload.

## Review Focus
- **100 Concurrent Ticket Submissions:** 100 mahasiswa mengirim laporan di detik yang sama → `nomor_tiket` harus unik berurutan via `SEQUENCE`, tanpa duplikat atau gagal transaksi.
- **Concurrent "Ikut Pantau" Clicks:** Banyak pengguna menekan *Ikut Pantau* pada tiket yang sama bersamaan → constraint `UNIQUE (laporan_id, user_id)` + `ON CONFLICT DO NOTHING` mencegah error/duplikat.
- **Duplicate Detection Race:** Dua pelapor mengirim laporan pada `ruangan_id` + `kategori` aktif yang sama → index parsial/pengecekan atomik mencegah spam tiket aktif ganda.
- **Auth NIM + No. Telepon Bypass Attempt:** Pengguna mencoba mengubah `role` atau mengakses tiket milik orang lain via API publik Supabase → ditolak oleh RLS `auth.uid()`.
- **Missing Excel Asset Data:** Pengembangan dimulai sebelum 2 file Excel aset tersedia → sediakan `seed_sample.sql` terpisah dari `001_initial_schema.sql` agar skema tetap bisa diuji dan diganti penuh saat Excel siap.

---

### Task 1: Skema Database Supabase (PostgreSQL, Sequence, Trigger & RLS)

**Files:**
- Create: `supabase/migrations/001_initial_schema.sql`
- Create: `supabase/migrations/002_rls_policies.sql`
- Create: `supabase/seed_sample.sql`

- [ ] **Step 1: Buat `001_initial_schema.sql`** — Definisikan `SEQUENCE tiket_seq`, 11 tabel relasional (`users_profile`, `gedung`, `lantai`, `ruangan`, `fasilitas`, `laporan`, `laporan_pendukung`, `laporan_log`, `pengadaan_sukucadang`, `maintenance_history`, `ulasan`), indeks performa (`status`, `ruangan_id`, `fasilitas_id`, `teknisi_id`, `nomor_tiket`), fungsi `generate_nomor_tiket()`, dan trigger otomatis `trg_laporan_selesai_history` (`ON CONFLICT (laporan_id) DO NOTHING`).
- [ ] **Step 2: Buat `002_rls_policies.sql`** — Aktifkan RLS di semua tabel dan definisikan policy per role (`pelapor`, `teknisi`, `admin_ga`, `pimpinan`) serta fungsi RPC `verify_nim_phone` untuk pemulihan/login aman.
- [ ] **Step 3: Buat `supabase/seed_sample.sql`** — Isi data sampel minimal (Gedung 1, Gedung 2, Area Luar, Workshop, beberapa ruangan & aset hingga Proyektor) agar UI dan uji beban 100 transaksi dapat berjalan sebelum 2 file Excel resmi masuk.
- [ ] **Step 4: Verifikasi migrasi** — Jalankan SQL pada project Supabase (atau PostgreSQL lokal) dan pastikan semua tabel, trigger, serta constraint terbentuk tanpa error.

---

### Task 2: Scaffold Vite + Tailwind CSS + Design System Stitch

**Files:**
- Create: `package.json`
- Create: `vite.config.js`
- Create: `tailwind.config.js`
- Create: `src/styles/main.css`
- Create: `src/lib/supabase.js`
- Create: `src/lib/sanitize.js`

- [ ] **Step 1: Inisialisasi `package.json`** — Tambahkan `vite`, `tailwindcss`, `postcss`, `autoprefixer`, dan `@supabase/supabase-js`.
- [ ] **Step 2: Konfigurasi `tailwind.config.js` & `src/styles/main.css`** — Pindahkan seluruh token warna (`oranye-tua: #EA6113`, `light-primary: #9A3400`, `light-surface-container-low: #FFF8EE`, dst.), tipografi (`Red Hat Text`, `Instrument Sans`, `Red Hat Mono`), spacing, dan animasi `prefers-reduced-motion` dari desain Stitch `MonitoringPekerjaan.html`.
- [ ] **Step 3: Buat `src/lib/supabase.js` & `src/lib/sanitize.js`** — Inisialisasi client Supabase via `import.meta.env.VITE_SUPABASE_URL` & `VITE_SUPABASE_ANON_KEY`, serta helper `escHtml()` untuk sanitasi teks.
- [ ] **Step 4: Verifikasi build** — Jalankan `npm run build` dan pastikan zero errors.

---

### Task 3: Modul Autentikasi & RBAC (`NIM / ID Pegawai + No. Telepon`)

**Files:**
- Create: `masuk-akun.html`
- Create: `src/js/auth.js`

- [ ] **Step 1: Buat `masuk-akun.html`** — Form Login (`NIM/ID Pegawai` + Password), tab Registrasi Mahasiswa, dan dialog Lupa Sandi (`NIM + No. Telepon`) menggunakan gaya UI Stitch.
- [ ] **Step 2: Implementasi `src/js/auth.js`** — Mapping `NIM/ID Pegawai` ke Supabase Auth, penyimpanan preferensi `comfort_mode`, dan redirect otomatis sesuai `users_profile.role`.
- [ ] **Step 3: Verifikasi manual** — Uji login tiap role (`pelapor`, `teknisi`, `admin_ga`) dan pastikan role yang tidak berwenang ditolak saat mengakses halaman admin/teknisi.

---

### Task 4: Konversi & Seed 2 File Excel Aset Resmi (Saat File Tersedia)

**Files:**
- Create: `scripts/excel_to_seed.py`
- Create: `supabase/seed_assets.sql`

- [ ] **Step 1: Inspeksi struktur kolom 2 file Excel (Gedung 1 & Gedung 2)** — Petakan kolom gedung, lantai, kode/nama ruangan, kode inventaris, nama aset, dan kategori (filter/kecualikan laptop/komputer).
- [ ] **Step 2: Buat `scripts/excel_to_seed.py`** — Generate `supabase/seed_assets.sql` dengan `ON CONFLICT DO UPDATE` agar idempoten.
- [ ] **Step 3: Jalankan seed ke Supabase** — Verifikasi jumlah ruangan dan aset sesuai total baris di kedua file Excel.

---

### Task 5: Portal Pelapor (Lapor 3 Langkah, Anti-Duplikasi & Live Tracking)

**Files:**
- Create: `index.html` (Portal Pelapor)
- Create: `src/js/pelapor.js`
- Create: `src/js/image-compress.js`

- [ ] **Step 1: Implementasi kompresi foto klien (`src/js/image-compress.js`)** — Resize & kompres foto ke WebP/JPEG sebelum upload ke Supabase Storage.
- [ ] **Step 2: Implementasi Form 3 Langkah & Anti-Duplikasi (`src/js/pelapor.js`)** — Cascading `Gedung → Lantai → Ruangan → Unit Aset`, cek tiket aktif pada `ruangan_id + kategori`, tampilkan kartu **Ikut Pantau (+1)** jika ada duplikat.
- [ ] **Step 3: Implementasi Live Tracking 4 Tahap & Ulasan** — Progress bar 4 tahap + badge `Menunggu Suku Cadang`, perbandingan foto *Before–After*, dan form ulasan bintang saat status `Selesai`.

---

### Task 6: Panel Kerja Teknisi (4 Personel Lapangan)

**Files:**
- Create: `teknisi.html`
- Create: `src/js/teknisi.js`

- [ ] **Step 1: Implementasi daftar tugas disposisi** — Filter otomatis tiket milik teknisi login, urutkan `Darurat` di atas.
- [ ] **Step 2: Implementasi update progres & sub-status `Menunggu Suku Cadang`** — Form catatan lapangan, estimasi durasi, toggle `Menunggu Suku Cadang` + input pengajuan `pengadaan_sukucadang`, dan upload foto *After*.

---

### Task 7: Panel Super Admin Sarpras / GA (4 Menu Berbasis Desain Stitch)

**Files:**
- Create: `admin/antrean.html`
- Create: `admin/monitoring.html` (konversi dari `MonitoringPekerjaan.html` Stitch)
- Create: `admin/rekapitulasi.html`
- Create: `admin/teknisi.html`
- Create: `src/js/admin-antrean.js`, `src/js/admin-monitoring.js`, `src/js/admin-rekap.js`, `src/js/admin-teknisi.js`

- [ ] **Step 1: `admin/monitoring.html` & `admin-monitoring.js`** — Gunakan struktur desain Stitch, hubungkan metrik (`Sedang Dikerjakan`, `Selesai Hari Ini`), filter (`Semua`, `Diproses`, `Diverifikasi`, `Menunggu Suku Cadang`), progress bar terikat ke state riil, dan tombol `Konfirmasi Selesai` / `Tandai Diproses` ke Supabase.
- [ ] **Step 2: `admin/antrean.html` & `admin-antrean.js`** — Verifikasi tiket masuk, minta foto tambahan/tolak, dan disposisi ke 1 dari 4 teknisi + jadwal mulai.
- [ ] **Step 3: `admin/rekapitulasi.html` & `admin-rekap.js`** — Tampilkan `maintenance_history`, filter harian/bulanan/gedung, Ekspor CSV/Excel, dan Cetak Rekap/Slip PDF (`window.print()` dengan `@media print` rapi).
- [ ] **Step 4: `admin/teknisi.html` & `admin-teknisi.js`** — Daftar 4 teknisi, beban kerja aktif, dan ringkasan aset.

---

### Task 8: Pengujian Fungsional (Black-Box) & Uji Beban 100 Transaksi Bersamaan

**Files:**
- Create: `scripts/load_test_100.mjs`
- Create: `docs/BLACKBOX-TEST-CHECKLIST.md`

- [ ] **Step 1: Buat `scripts/load_test_100.mjs`** — Kirim 100 `INSERT` laporan dan `Ikut Pantau` secara paralel (`Promise.all`) ke Supabase melalui endpoint/RPC.
- [ ] **Step 2: Jalankan uji beban** — Verifikasi 100/100 sukses, 0 error koneksi/deadlock, dan 100 `nomor_tiket` unik berurutan.
- [ ] **Step 3: Eksekusi Black-Box Testing** — Jalankan semua skenario di `BLACKBOX-TEST-CHECKLIST.md` dan catat hasilnya.
