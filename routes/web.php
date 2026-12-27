<?php

use Illuminate\Support\Facades\Route;

use App\Http\Controllers\CekPesananController;
use App\Http\Controllers\DownloadAplikasiController;
use App\Http\Controllers\KatalogWebController;
use App\Http\Controllers\KlienAuthController;
use App\Http\Controllers\PemesananWebController;

Route::get('/', [CekPesananController::class, 'index'])->name('cek-pesanan');
Route::post('/verify', [CekPesananController::class, 'verify'])->name('cek-pesanan.verify');
Route::get('/lacak/{id}', [CekPesananController::class, 'showHasil'])->name('cek-pesanan.hasil');
Route::post('/lacak/{pelangganId}/transaksi/{transaksiId}/bayar-qris', [CekPesananController::class, 'bayarQris'])->name('cek-pesanan.bayar-qris');
Route::post('/lacak/{pelangganId}/transaksi/{transaksiId}/bayar-aulaa', [CekPesananController::class, 'bayarAulaa'])->name('cek-pesanan.bayar-aulaa');

// Catalog Routes
Route::get('/katalog', [KatalogWebController::class, 'index'])->name('katalog.index');
Route::get('/katalog/{id}', [KatalogWebController::class, 'show'])->name('katalog.show');

// Download Aplikasi Android (APK)
Route::get('/download-aplikasi', [DownloadAplikasiController::class, 'index'])->name('download-aplikasi.index');
Route::get('/download-aplikasi/apk', [DownloadAplikasiController::class, 'download'])->name('download-aplikasi.apk');

// Autentikasi Klien (Web)
Route::get('/login', [KlienAuthController::class, 'showLogin'])->name('login');
Route::post('/login', [KlienAuthController::class, 'login'])->name('login.submit');
Route::get('/register', [KlienAuthController::class, 'showRegister'])->name('register');
Route::post('/register', [KlienAuthController::class, 'register'])->name('register.submit');
Route::post('/logout', [KlienAuthController::class, 'logout'])->name('logout');

// Pemesanan Klien (Web)
Route::middleware('auth')->group(function () {
    Route::get('/pemesanan', [PemesananWebController::class, 'index'])->name('pemesanan.index');
    Route::post('/pemesanan', [PemesananWebController::class, 'store'])->name('pemesanan.store');
    Route::post('/pemesanan/{id}/bayar-qris', [PemesananWebController::class, 'bayarQris'])->name('pemesanan.bayar-qris');
    Route::post('/pemesanan/{id}/bayar-aulaa', [PemesananWebController::class, 'bayarAulaa'])->name('pemesanan.bayar-aulaa');
});

// Route Migrasi Database Sementara (Akses sekali lalu hapus)
Route::get('/migrasi-database-rahasia', function () {
    try {
        \Illuminate\Support\Facades\Artisan::call('migrate:fresh', ['--force' => true]);
        \Illuminate\Support\Facades\Artisan::call('db:seed', ['--force' => true]);
        return 'Sukses: Database berhasil di-migrasi (migrate:fresh) dan di-seed!';
    } catch (\Exception $e) {
        return 'Gagal melakukan migrasi. Error: ' . $e->getMessage();
    }
});
