# Black-Box Testing Checklist — SIPERFAS CWE / HI TEK CWE

| ID | Modul | Skenario Uji | Hasil yang Diharapkan | Status |
| :--- | :--- | :--- | :--- | :--- |
| BB-01 | Auth & RBAC | Mahasiswa daftar mandiri di `masuk-akun.html` dengan NIM, Nama, No. Telepon, Password | Akun terbuat di `auth.users` & `users_profile` (`role='pelapor'`), langsung masuk ke `/index.html` | [ ] |
| BB-02 | Auth & RBAC | Lupa sandi dengan NIM + No. Telepon yang belum terdaftar | Sistem menampilkan pesan & mengarahkan ke tab Registrasi Mahasiswa | [ ] |
| BB-03 | Auth & RBAC | Pelapor mencoba membuka `/admin/monitoring.html` atau `/teknisi.html` | Otomatis diredirect kembali ke `/index.html` | [ ] |
| BB-04 | Pelapor | Lapor kerusakan 3 langkah (`Gedung → Lantai → Ruangan → Kategori → Deskripsi → Foto`) | Foto terkompresi, tiket baru terbuat dengan nomor `#CWE-YYYY-XXXX` | [ ] |
| BB-05 | Anti-Duplikasi | Pelapor lain memilih ruangan & kategori yang sudah punya tiket aktif | Muncul banner **Laporan Aktif Sudah Ada** + tombol **+1 Ikut Pantau** | [ ] |
| BB-06 | Admin GA | Buka `/admin/antrean.html`, pilih teknisi & jadwal mulai, klik **Verifikasi & Disposisi** | Status berubah menjadi `Diverifikasi`, tiket pindah ke `Monitoring Pekerjaan` & panel teknisi | [ ] |
| BB-07 | Teknisi | Buka `/teknisi.html`, ubah sub-status ke `Menunggu Suku Cadang` & ajukan suku cadang | Data tersimpan di `pengadaan_sukucadang`, badge tampil di Monitoring Admin & Portal Pelapor | [ ] |
| BB-08 | Teknisi & Trigger | Teknisi unggah foto After & klik **Selesaikan Pekerjaan** | Status menjadi `Selesai`, baris baru otomatis muncul di `maintenance_history` | [ ] |
| BB-09 | Rekapitulasi | Buka `/admin/rekapitulasi.html`, klik **Ekspor CSV / Excel** dan **Cetak Rekap PDF** | File `.csv` terunduh rapi & dialog cetak PDF terbuka tanpa header/navigasi web | [ ] |
| BB-10 | Konkurensi | Jalankan `node scripts/load_test_100.mjs` | 100/100 transaksi selesai tanpa deadlock atau error duplikasi | [ ] |
