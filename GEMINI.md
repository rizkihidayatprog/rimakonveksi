# Aturan Proyek Rima Konveksi (Persistent Memory)

File ini adalah aturan proyek yang selalu aktif setiap kali agen bekerja di direktori `rimakonveksi`.

## 1. Wajib Membaca & Memperbarui Persistent Memory (`MEMORY.md`)

- **Sebelum memulai pekerjaan**: Selalu baca `MEMORY.md` di root proyek ini terlebih dahulu untuk memahami konteks arsitektur, riwayat perubahan, masalah terbuka, dan keputusan teknis sebelumnya.
- **Setiap kali menyelesaikan aktivitas atau tugas** (eksplorasi, perubahan kode, konfigurasi, debugging, migrasi database, pengujian, atau perbaikan bug): **WAJIB** mencatat apa yang dilakukan ke dalam `MEMORY.md` sebelum memberikan jawaban akhir kepada pengguna.
- **Format pencatatan log aktivitas** di bagian `Log Aktivitas` dalam `MEMORY.md` harus menggunakan Bahasa Indonesia yang jelas agar mudah dipelajari pengguna, dan minimal memuat:
  1. **Tanggal & Judul Aktivitas**
  2. **Tujuan** — masalah atau permintaan yang ditangani.
  3. **Apa yang Dilakukan** — langkah-langkah teknis yang dikerjakan secara ringkas namun jelas.
  4. **File / Komponen Terkait** — daftar file atau layanan yang dibaca/diubah/ditambah.
  5. **Hasil & Verifikasi** — hasil akhir serta cara/status pengujiannya.
  6. **Pelajaran / Catatan Teknis** — penjelasan konsep atau hal penting yang bisa dipelajari dari pekerjaan tersebut.
- **Pembaruan status**: Jika sebuah temuan/masalah di bagian `Temuan & Masalah Terbuka` sudah diselesaikan, atau arsitektur berubah, perbarui juga bagian terkait di `MEMORY.md` agar selalu sinkron dengan kondisi terbaru proyek.

## 2. Catatan Konvensi Proyek

- Gunakan **Bahasa Indonesia** untuk seluruh komunikasi, catatan di `MEMORY.md`, dan dokumentasi.
- Perhatikan bahwa saat ini kode Laravel berada di root proyek dan juga di folder `backend/`. Selama keduanya masih ada, pastikan konsistensi antar keduanya (atau konfirmasikan jika akan dikonsolidasikan).
- **Wajib Build Ulang APK Flutter**: Setiap kali ada pembaruan kode aplikasi Flutter (`lib/`, `pubspec.yaml`, `android/`), jalankan `./scripts/build-apk.sh` agar file APK terbaru di menu web **Download Aplikasi** (`/download-aplikasi`) selalu tersinkronisasi dengan kode terbaru.
