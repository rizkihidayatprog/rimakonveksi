<?php

use Illuminate\Support\Facades\Route;

use App\Http\Controllers\CekPesananController;
use App\Http\Controllers\KatalogWebController;

Route::get('/', [CekPesananController::class, 'index'])->name('cek-pesanan');
Route::post('/verify', [CekPesananController::class, 'verify'])->name('cek-pesanan.verify');
Route::get('/lacak/{id}', [CekPesananController::class, 'showHasil'])->name('cek-pesanan.hasil');

// Catalog Routes
Route::get('/katalog', [KatalogWebController::class, 'index'])->name('katalog.index');
Route::get('/katalog/{id}', [KatalogWebController::class, 'show'])->name('katalog.show');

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

