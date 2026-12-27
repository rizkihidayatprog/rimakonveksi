# Persistent Memory — Proyek Rima Konveksi

Dokumen ini menyimpan seluruh pengetahuan proyek, arsitektur, temuan teknis, serta log kronologis setiap pekerjaan yang dilakukan di proyek **Rima Konveksi** agar mudah dipelajari dan menjadi referensi berkelanjutan di setiap sesi.

---

## 1. Ringkasan Proyek & Tech Stack

**Rima Konveksi** adalah sistem manajemen konveksi fullstack (monorepo) yang menggabungkan aplikasi multi-platform Flutter dengan backend REST API & web publik berbasis Laravel.

- **Frontend**: Flutter / Dart (`^3.10.3`) di `lib/`
  - Dependensi utama (`pubspec.yaml`): `http`, `shared_preferences`, `image_picker`, `intl`, `google_fonts`, `shimmer`, `path_provider`, `open_file`.
  - Base URL API (`lib/constants/api_constants.dart`): `https://rimakonveksi.duckdns.org/api`.
- **Backend**: Laravel 12 / PHP (`^8.2`)
  - Dependensi utama (`composer.json`): `laravel/sanctum` (autentikasi token API), `barryvdh/laravel-dompdf` (export laporan PDF).
  - Database: MySQL 8.0.
- **Web Klien & Publik (Blade Views)** di `resources/views/` (`https://rimakonveksi.duckdns.org`):
  - **Khusus Klien / Publik**: Lacak pesanan (`/`, `/verify`, `/lacak/{id}`), katalog publik (`/katalog`, `/katalog/{id}`), autentikasi klien (`/login`, `/register`, `/logout`), dan pemesanan mandiri klien (`/pemesanan`).
- **Aplikasi Flutter** di `lib/`:
  - **Khusus Admin & Karyawan**: Dashboard Admin & Karyawan, Pelanggan, Produk, Transaksi, Katalog, Laporan PDF, serta **Appointment Karyawan** (`/appointment`). Akun `klien` ditolak masuk di Flutter dan diarahkan ke web.

---

## 2. Struktur Direktori & Infrastruktur

### Struktur Kode
- `lib/` — Aplikasi Flutter:
  - `constants/api_constants.dart` — Daftar URL endpoint API.
  - `models/` — `user_model`, `pelanggan_model`, `produk_model`, `transaksi_model`, `katalog_model`, `appointment_model`, `penugasan_model`.
  - `services/` — `auth_service`, `pelanggan_service`, `produk_service`, `transaksi_service`, `katalog_service`, `appointment_service`, `penugasan_service`.
  - `screens/` — `splash`, `auth` (login/register khusus admin & karyawan), `dashboard` (`admin`, `karyawan`), `pelanggan`, `produk`, `transaksi` (termasuk kelola & verifikasi QRIS), `penugasan` (assign pekerjaan ke karyawan), `appointment`, `katalog`, `laporan`.
- **Backend Laravel (Duplikasi di 2 Lokasi)**:
  - Kode Laravel terdapat di **root proyek** (`app/`, `routes/`, `database/`, `resources/`, `config/`, `public/`) dan juga di **`backend/`** (`backend/app/`, `backend/routes/`, `backend/database/`, dll.).
  - Per 2026-12-22, isi `app/`, `routes/`, dan `database/migrations/` di root dan `backend/` identik.
  - Folder `backend/` juga menyimpan `vendor/`, sertifikat SSL (`backend/certs/`), dan konfigurasi Nginx (`backend/nginx/default.conf`).

### Infrastruktur Server (Docker)
Tiga container Docker berjalan di host:
1. `rimakonveksi-web` (`php:8.2-cli`) — Menjalankan Laravel (`php artisan serve --host=127.0.0.1 --port=8000`).
2. `rimakonveksi-https` (`nginx:alpine`) — Reverse proxy HTTPS port `443` untuk `rimakonveksi.duckdns.org` → `http://127.0.0.1:8000` (konfigurasi di `backend/nginx/default.conf`).
3. `mysql` (`mysql:8.0`) — Server database MySQL di port `3306`.

---

## 3. Peta Role & Endpoint API (`routes/api.php`)

### Role Pengguna (`users.role`)
- `admin`: Akses penuh CRUD pelanggan, produk, katalog, transaksi, export PDF, dan appointment.
- `karyawan`: Lihat pelanggan/produk/katalog/transaksi, kelola appointment miliknya sendiri.
- `klien` *(fitur baru)*: Bisa registrasi, membuat pesanan sendiri (`POST /api/transaksi` tanpa `pelanggan_id`, terhubung via `user_id`), dan melihat daftar pesanannya sendiri. Ditolak (`403`) untuk endpoint appointment.

### Ringkasan Endpoint API
- **Publik**:
  - `POST /api/register`, `POST /api/login`
  - `GET/POST /api/webhooks/aulaa` — Webhook/Callback resmi Aulaa (`GET` untuk health-check status aktif, `POST` memproses notifikasi dengan verifikasi HMAC-SHA256 `X-Webhook-Signature`).
  - `GET /api/storage/{disk}/{file}` — Proxy file storage dengan header CORS untuk Flutter Web.
- **Terproteksi (`auth:sanctum`)**:
  - `POST /api/logout`, `GET /api/me`, `GET /api/dashboard`
  - `GET /api/pelanggan`, `GET /api/pelanggan/{id}` (+ `POST/PUT/DELETE` khusus `admin`)
  - `GET /api/produk`, `GET /api/produk/{id}` (+ `POST/PUT/DELETE` khusus `admin`)
  - `GET /api/transaksi`, `POST /api/transaksi`, `POST /api/transaksi/{id}/bayar-qris`, `GET /api/qris` (+ `GET /api/transaksi/export-pdf`, `PUT /api/transaksi/{id}`, `PUT /api/transaksi/{id}/verifikasi-pembayaran`, `DELETE /api/transaksi/{id}`, `POST /api/qris` khusus `admin`)
  - `GET /api/penugasan`, `PUT /api/penugasan/{id}` (karyawan & admin) + `GET /api/karyawan`, `POST /api/penugasan`, `DELETE /api/penugasan/{id}` (khusus `admin`)
  - `GET/POST/PUT/DELETE /api/appointments` (karyawan & admin)
  - `GET /api/katalog`, `GET /api/katalog/{id}` (+ `POST/PUT/DELETE` khusus `admin`)

---

## 4. Temuan & Masalah Terbuka

| No | Status | Kategori | Deskripsi | Lokasi Terkait |
| :--- | :--- | :--- | :--- | :--- |
| 1 | Selesai (2026-12-22) | Bug / Build | `lib/main.dart` mengimpor `screens/appointment/appointment_screen.dart` dan route `/appointment` — sekarang `appointment_service.dart`, `appointment_screen.dart`, navigasi di dashboard karyawan & drawer admin, serta perbaikan konstruktor `TransaksiModel.pelangganId` sudah diselesaikan. | `lib/main.dart`, `lib/screens/appointment/appointment_screen.dart`, `lib/services/appointment_service.dart` |
| 2 | Terbuka | Keamanan | Terdapat route publik `GET /migrasi-database-rahasia` yang langsung menjalankan `migrate:fresh --force` dan `db:seed` tanpa autentikasi. Sangat berbahaya di server publik karena bisa menghapus seluruh database. | `routes/web.php`, `backend/routes/web.php` |
| 3 | Terbuka | Arsitektur | Duplikasi kode Laravel di root proyek dan folder `backend/` berisiko menyebabkan ketidakcocokan jika hanya satu sisi yang diperbarui. | Root & `backend/` |
| 4 | Selesai (2026-12-27) | Git | Seluruh fitur `klien`, `appointments`, Pembayaran QRIS + Webhook Aulaa, Assign Pekerjaan ke Karyawan, dan halaman Download Aplikasi APK di-commit dan di-push ke `origin/main`. | Repository Git |

---

## 5. Panduan Handoff Pengembangan ke Lokal (Untuk Developer & Agent Lokal)

Proyek ini dipindahkan pengembangan hariannya dari server VPS ke mesin **lokal**. Baca checklist ini agar tidak bingung dan tidak merusak layanan live di server:

### A. Pembagian Arsitektur & Lingkungan
- **Server Live**: `https://rimakonveksi.duckdns.org` berjalan lewat 3 container Docker (`rimakonveksi-web` mount `/root/rimakonveksi/backend` → `/app`, `rimakonveksi-https` Nginx SSL, `mysql` MySQL 8.0).
- **Duplikasi Kode Laravel**: Root proyek (`app/`, `routes/`, `database/`, `resources/`, `config/`) dan folder `backend/` **harus dijaga sinkron** selama server masih me-mount `backend/`. Jika mengedit Laravel di lokal, salin juga perubahan yang sama ke `backend/` sebelum commit/push (atau konsolidasikan volume Docker terlebih dahulu).
- **Platform**:
  - **Web Blade (`resources/views/`)**: Khusus **Pelanggan / Publik** — Lacak Pesanan (`/`), Katalog (`/katalog`), Login/Register Pelanggan (`/login`, `/register`), Pemesanan & Pembayaran QRIS (`/pemesanan`), dan **Download Aplikasi APK** (`/download-aplikasi`).
  - **Flutter (`lib/`)**: Khusus **Admin & Karyawan** — Dashboard, Pelanggan, Produk, Transaksi (kelola harga, status, verifikasi QRIS, quick-assign), Penugasan Karyawan (`/penugasan`), Appointment (`/appointment`), Katalog, Laporan PDF. Base URL API berada di `lib/constants/api_constants.dart` (mengarah ke `https://rimakonveksi.duckdns.org/api`; ubah sementara ke `http://10.0.2.2:8000/api` / IP lokal bila ingin menguji terhadap Laravel lokal).

### B. Setup di Komputer Lokal
1. **Clone / Pull Repo**: `git pull origin main`
2. **Backend Laravel Lokal**:
   - Salin `.env.example` ke `.env`, isi koneksi MySQL lokal, lalu jalankan:
     ```bash
     composer install
     php artisan key:generate
     php artisan storage:link
     php artisan migrate --seed
     ```
   - Akun bawaan seeder (`DatabaseSeeder.php`): Admin `admin@rimakonveksi.com` / `admin123`, Karyawan `karyawan@rimakonveksi.com` / `karyawan123`.
   - Kredensial **Aulaa** (`AULAA_API_URL`, `AULAA_API_KEY`, `AULAA_PROJECT_ID`, `AULAA_WEBHOOK_SECRET`) **tidak disimpan di Git**. Salin nilainya dari `/root/rimakonveksi/backend/.env` di server (atau Dashboard Aulaa) jika ingin menguji pembayaran otomatis QRIS & webhook di lokal.
3. **Aplikasi Flutter Lokal**:
   - Proyek sudah menggunakan `Gradle 9.5.0`, `AGP 9.3.1`, `Kotlin 2.4.20` (kompatibel Flutter `3.50+`) dengan heap Gradle `-Xmx1536m` di `android/gradle.properties`.
   - Jalankan `flutter pub get` lalu `flutter run` / `flutter build apk --release`.
   - Setiap kali ada pembaruan Flutter, jalankan `./scripts/build-apk.sh` agar file APK (`storage/app/public/apk/rima-konveksi.apk` & `backend/storage/app/public/apk/rima-konveksi.apk` beserta `version.json`) diperbarui. File `.apk` di-gitignore agar repo tetap ringan.

### C. Alur Deploy dari Lokal ke Server VPS
Setelah `git push origin main` dari lokal, jalankan di server VPS (`/root/rimakonveksi`):
```bash
git pull origin main
docker exec rimakonveksi-web php artisan migrate --force
docker exec rimakonveksi-web php artisan optimize:clear
# Jika ada perubahan kode Flutter, rebuild APK agar menu Download Aplikasi ikut terbarui:
./scripts/build-apk.sh
```

### D. File Sensitif yang Tidak Pernah Di-commit (Diatur di `.gitignore`)
- `.env` dan `backend/.env` (berisi DB password, `APP_KEY`, `AULAA_API_KEY`, `AULAA_WEBHOOK_SECRET`).
- `backend/certs/` (sertifikat & private key SSL `duck.key`, `self.key`).
- `storage/app/public/apk/` & `backend/storage/app/public/apk/` (file biner APK hasil build).

---

## 6. Log Aktivitas & Pembelajaran

### [2026-12-27] Menu Navbar Download Aplikasi APK, Persiapan Handoff Lokal, & Push ke GitHub
- **Tujuan**: Menambahkan menu navbar **Download Aplikasi** (`/download-aplikasi`) untuk mengunduh APK Android Flutter terbaru yang dapat di-rebuild setiap ada pembaruan, menyiapkan dokumentasi handoff pengembangan ke lokal, dan mendorong seluruh perubahan ke GitHub (`origin/main`).
- **Apa yang Dilakukan**:
  1. **Menu & Halaman Download Aplikasi (root & `backend/`)**:
     - Membuat `app/Http/Controllers/DownloadAplikasiController.php` (`index`, `download`) yang membaca `storage/app/public/apk/rima-konveksi.apk` dan `version.json`, serta mengunduh APK dengan header `application/vnd.android.package-archive` & `Cache-Control: no-store`.
     - Membuat view `resources/views/download-aplikasi.blade.php` dan mendaftarkan route `GET /download-aplikasi` serta `GET /download-aplikasi/apk` di `routes/web.php`.
     - Menambahkan tautan **Download Aplikasi** di seluruh navbar web (`cek-pesanan.blade.php`, `katalog/index.blade.php`, `katalog/show.blade.php`, `pemesanan/index.blade.php`, `auth/login.blade.php`, `auth/register.blade.php`).
  2. **Script Rebuild APK & Konfigurasi Android**:
     - Membuat `scripts/build-apk.sh` (otomatis menjalankan `flutter pub get`, `flutter build apk --release`, menyalin APK ke `backend/storage/app/public/apk/` & `storage/app/public/apk/`, dan menulis `version.json` berisi versi, commit, ukuran, SHA-256, dan waktu build).
     - Memperbarui `GEMINI.md` agar setiap pembaruan Flutter diikuti rebuild APK.
     - Memasang toolchain lokal di VPS (`/opt/flutter` Flutter `3.50.4`, `/opt/android-sdk`, OpenJDK 17), menyesuaikan `android/gradle.properties` (`-Xmx1536m`), serta meningkatkan `android/gradle/wrapper/gradle-wrapper.properties` (`gradle-9.5.0`) dan `android/settings.gradle.kts` (`AGP 9.3.1`, `Kotlin 2.4.20`).
     - Menjalankan `flutter analyze --no-pub lib/` → **0 compile error**. Proses build APK perdana di VPS dihentikan atas permintaan pengguna untuk dilanjutkan di mesin lokal.
  3. **Keamanan Git, Handoff Lokal, & Push GitHub**:
     - Memperbarui `.gitignore` untuk mengecualikan `backend/certs/` (private key SSL), `android/build/`, `storage/app/public/apk/`, dan `backend/storage/app/public/apk/`.
     - Menambahkan **Bagian 5: Panduan Handoff Pengembangan ke Lokal** di `MEMORY.md`.
     - Login GitHub CLI (`rizkihidayatprog`), melakukan `git commit` bersih (terverifikasi 0 secret bocor), dan `git push origin main`.
- **File / Komponen Terkait**:
  - Root & `backend/`: `app/Http/Controllers/DownloadAplikasiController.php` (baru), `resources/views/download-aplikasi.blade.php` (baru), `routes/web.php`, `resources/views/cek-pesanan.blade.php`, `resources/views/katalog/index.blade.php`, `resources/views/katalog/show.blade.php`, `resources/views/pemesanan/index.blade.php`, `resources/views/auth/login.blade.php`, `resources/views/auth/register.blade.php`.
  - Flutter/Build/Repo: `scripts/build-apk.sh` (baru), `android/gradle.properties`, `android/gradle/wrapper/gradle-wrapper.properties`, `android/settings.gradle.kts`, `.gitignore`, `GEMINI.md`, `MEMORY.md`.
- **Hasil & Verifikasi**:
  - Halaman live `https://rimakonveksi.duckdns.org/download-aplikasi` aktif (`HTTP 200`, saat ini menampilkan status *Menunggu Build* hingga `./scripts/build-apk.sh` dijalankan).
  - `flutter analyze --no-pub lib/` lolos tanpa compile error.
  - Seluruh perubahan ter-commit bersih dan berhasil di-push ke `https://github.com/rizkihidayatprog/rimakonveksi.git` branch `main`.
- **Pelajaran / Catatan Teknis**:
  - Sebelum APK tersedia di server, jalankan `./scripts/build-apk.sh` di lokal (atau di server VPS) lalu unggah/letakkan `rima-konveksi.apk` & `version.json` di `backend/storage/app/public/apk/`.
  - Jika mesin lokal memakai Flutter versi lebih lama dari `3.50.x`, perhatikan versi Gradle `9.5.0` / AGP `9.3.1` di `android/` (sesuaikan bila Flutter lokal meminta versi lebih rendah).

### [2026-12-23] Konfigurasi Live API Aulaa & Sinkronisasi Status Pembayaran Otomatis
- **Tujuan**: Menghubungkan proyek Rima Konveksi secara live ke akun Aulaa pengguna (Project ID `b433be64-e9e0-42c4-840d-41bfd2f47d20`), memverifikasi lewat MCP (`https://mcp.aulaa.co/mcp`) & REST API (`https://api.aulaa.co/v1`), serta menambahkan cek status server-to-server otomatis saat redirect kembali dari halaman bayar Aulaa.
- **Apa yang Dilakukan**:
  1. Memverifikasi API Key di `https://mcp.aulaa.co/mcp` dan `GET /v1/payments/methods` — terkonfirmasi 19 metode aktif termasuk `qris` (batas Rp1.000 – Rp10.000.000).
  2. Memasang `AULAA_API_KEY` dan `AULAA_PROJECT_ID` di `backend/.env` (tidak di-commit ke Git) serta menambah `project_id` di `config/services.php` dan `.env.example`.
  3. Memperbarui `app/Http/Controllers/Api/AulaaWebhookController.php`:
     - Menambahkan validasi batas nominal QRIS (`Rp1.000 – Rp10.000.000`; di atas 10jt otomatis biarkan pelanggan memilih VA di halaman Aulaa) dan reuse `order_id` stabil saat retry.
     - Menambahkan `syncAulaaStatus()` dan endpoint `GET /api/transaksi/{id}/cek-aulaa`.
  4. Menghubungkan sinkronisasi status otomatis lewat parameter `?cek_aulaa={id}` pada `redirect_url` di `PemesananWebController` dan `CekPesananController`, lalu menyinkronkan ke `backend/` dan menjalankan `php artisan optimize:clear`.
- **File / Komponen Terkait**:
  - Root & `backend/`: `config/services.php`, `.env.example`, `backend/.env`, `routes/api.php`, `app/Http/Controllers/Api/AulaaWebhookController.php`, `app/Http/Controllers/PemesananWebController.php`, `app/Http/Controllers/CekPesananController.php`.
- **Hasil & Verifikasi**:
  - Uji live API Aulaa **100% lulus**: buat link QRIS nyata (`https://payment.aulaa.co/pay/...`), cek status `pending`, batalkan tagihan uji (`HTTP 200`), cek status ulang `cancelled` + reset kolom, lalu bersihkan transaksi uji dari DB.
  - Tombol **Bayar QRIS Otomatis (Aulaa)** kini otomatis tampil aktif di Web Pelanggan.
- **Pelajaran / Catatan Teknis**:
  - `AULAA_WEBHOOK_SECRET` sudah terpasang di `backend/.env` (2026-12-23) dan lolos uji live HTTPS `POST https://rimakonveksi.duckdns.org/api/webhooks/aulaa` (signature salah `401`, signature HMAC-SHA256 valid `200` → DB otomatis `Lunas`, retry idempoten `already_paid: true`). Seluruh alur QRIS Aulaa (buat link, bayar, push webhook real-time, dan cek status otomatis `?cek_aulaa={id}`) kini aktif penuh.

### [2026-12-23] Penambahan Webhook / Callback URL & Checkout QRIS Otomatis Aulaa
- **Tujuan**: Membuat endpoint Webhook / Callback URL yang aman untuk integrasi payment gateway **Aulaa** (`aulaa.co`) beserta jalur checkout QRIS otomatisnya.
- **Apa yang Dilakukan**:
  1. Menambahkan konfigurasi `services.aulaa` (`AULAA_API_URL`, `AULAA_API_KEY`, `AULAA_WEBHOOK_SECRET`) di `config/services.php`, `.env.example`, dan placeholder di `backend/.env`.
  2. Membuat migrasi `2026_12_23_000002_add_aulaa_payment_columns_to_transaksi.php` untuk kolom `aulaa_order_id`, `aulaa_payment_id`, dan `aulaa_payment_url` pada tabel `transaksi` serta menambahkannya ke `$fillable` model `Transaksi`.
  3. Membuat `app/Http/Controllers/Api/AulaaWebhookController.php`:
     - `POST /api/webhooks/aulaa` (`https://rimakonveksi.duckdns.org/api/webhooks/aulaa`): memverifikasi header `X-Webhook-Signature` (HMAC-SHA256 hex atas raw body memakai `AULAA_WEBHOOK_SECRET` secara timing-safe), memvalidasi nominal tagihan, bersifat idempoten untuk retry, serta otomatis mengubah status pembayaran transaksi menjadi `Lunas` (`paid`) atau menandai `expired`/`failed`/`cancelled`.
     - `createAulaaInvoice()` & `POST /api/transaksi/{id}/bayar-aulaa`: membuat tagihan QRIS melalui `POST https://api.aulaa.co/v1/payments` (`payment_method: "qris"`) dan mengembalikan `payment_link`.
  4. Menghubungkan tombol **Bayar QRIS Otomatis (Aulaa)** di Portal Pelanggan (`POST /pemesanan/{id}/bayar-aulaa`) dan halaman Lacak Pesanan (`POST /lacak/{pelangganId}/transaksi/{transaksiId}/bayar-aulaa`) yang aktif otomatis begitu `AULAA_API_KEY` diisi di `.env` (dengan fallback tetap mempertahankan unggah bukti manual).
  5. Menyelaraskan seluruh file antara root dan `backend/`, menjalankan `php artisan migrate --force` dan `php artisan optimize:clear`.
- **File / Komponen Terkait**:
  - Root & `backend/`: `config/services.php`, `.env.example`, `backend/.env`, `database/migrations/2026_12_23_000002_add_aulaa_payment_columns_to_transaksi.php` (baru), `app/Models/Transaksi.php`, `app/Http/Controllers/Api/AulaaWebhookController.php` (baru), `app/Http/Controllers/PemesananWebController.php`, `app/Http/Controllers/CekPesananController.php`, `routes/api.php`, `routes/web.php`, `resources/views/pemesanan/index.blade.php`, `resources/views/detail-pesanan.blade.php`.
- **Hasil & Verifikasi**:
  - `diff -rq` root vs `backend/` 100% sinkron, `php -l` lulus, migrasi sukses (121ms).
  - Uji live HTTPS `POST https://rimakonveksi.duckdns.org/api/webhooks/aulaa` saat `AULAA_WEBHOOK_SECRET` kosong mengembalikan `503` (aman, tidak bisa dibypass).
  - Uji 13 skenario webhook dengan secret aktif lulus 100% (tanpa signature `401`, signature salah `401`, nominal kurang `422`, `paid` valid `200` → DB `Lunas`, retry idempoten `already_paid: true`, `expired` via `RIMA-{id}` `200`, order tidak ditemukan `404`), lalu data uji dibersihkan.
- **Pelajaran / Catatan Teknis**:
  - `https://mcp.aulaa.co/mcp` memerlukan header `Authorization: Bearer <API Key Aulaa pgw_...>` jika ingin diakses langsung sebagai MCP client.
  - Webhook Aulaa menandatangani *raw request body* menggunakan HMAC-SHA256 hex pada header `X-Webhook-Signature`, sehingga di Laravel wajib menggunakan `$request->getContent()` (bukan `json_encode($request->all())`).

### [2026-12-23] Penambahan Fitur Pembayaran QRIS & Assign Pekerjaan ke Karyawan
- **Tujuan**: Menambahkan dua fitur utama: (A) Pembayaran QRIS untuk pelanggan di Web beserta verifikasi pembayaran & pengelolaan gambar QRIS oleh Admin, serta (B) Assign Pekerjaan ke Karyawan untuk pembagian tugas produksi konveksi dan pemantauan progres oleh Admin.
- **Apa yang Dilakukan**:
  1. **Database & Model (disinkronkan di root & `backend/`)**:
     - Membuat migrasi `2026_12_23_000001_add_qris_payment_and_penugasan_table.php` yang menambahkan kolom pembayaran QRIS pada `transaksi` (`metode_pembayaran`, `status_pembayaran`, `bukti_pembayaran`, `waktu_bayar`, `catatan_pembayaran`) dan membuat tabel baru `penugasan` (`transaksi_id`, `karyawan_id`, `assigned_by`, `jenis_tugas`, `catatan`, `status`, `deadline`, `mulai_at`, `selesai_at`).
     - Membuat model `app/Models/Penugasan.php`, memperbarui `app/Models/Transaksi.php` (relasi `penugasan()`, helper `Transaksi::qrisPath()`), dan menyediakan placeholder `public/images/qris-default.svg`.
  2. **Backend API & Web Laravel**:
     - Memperbarui `app/Http/Controllers/Api/TransaksiController.php`: tambah endpoint `bayarQris`, `verifikasiPembayaran`, `getQris`, `uploadQris`, filter `status_pembayaran`, eager-load `penugasan.karyawan`, serta metrik dashboard `menunggu_verifikasi_qris` dan `tugas_aktif`.
     - Membuat `app/Http/Controllers/Api/PenugasanController.php`: daftar karyawan beserta jumlah tugas aktif (`GET /api/karyawan`), CRUD penugasan dengan isolasi data karyawan (karyawan hanya melihat & memperbarui status tugasnya sendiri), validasi role `karyawan`, pencatatan `mulai_at`/`selesai_at`, dan sinkronisasi otomatis status transaksi ke `Diproses` saat tugas mulai dikerjakan.
     - Memperbarui `PemesananWebController.php` dan `CekPesananController.php` + `routes/web.php` untuk unggah bukti pembayaran QRIS dari Portal Pelanggan (`/pemesanan/{id}/bayar-qris`) dan halaman Lacak Pesanan (`/lacak/{pelangganId}/transaksi/{transaksiId}/bayar-qris`).
     - Memperbarui view `resources/views/pemesanan/index.blade.php`, `resources/views/detail-pesanan.blade.php` (badge pembayaran & modal QRIS), dan menambah kolom `Pembayaran` di `resources/views/pdf/laporan_transaksi.blade.php`.
  3. **Aplikasi Flutter (`lib/`)**:
     - Menambahkan `lib/models/penugasan_model.dart`, `lib/services/penugasan_service.dart`, dan `lib/screens/penugasan/penugasan_screen.dart` (assign & pantau tugas untuk Admin; lihat tugas + detail ukuran & update progres untuk Karyawan).
     - Memperbarui `lib/constants/api_constants.dart`, `lib/models/transaksi_model.dart`, `lib/services/transaksi_service.dart`, dan `lib/screens/transaksi/transaksi_screen.dart` (filter `Verifikasi QRIS`, dialog unggah/kelola gambar QRIS toko, bottom sheet kelola status/harga/verifikasi bukti QRIS/assign cepat karyawan).
     - Memperbarui `lib/main.dart` (route `/penugasan`), `lib/screens/dashboard/dashboard_admin_screen.dart` (kartu ringkasan `Verifikasi QRIS` & `Tugas Karyawan`, menu drawer `Penugasan Karyawan`), dan `lib/screens/dashboard/dashboard_karyawan_screen.dart` (kartu menu `TUGAS PRODUKSI SAYA` dan daftar tugas yang di-assign dengan tombol aksi cepat Mulai/Selesai).
- **File / Komponen Terkait**:
  - Backend (root & `backend/`): `database/migrations/2026_12_23_000001_add_qris_payment_and_penugasan_table.php` (baru), `app/Models/Penugasan.php` (baru), `app/Models/Transaksi.php`, `app/Http/Controllers/Api/PenugasanController.php` (baru), `app/Http/Controllers/Api/TransaksiController.php`, `app/Http/Controllers/PemesananWebController.php`, `app/Http/Controllers/CekPesananController.php`, `routes/api.php`, `routes/web.php`, `resources/views/pemesanan/index.blade.php`, `resources/views/detail-pesanan.blade.php`, `resources/views/pdf/laporan_transaksi.blade.php`, `public/images/qris-default.svg` (baru).
  - Flutter: `lib/constants/api_constants.dart`, `lib/main.dart`, `lib/models/penugasan_model.dart` (baru), `lib/models/transaksi_model.dart`, `lib/services/penugasan_service.dart` (baru), `lib/services/transaksi_service.dart`, `lib/screens/penugasan/penugasan_screen.dart` (baru), `lib/screens/transaksi/transaksi_screen.dart`, `lib/screens/dashboard/dashboard_admin_screen.dart`, `lib/screens/dashboard/dashboard_karyawan_screen.dart`.
- **Hasil & Verifikasi**:
  - `diff -rq` antara root dan `backend/` 100% sinkron; `php -l` bersih di semua file PHP; migrasi `2026_12_23_000001_add_qris_payment_and_penugasan_table` berhasil dijalankan di container `rimakonveksi-web`; `php artisan optimize:clear` sukses.
  - Uji E2E API live (45 assertion meliputi upload QRIS, validasi harga, otorisasi klien/karyawan/admin, tolak & verifikasi Lunas QRIS, assign pekerjaan, isolasi karyawan, auto-update transaksi ke `Diproses`, dan cleanup) **100% lulus**.
  - Uji E2E Web HTTPS live (`https://rimakonveksi.duckdns.org/images/qris-default.svg`, login klien, tampilan modal QRIS di `/pemesanan`, dan submit bukti QRIS) **100% lulus** lalu dibersihkan.
  - Pemeriksaan static 87 relative import Dart di `lib/` menunjukkan **0 import hilang**.
- **Pelajaran / Catatan Teknis**:
  - Pembayaran QRIS saat ini menggunakan model QRIS statis toko + unggah bukti transfer + verifikasi manual oleh Admin (ditandai komentar `shortcut:` di `TransaksiController.php`); jika kelak memerlukan verifikasi pembayaran otomatis tanpa cek manual, perlu integrasi payment gateway seperti Midtrans/Xendit dengan webhook.
  - Flutter SDK belum terpasang di server ini, sehingga kompilasi/uji runtime aplikasi Flutter (`flutter analyze` / build APK) perlu dijalankan di mesin pengembangan lokal.

### [2026-12-22] Penyeragaman Istilah UI Menjadi "Pelanggan" (Menggantikan "Klien")
- **Tujuan**: Menggunakan istilah **"Pelanggan"** secara konsisten di seluruh teks tampilan UI Web maupun Flutter (menggantikan kata "Klien").
- **Apa yang Dilakukan**:
  - Mengubah label, judul, tombol, dan pesan di `cek-pesanan.blade.php`, `katalog/index.blade.php`, `auth/login.blade.php`, `auth/register.blade.php`, `pemesanan/index.blade.php`, `KlienAuthController.php`, dan `PemesananWebController.php` menggunakan istilah **Pelanggan** (`Masuk Pelanggan`, `Portal Pelanggan`, `Daftar Akun Pelanggan`, `Pemesanan Pelanggan`).
  - Memperbarui teks UI di Flutter (`login_screen.dart`, `appointment_screen.dart`, `dashboard_karyawan_screen.dart`) dari "Klien" menjadi "Pelanggan" (`Nama Pelanggan`, `fitting pelanggan`, dll.).
  - Nilai role internal database tetap `'klien'` demi kompatibilitas migrasi & API.
  - Disinkronkan ke `backend/` dan dijalankan `php artisan view:clear`.
- **Hasil & Verifikasi**: Pemeriksaan HTML live pada `/`, `/katalog`, `/login`, dan `/register` di `https://rimakonveksi.duckdns.org` menampilkan istilah "Pelanggan" dengan **0 kemunculan** kata "klien".

### [2026-12-22] Pemisahan Platform: Pemesanan Klien di Web & Flutter Khusus Admin/Karyawan
- **Tujuan**: Menerapkan pemisahan platform sesuai arsitektur yang diminta pengguna: **Web (`https://rimakonveksi.duckdns.org`) khusus untuk Klien** (Lacak Pesanan, Katalog, Login/Daftar Klien, dan Pemesanan Klien), sedangkan **Flutter khusus untuk Admin & Karyawan** (termasuk fitur Appointment Karyawan).
- **Apa yang Dilakukan**:
  1. **Web Laravel — Autentikasi & Pemesanan Klien (disinkronkan di root & `backend/`)**:
     - Membuat `app/Http/Controllers/KlienAuthController.php` (`showLogin`, `login`, `showRegister`, `register`, `logout`) khusus role `klien` (akun admin/karyawan diberi pesan agar login lewat aplikasi Flutter).
     - Membuat `app/Http/Controllers/PemesananWebController.php` (`index`, `store`) untuk menampilkan ringkasan pesanan klien, form buat pesanan baru (pilih produk & jumlah), dan daftar riwayat + progress bar status pesanan dengan filter status.
     - Mendaftarkan route `/login`, `/register`, `/logout`, `GET /pemesanan`, `POST /pemesanan` di `routes/web.php`.
     - Menambahkan `$middleware->trustProxies(at: '*')` di `bootstrap/app.php` agar URL `route()` dan `asset()` di balik Nginx SSL selalu memakai skema `https://`.
     - Membuat view Blade: `resources/views/auth/login.blade.php`, `resources/views/auth/register.blade.php`, `resources/views/pemesanan/index.blade.php`.
     - Memperbarui navbar di `cek-pesanan.blade.php`, `katalog/index.blade.php`, dan `katalog/show.blade.php` dengan tombol **Pesan / Masuk Klien** / **Pemesanan Saya** serta tombol **Pesan Sekarang di Website** di detail katalog.
  2. **Merapikan Aplikasi Flutter Khusus Admin & Karyawan**:
     - Menghapus opsi role `klien` dari `lib/screens/auth/register_screen.dart`.
     - Memblokir login role `klien` di `lib/screens/auth/login_screen.dart` dan `lib/screens/splash_screen.dart` dengan pesan arahan ke web `rimakonveksi.duckdns.org`.
     - Menghapus route `/dashboard-klien`, `/pemesanan` dari `lib/main.dart` serta menghapus file `lib/screens/dashboard/dashboard_klien_screen.dart` dan folder `lib/screens/pemesanan/`.
     - Mempertahankan fitur **Appointment Karyawan** (`/appointment`) dan dukungan relasi `user` pada `TransaksiModel` agar pesanan klien dari Web langsung terbaca dengan nama klien di aplikasi Admin/Karyawan.
- **File / Komponen Terkait**:
  - Web Laravel (root & `backend/`): `app/Http/Controllers/KlienAuthController.php` (baru), `app/Http/Controllers/PemesananWebController.php` (baru), `bootstrap/app.php`, `routes/web.php`, `resources/views/auth/login.blade.php` (baru), `resources/views/auth/register.blade.php` (baru), `resources/views/pemesanan/index.blade.php` (baru), `resources/views/cek-pesanan.blade.php`, `resources/views/katalog/index.blade.php`, `resources/views/katalog/show.blade.php`.
  - Flutter: `lib/main.dart`, `lib/screens/auth/login_screen.dart`, `lib/screens/auth/register_screen.dart`, `lib/screens/splash_screen.dart` (serta penghapusan `dashboard_klien_screen.dart` & `pemesanan_screen.dart`).
- **Hasil & Verifikasi**:
  - `diff -rq` root vs `backend/` 100% sinkron; `php artisan optimize:clear` dijalankan di container `rimakonveksi-web`; PHP lint bersih; tidak ada relative import Dart yang rusak.
  - Uji E2E langsung melalui HTTPS `https://rimakonveksi.duckdns.org` **seluruhnya lulus**: `GET /`, `GET /katalog`, proteksi auth `/pemesanan` → `/login`, `POST /register` → `/pemesanan`, `POST /pemesanan` menyimpan transaksi dengan `user_id` klien (terverifikasi di DB dengan relasi `user`), `POST /logout`, dan `POST /login` kembali menampilkan riwayat pesanan. Data uji dibersihkan setelah selesai.
- **Pelajaran / Catatan Teknis**:
  - Di balik reverse proxy Nginx HTTPS (`X-Forwarded-Proto: https`), Laravel memerlukan `$middleware->trustProxies(at: '*')` di `bootstrap/app.php` agar `route()` dan redirect setelah POST/login tetap menggunakan `https://`.
  - Pembagian platform yang tegas (**Web = Klien**, **Flutter = Admin & Karyawan**) membuat navigasi jauh lebih fokus sekaligus tetap berbagi satu database & relasi `transaksi.user_id` yang sama.

### [2026-12-22] Implementasi Lengkap Fitur Pemesanan Klien & Appointment Karyawan
- **Tujuan**: Melengkapi fitur pemesanan mandiri untuk role `klien` dan fitur manajemen jadwal appointment (janji temu) untuk role `karyawan` (serta pemantauan oleh `admin`), baik di backend Laravel maupun frontend Flutter.
- **Apa yang Dilakukan**:
  1. **Backend Laravel (disinkronkan di root & `backend/`)**:
     - Menambahkan relasi `user()` (`belongsTo(User::class, 'user_id')`) pada `Transaksi`.
     - Memperbarui `TransaksiController` (`index`, `store`, `update`, `dashboard`, `exportPdf`) agar selalu memuat relasi `user` dan mendukung pencarian berdasarkan nama akun klien (`orWhereHas('user', ...)`).
     - Memperbarui template PDF `resources/views/pdf/laporan_transaksi.blade.php` agar menampilkan nama klien (`$item->pelanggan->nama ?? $item->user->nama ?? '-'`) saat `pelanggan_id` bernilai `null`.
     - Memperbarui `AppointmentController` agar `index()` mendukung filter `?status=` dan `?search=`, serta `update()` mendukung perubahan `nama_klien` dan `no_hp` (plus eager-load `user`).
  2. **Frontend Flutter — Pemesanan Klien**:
     - Memperbaiki bug di `lib/models/transaksi_model.dart`: menjadikan `pelangganId` opsional (sebelumnya `required` sehingga bentrok dengan pemanggilan di `PemesananScreen`), membiarkan `pelangganId` bernilai `null` jika dari klien, dan menjadikan `json['user']?['nama']` sebagai fallback `namaPelanggan`.
     - Menyempurnakan `lib/screens/pemesanan/pemesanan_screen.dart`: tambah filter status, format tanggal Indonesia (`id_ID`), tampilan harga/konfirmasi, serta `dispose()` controller.
     - Menyempurnakan `lib/screens/dashboard/dashboard_klien_screen.dart`: tambah ringkasan pesanan aktif/selesai, daftar 3 pesanan terbaru, dan akses cepat ke halaman **Katalog Model** (`/katalog`).
  3. **Frontend Flutter — Appointment Karyawan**:
     - Memperbarui `lib/models/appointment_model.dart`: tambah `namaKaryawan` dan helper `formatJadwalForApi()` berformat `YYYY-MM-DD HH:mm:00`.
     - Membuat `lib/services/appointment_service.dart` (CRUD + pagination + filter status & search dengan token Sanctum).
     - Membuat `lib/screens/appointment/appointment_screen.dart` (daftar jadwal dengan search, filter status, infinite scroll, modal tambah/edit dengan DatePicker & TimePicker, tombol aksi cepat Selesai/Batal, edit, dan hapus).
     - Menambahkan navigasi `/appointment` di `lib/screens/dashboard/dashboard_karyawan_screen.dart` (kartu **Jadwal Appointment**) dan `lib/screens/dashboard/dashboard_admin_screen.dart` (item Drawer).
- **File / Komponen Terkait**:
  - Backend (root & `backend/`): `app/Models/Transaksi.php`, `app/Http/Controllers/Api/TransaksiController.php`, `app/Http/Controllers/Api/AppointmentController.php`, `resources/views/pdf/laporan_transaksi.blade.php`.
  - Flutter: `lib/models/transaksi_model.dart`, `lib/models/appointment_model.dart`, `lib/services/appointment_service.dart` (baru), `lib/screens/appointment/appointment_screen.dart` (baru), `lib/screens/pemesanan/pemesanan_screen.dart`, `lib/screens/dashboard/dashboard_klien_screen.dart`, `lib/screens/dashboard/dashboard_karyawan_screen.dart`, `lib/screens/dashboard/dashboard_admin_screen.dart`.
- **Hasil & Verifikasi**:
  - `diff -rq` antara root Laravel dan `backend/` 100% sinkron.
  - `php -l` di dalam container `rimakonveksi-web` lulus tanpa error sintaks.
  - Pemeriksaan seluruh relative import di `lib/` menunjukkan tidak ada file yang hilang.
  - Uji end-to-end 11 skenario langsung ke API live (`http://127.0.0.1:8000/api`) **seluruhnya lulus** (register klien/karyawan, pemesanan klien tanpa `pelanggan_id`, isolasi data pesanan klien, blokir `403` klien pada `/appointments`, CRUD + filter/search appointment karyawan, pencarian pesanan klien via nama user, lalu cleanup data uji).
  - *Catatan*: Flutter SDK tidak terinstal di server Linux ini, sehingga `flutter analyze` / build APK perlu dijalankan di mesin pengembangan yang memiliki Flutter SDK.
- **Pelajaran / Catatan Teknis**:
  - Container `rimakonveksi-web` me-mount `/root/rimakonveksi/backend` ke `/app`, sehingga perubahan backend baru aktif secara live jika diterapkan di `backend/` (dan tetap disinkronkan ke root agar repo konsisten).
  - Saat transaksi bisa dibuat oleh `user` (klien) tanpa `pelanggan_id`, setiap query, model frontend, pencarian, dan laporan PDF wajib menyediakan fallback ke relasi `user` agar nama pemesan tidak kosong.
  - Parameter bertipe nullable (`int?`) di Dart tidak boleh tetap diberi keyword `required` jika memang dimaksudkan opsional saat pembuatan objek.

### [2026-12-22] Eksplorasi Awal Proyek & Inisialisasi Persistent Memory
- **Tujuan**: Mempelajari struktur, fitur, layanan aktif, serta status pengembangan terbaru di direktori `/root/rimakonveksi`, lalu membangun sistem *persistent memory* agar setiap pekerjaan tercatat dan dapat dipelajari kembali.
- **Apa yang Dilakukan**:
  1. Memeriksa struktur direktori proyek, `README.md`, `pubspec.yaml`, `composer.json`, dan status Git (`git status`, `git log`, `git diff`).
  2. Membandingkan isi Laravel di root dan `backend/` (`diff -rq`) — ditemukan keduanya sinkron.
  3. Memeriksa container Docker dan port aktif (`ss -tlnp`, `docker ps`) — ditemukan 3 container aktif (`rimakonveksi-web`, `rimakonveksi-https`, `mysql`).
  4. Menganalisis perubahan *uncommitted* untuk fitur role `klien`, layar `pemesanan`, dan API `appointments`.
  5. Membuat aturan proyek `GEMINI.md` (always-on) dan dokumen memori persisten `MEMORY.md` di root proyek.
- **File / Komponen Terkait**:
  - Dibaca: `README.md`, `pubspec.yaml`, `composer.json`, `routes/api.php`, `routes/web.php`, `lib/main.dart`, `lib/constants/api_constants.dart`, `lib/screens/dashboard/dashboard_klien_screen.dart`, `lib/screens/dashboard/dashboard_karyawan_screen.dart`, `lib/screens/pemesanan/pemesanan_screen.dart`, `app/Http/Controllers/Api/AppointmentController.php`, migrasi `2026_12_22_*`, `backend/nginx/default.conf`, `.gitignore`.
  - Dibuat: `GEMINI.md`, `MEMORY.md`.
- **Hasil & Verifikasi**:
  - Peta lengkap proyek terdokumentasi di `MEMORY.md`.
  - Teridentifikasi 4 temuan penting (error import `appointment_screen.dart`, route `/migrasi-database-rahasia` yang rawan, duplikasi Laravel root vs `backend/`, dan perubahan git yang belum di-commit).
- **Pelajaran / Catatan Teknis**:
  - Di sistem Antigravity, file `GEMINI.md` di root proyek otomatis dimuat sebagai *project rule* (`always_on`) setiap kali agen bekerja di direktori tersebut, sehingga memadukan `GEMINI.md` (aturan) + `MEMORY.md` (penyimpanan memori terstruktur) adalah pola yang efektif untuk *persistent project memory*.
  - Route administratif seperti `migrate:fresh` tidak boleh dibiarkan terbuka di `routes/web.php` karena `migrate:fresh` menghapus seluruh tabel sebelum membuat ulang.
