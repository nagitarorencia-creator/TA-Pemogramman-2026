# Product Requirements Document (PRD)
## SIPERFAS CWE / HI TEK CWE — Sistem Informasi Pelaporan & Pemeliharaan Fasilitas Kampus

**Institusi:** Politeknik Kelapa Sawit Citra Widya Edukasi (CWE), Bekasi  
**Konteks Proyek:** Project Database Terapan (Semester 3)  
**Tanggal:** 27 Desember 2026  
**Status:** Draft untuk Review & Persetujuan  

---

## 1. Ringkasan Eksekutif & Tujuan Produk

**HI TEK CWE (SIPERFAS CWE)** adalah aplikasi web responsif (*mobile-first* untuk pelapor/teknisi di lapangan dan *widescreen desktop* untuk admin GA) yang menggantikan pelaporan kerusakan fasilitas kampus yang selama ini dilakukan secara manual melalui pesan WhatsApp pribadi dan rekapitulasi Microsoft Excel.

### Tujuan Utama (Selaras Proposal & Wawancara GA)
1. **Menghilangkan Laporan Tenggelam:** Mengganti chat WhatsApp pribadi dengan nomor tiket unik (contoh: `#CWE-2026-0412`) dan antrean terpusat.
2. **Transparansi Status (*Radical Transparency*):** Memberikan pelacakan progres 4 tahap (`Dilaporkan → Diverifikasi → Diproses → Selesai`) beserta sub-status lapangan (termasuk `Menunggu Suku Cadang`) secara langsung di dalam sistem agar pelapor tidak perlu berulang kali menanyakan teknisi.
3. **Mencegah Duplikasi Laporan (*Duplicate Spam Prevention*):** Mendeteksi laporan aktif pada ruangan dan kategori yang sama serta menyediakan fitur **Ikut Pantau (+1 Dukungan)**.
4. **Mengotomatisasi Rekam Jejak Pemeliharaan (`maintenance_history`):** Menggantikan input ulang harian/bulanan ke Excel oleh Kasubag Maintenance melalui trigger database PostgreSQL dan fitur ekspor CSV/Excel serta cetak PDF siap unduh.
5. **Kesesuaian Alur Lapangan Nyata:** Mendukung peran **Admin Sarpras / Koordinator GA** dalam memverifikasi laporan, mendisposisikan ke salah satu dari **4 teknisi** (2 Fisik/Sipil & 2 Utilitas), dan memantau ketersediaan suku cadang.

---

## 2. Pemangku Kepentingan & Peran Pengguna (RBAC)

| Peran | Pihak Terkait di Kampus | Tanggung Jawab Utama di Sistem |
| :--- | :--- | :--- |
| **Pelapor (`pelapor`)** | Mahasiswa, Dosen, Staf (SDM, Keuangan, Beasiswa, Kerjasama) | Melaporkan kerusakan dalam 2–3 langkah, memindai/memilih ruangan, menekan *Ikut Pantau* jika laporan sudah ada, memantau progres 4 tahap, dan memberi ulasan bintang setelah selesai. |
| **Teknisi (`teknisi`)** | 4 Personel: 2 Tim Fisik/Sipil & 2 Tim Utilitas (bertugas lintas gedung) | Menerima tugas disposisi, melakukan pengecekan lokasi, memperbarui catatan lapangan & estimasi waktu, menandai status `Menunggu Suku Cadang` jika stok gudang kosong, dan mengunggah foto *Before–After*. |
| **Admin HITEK / GA (`admin_ga`)** | Staf Sarpras (GA), Kasubag Maintenance (Koordinator Lapangan), Kabag GA | Mengelola antrean masuk, memverifikasi & mendisposisikan tiket ke teknisi, memantau pekerjaan aktif (*Monitoring Pekerjaan*), menyetujui pengajuan suku cadang, mengelola data teknisi & aset, serta mengekspor rekapitulasi. |

---

## 3. Ruang Lingkup (Project Scope)

### In-Scope
- Autentikasi & pemulihan sandi di UI berbasis **NIM / ID Pegawai + No. Telepon**, dipetakan aman ke **Supabase Auth** agar **Row Level Security (RLS)** aktif penuh.
- Master data aset kampus dari **2 file Excel resmi (Gedung 1 & Gedung 2)** ditambah **Area Luar Ruangan** (taman, air mancur) dan **Area Praktik/Workshop** (mesin bubut, trafo las, bor duduk).
- Formulir pelaporan singkat (maksimal 2–3 langkah) dengan cascading lokasi (`Gedung/Area → Lantai → Ruangan/Unit`), unggah foto bukti (kompresi sisi klien), gejala cepat, dan tingkat urgensi (`Normal`, `Mengganggu Aktivitas`, `Darurat/Bahaya`).
- Kode QR statis pada area kampus/ruangan digunakan **hanya sebagai tautan masuk ke sistem web** (bukan untuk auto-isi ruangan).
- Deteksi otomatis laporan duplikat aktif + fitur **Ikut Pantau (+1 Dukungan)** (cakupan aset kelas mencakup fasilitas ruangan hingga **Proyektor**).
- Dashboard Admin GA dengan 4 menu utama sesuai desain Stitch: **Antrean & Penugasan**, **Monitoring Pekerjaan**, **Rekapitulasi Sarpras**, dan **Kelola Teknisi**.
- Panel Kerja Teknisi (update progres, sub-status `Menunggu Suku Cadang`, pengajuan pembelian suku cadang, unggah foto *After*).
- Pencatatan otomatis ke tabel `maintenance_history` via trigger PostgreSQL, perbandingan foto *Before–After*, ekspor CSV/Excel, cetak slip/rekap PDF, dan **Comfort Mode** (kontras tinggi & teks jelas).

### Out-of-Scope
- **Kerusakan Laptop / Komputer** (cakupan perangkat kelas dibatasi sampai **Proyektor** saja; perbaikan laptop/komputer ditangani terpisah oleh UPT Komputer di luar sistem ini).
- **Pemindaian QR untuk auto-isi lokasi/ruangan** (QR hanya mengarahkan mahasiswa/staf ke halaman masuk sistem).
- **WhatsApp Bot / Gateway otomatis** (keputusan final: seluruh perubahan status ditampilkan langsung di dalam sistem; tautan `wa.me` manual hanya opsional jika staf ingin koordinasi cepat).
- Payment gateway / pencairan RAB perbankan.
- Pelacakan GPS *live* pergerakan teknisi.
- SMS OTP berbayar pihak ketiga.
- Aplikasi biner *native* Android/iOS (sistem dibangun sebagai responsive web).

---

## 4. Alur Kerja Utama & State Machine Tiket

```mermaid
stateDiagram-v2
    [*] --> Dilaporkan: Pelapor kirim tiket (2-3 langkah)
    Dilaporkan --> Ditolak: Admin GA tolak (tidak valid / bukan wewenang GA)
    Dilaporkan --> MintaFoto: Admin GA minta foto tambahan
    MintaFoto --> Dilaporkan: Pelapor unggah foto tambahan
    Dilaporkan --> Diverifikasi: Admin GA verifikasi & disposisi ke Teknisi

    Diverifikasi --> Diproses: Teknisi cek lokasi & mulai kerja
    state Diproses {
        [*] --> SedangDikerjakan
        SedangDikerjakan --> MenungguSukuCadang: Stok gudang kosong (ajukan beli 2-3 hari)
        MenungguSukuCadang --> SedangDikerjakan: Suku cadang tersedia
    }

    Diproses --> Selesai: Teknisi unggah foto After & Admin GA / Teknisi konfirmasi selesai
    Selesai --> [*]: Trigger SQL catat ke maintenance_history
```

---

## 5. Kebutuhan Fungsional

### FR-1: Manajemen Akun, RBAC & Autentikasi Aman
- **Registrasi & Login:** Mahasiswa dapat mendaftar mandiri; login menggunakan **NIM / ID Pegawai** dan kata sandi (atau pencocokan No. Telepon saat lupa sandi).
- **Integrasi Supabase Auth + RLS:** Identitas `NIM / ID Pegawai` dipetakan di balik layar ke akun Supabase Auth (via RPC / Edge Function verifikasi `NIM + No. Telepon`) sehingga setiap permintaan ke PostgreSQL membawa JWT valid (`auth.uid()`).
- **Pemisahan Tampilan (RBAC):** Pelapor, Teknisi, dan Admin GA otomatis diarahkan ke portal/menu masing-masing.

### FR-2: Pelaporan Cerdas, Akses QR & Anti-Duplikasi
- **Akses Masuk via QR:** Mahasiswa/staf memindai kode QR statis yang hanya mengarahkan ke URL halaman masuk/portal sistem web.
- **Alur Ringkas 2–3 Langkah:** (1) Pilih lokasi (`Gedung/Area → Lantai → Ruangan → Unit Aset`), (2) Pilih kategori (`AC`, `Listrik & Air`, `Proyektor / AV Kelas`, `Perabot & Bangunan`, `Peralatan Workshop`, atau `Area Luar`), gejala cepat, tingkat urgensi & unggah foto bukti, (3) Kirim.
- **Anti-Duplikasi (+1 Ikut Pantau):** Sebelum tiket baru dibuat, sistem memeriksa apakah ada tiket berstatus aktif (`Dilaporkan`, `Diverifikasi`, `Diproses`) pada `ruangan_id` dan `kategori` yang sama. Jika ada, pelapor melihat ringkasan tiket aktif tersebut dan dapat menekan **Ikut Pantau** (menambah jumlah pelapor terdampak & memunculkan tiket di daftar pantauan pelapor).

### FR-3: Antrean, Disposisi & Kelola Teknisi (Admin GA)
- **Antrean & Penugasan:** Menampilkan tiket berstatus `Dilaporkan` atau `MintaFoto`. Admin GA (Staf GA / Pak Wisnu) dapat memverifikasi, memilih salah satu dari 4 teknisi (Tim Fisik/Sipil atau Tim Utilitas), menentukan jadwal mulai, dan mengisi catatan disposisi.
- **Kelola Teknisi:** Daftar teknisi aktif, spesialisasi (`Fisik/Sipil` vs `Utilitas`), beban kerja aktif saat ini, dan status ketersediaan.

### FR-4: Panel Kerja Teknisi & Pengadaan Suku Cadang
- **Daftar Tugas Teknisi:** Menampilkan tiket yang didisposisikan ke teknisi yang sedang login, diurutkan berdasarkan urgensi (`Darurat` paling atas).
- **Update Lapangan:** Teknisi dapat mengubah status `Diverifikasi → Diproses`, mengisi estimasi durasi, catatan lapangan, dan memilih sub-status:
  - `Sedang Dikerjakan` (perbaikan langsung dengan stok tersedia).
  - `Menunggu Suku Cadang` (stok gudang kosong — teknisi mencatat nama suku cadang yang diajukan untuk pembelian 2–3 hari kerja).
- **Penyelesaian:** Teknisi mengunggah foto *After*, mencatat suku cadang yang diganti, dan menandai pekerjaan siap dikonfirmasi / selesai.

### FR-5: Live Tracking 4 Tahap & Monitoring Pekerjaan (Selaras Desain Stitch)
- **Portal Pelapor:** Menampilkan kartu progres 4 tahap (`Dilaporkan → Diverifikasi → Diproses → Selesai`), sub-status `Menunggu Suku Cadang` jika tertunda, catatan lapangan terbaru, dan perbandingan *Before–After* serta form ulasan bintang saat `Selesai`.
- **Dashboard Monitoring Pekerjaan (Admin GA):**
  - Ringkasan 2 kartu: **Sedang Dikerjakan** (jumlah teknisi aktif di lapangan) dan **Selesai Hari Ini**.
  - Filter chip: `Semua`, `Diproses`, `Diverifikasi`, `Menunggu Suku Cadang`.
  - Kartu monitoring dengan progress bar visual *Gojek-style* yang terikat ke status & estimasi waktu riil (bukan animasi loop tanpa konteks), nama teknisi, durasi kerja, catatan lapangan, dan tombol aksi (`Tandai Diproses` / `Konfirmasi Selesai`).

### FR-6: Rekapitulasi Sarpras & Maintenance History Otomatis
- **Trigger Otomatis:** Saat tiket berubah status menjadi `Selesai`, trigger PostgreSQL otomatis menyisipkan baris ke `maintenance_history` berisi durasi total penanganan, teknisi pelaksana, kategori kerusakan, suku cadang yang diganti, dan referensi foto *Before–After*.
- **Rekapitulasi & Ekspor:** Filter berdasarkan rentang tanggal (harian/bulanan), gedung, dan kategori; tombol **Ekspor CSV/Excel** dan **Cetak Rekap / Slip PDF** (menggantikan pencatatan manual Pak Wisnu di Excel).

---

## 6. Kebutuhan Non-Fungsional

1. **Usability & Comfort Mode:** Mengikuti desain Stitch berkejelasan tinggi (`border-2`, ukuran font terbaca jelas `16px–20px` untuk label/body, `tabular-nums` untuk angka/tiket). Menyediakan toggle **Comfort Mode** (aktif default untuk akun staf GA & teknisi).
2. **Aksesibilitas & Standar Web Modern:** HTML semantik (`<header>`, `<nav>`, `<main>`, `<article>`), elemen `<dialog>` untuk konfirmasi/modal, atribut `aria-current="page"` dan `role="status"` untuk toast, serta dukungan `@media (prefers-reduced-motion: reduce)` untuk animasi progress bar.
3. **Keamanan Data:** Supabase **Row Level Security (RLS)** aktif di semua tabel; sanitasi teks input untuk mencegah XSS; validasi tipe & ukuran file foto sebelum unggah ke Supabase Storage.
4. **Performa, Konkurensi & Efisiensi (Target ≥ 100 Transaksi Bersamaan):**
   - **Kapasitas Konkurensi:** Basis data harus mampu menangani **minimal 100 transaksi bersamaan dalam 1 waktu** (misalnya lonjakan pelaporan mahasiswa secara serentak) tanpa *deadlock*, *race condition*, atau kegagalan koneksi, dengan memanfaatkan *connection pooling* Supabase (**Supavisor / PgBouncer transaction mode**).
   - **Operasi Atomik & Anti-Race Condition:** Penomoran `nomor_tiket` wajib menggunakan PostgreSQL `SEQUENCE` (bukan `MAX()+1`); fitur *Ikut Pantau* dan trigger `maintenance_history` menggunakan constraint `UNIQUE` + operasi atomik (`ON CONFLICT DO NOTHING`) agar aman saat 100+ permintaan masuk bersamaan.
   - **Efisiensi Klien & Query:** Kompresi gambar di sisi klien (Canvas/WebP/JPEG) sebelum upload; indeks PostgreSQL pada `nomor_tiket`, `status`, `gedung_id`, `ruangan_id`, `fasilitas_id`, dan `teknisi_id`.

---

## 7. Arsitektur Teknis & Desain Basis Data Konseptual

### Stack Pilihan (Pendekatan A)
- **Frontend:** HTML5 + Tailwind CSS (terkompilasi via **Vite**) + JavaScript ES Modular.
- **Backend-as-a-Service:** **Supabase** (PostgreSQL, Supabase Auth, Supabase Storage untuk foto *Before–After*, dan RPC/Edge Function untuk login/reset sandi berbasis `NIM + No. Telepon`).

### Skema Relasional Inti (PostgreSQL)

```mermaid
erDiagram
    users_profile ||--o{ laporan : "melapor / ditugaskan"
    gedung ||--o{ lantai : memiliki
    lantai ||--o{ ruangan : memiliki
    ruangan ||--o{ fasilitas : "terdaftar aset"
    laporan }o--|| ruangan : lokasi
    laporan }o--o| fasilitas : "aset terkait"
    laporan ||--o{ laporan_pendukung : "ikut pantau"
    laporan ||--o{ laporan_log : "riwayat status"
    laporan ||--o| pengadaan_sukucadang : "jika stok kosong"
    laporan ||--o| maintenance_history : "otomatis saat selesai"
```

1. **`users_profile`**: `id (uuid, FK auth.users)`, `nim_nip (unique)`, `nama_lengkap`, `no_telepon`, `role ('pelapor' | 'teknisi' | 'admin_ga')`, `spesialisasi ('fisik_sipil' | 'utilitas' | null)`, `poin`, `comfort_mode (boolean)`.
2. **`gedung`**: `id`, `kode_gedung`, `nama_gedung` (Gedung 1, Gedung 2, Area Luar, Workshop).
3. **`lantai`**: `id`, `gedung_id`, `nama_lantai`, `urutan`.
4. **`ruangan`**: `id`, `lantai_id`, `kode_ruangan`, `nama_ruangan`.
5. **`fasilitas`**: `id`, `ruangan_id`, `kode_inventaris`, `nama_aset`, `kategori ('AC' | 'Listrik & Air' | 'Proyektor / AV Kelas' | 'Perabot & Bangunan' | 'Workshop' | 'Area Luar')`, `kondisi`.
6. **`laporan`**: `id`, `nomor_tiket (unique)`, `pelapor_id`, `teknisi_id`, `ruangan_id`, `fasilitas_id`, `kategori`, `judul`, `deskripsi`, `urgensi`, `status`, `sub_status`, `estimasi_menit`, `jadwal_mulai`, `catatan_admin`, `catatan_lapangan`, `foto_before_url`, `foto_after_url`, `created_at`, `started_at`, `completed_at`.
7. **`laporan_pendukung`**: `id`, `laporan_id`, `user_id`, `created_at` (untuk fitur *Ikut Pantau*, unique `(laporan_id, user_id)`).
8. **`laporan_log`**: `id`, `laporan_id`, `actor_id`, `status_lama`, `status_baru`, `catatan`, `created_at`.
9. **`pengadaan_sukucadang`**: `id`, `laporan_id`, `nama_barang`, `jumlah`, `status_pengadaan ('diajukan' | 'disetujui' | 'tersedia')`, `created_at`.
10. **`maintenance_history`**: `id`, `laporan_id (unique)`, `ruangan_id`, `fasilitas_id`, `teknisi_id`, `durasi_menit`, `suku_cadang_diganti`, `foto_before_url`, `foto_after_url`, `tanggal_selesai`.
11. **`ulasan`**: `id`, `laporan_id (unique)`, `pelapor_id`, `rating (1-5)`, `komentar`, `created_at`.

### Strategi Seed Data Aset (2 File Excel)
- Dua file Excel resmi (**Gedung 1** dan **Gedung 2**) akan diparsing menggunakan skrip konversi Python/Node menjadi `supabase/seed.sql` (atau diimpor via skrip admin) dengan normalisasi hierarki `gedung → lantai → ruangan → fasilitas` tanpa duplikasi kode ruangan/inventaris.

---

## 8. Peta Layar & Sistem Desain (Berbasis Stitch)

### Token Desain (Diambil dari `MonitoringPekerjaan.html`)
- **Warna Utama:** Oranye Tua `#EA6113` / `#9A3400` (`light-primary`), Oranye Sedang `#F88F22`, Kuning Keemasan `#FBB931`, Krem Hangat `#FFF8EE` (`light-surface-container-low`), `#FFE3B3` (`light-surface-container`), Putih `#FFFFFF`, Outline `#7A5C4B` (`border-2`).
- **Status Semantik:** Success `#146C2E` / `#D3F8DF`, Warning `#9A3E00` / `#FFE8B8`, Error `#B31919` / `#FFD9D9`.
- **Tipografi:** `Red Hat Text` (Display/Headline), `Instrument Sans` (Body/Label), `Red Hat Mono` (Kode tiket, durasi, jam WIB dengan `tabular-nums`).

### Daftar Layar yang Dibutuhkan
1. **Masuk & Registrasi (`masuk-akun`)**: Login NIM/ID Pegawai + Sandi, Registrasi Mahasiswa, Lupa Sandi (verifikasi NIM + No. Telepon).
2. **Portal Pelapor (`pelapor`)**: Form Lapor 3 Langkah + Deteksi Duplikat (*Ikut Pantau*), Daftar Laporan Saya + Live Tracking 4 Tahap, Detail Foto *Before–After* & Ulasan Bintang.
3. **Panel Teknisi (`teknisi`)**: Daftar Tugas Disposisi, Form Update Progres Lapangan, Toggle `Menunggu Suku Cadang`, Upload Foto *After*.
4. **Panel Super Admin Sarpras / GA (`admin-ga`)** — mengikuti navigasi 4 menu di desain Stitch:
   - `Antrean & Penugasan` (`PanelAdminGA`): Verifikasi laporan baru, tolak/minta foto, disposisi ke salah satu dari 4 teknisi.
   - `Monitoring Pekerjaan` (`MonitoringPekerjaan`): Layar Stitch yang sudah dianalisis (dengan perbaikan: binding data riil Supabase, penambahan filter `Menunggu Suku Cadang`, dan penghubungan tombol ekspor/cetak).
   - `Rekapitulasi Sarpras` (`RekapitulasiSarpras`): Tabel `maintenance_history`, filter periode/gedung, Ekspor CSV/Excel, Cetak Rekap/Slip PDF.
   - `Kelola Teknisi & Aset` (`KelolaTeknisi`): Manajemen akun 4 teknisi & ringkasan inventaris ruangan/fasilitas.

---

## 9. Metrik Keberhasilan & Rencana Pengujian

- **Pengujian Fungsional & Konkurensi:** **Black-Box Testing** pada seluruh skenario RBAC, anti-duplikasi (*Ikut Pantau*), siklus 4 tahap + sub-status `Menunggu Suku Cadang`, trigger `maintenance_history`, ekspor CSV/PDF, serta **uji beban/konkurensi 100 transaksi bersamaan** ke PostgreSQL/Supabase.
- **Target Kinerja Operasional:**
  - Pelapor mengirim laporan dalam **≤ 3 langkah** (< 2 menit).
  - 0% laporan duplikat aktif pada ruangan & kategori yang sama.
  - 100% tiket `Selesai` tercatat otomatis di `maintenance_history` tanpa input ulang manual ke Excel.
