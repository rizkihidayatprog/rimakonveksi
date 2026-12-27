<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::table('transaksi', function (Blueprint $table) {
            $table->string('metode_pembayaran', 30)->nullable()->after('total_harga');
            $table->string('status_pembayaran', 30)->default('Belum Bayar')->after('metode_pembayaran');
            $table->string('bukti_pembayaran')->nullable()->after('status_pembayaran');
            $table->timestamp('waktu_bayar')->nullable()->after('bukti_pembayaran');
            $table->string('catatan_pembayaran')->nullable()->after('waktu_bayar');
        });

        Schema::create('penugasan', function (Blueprint $table) {
            $table->id();
            $table->foreignId('transaksi_id')->constrained('transaksi')->cascadeOnDelete();
            $table->foreignId('karyawan_id')->constrained('users')->cascadeOnDelete();
            $table->foreignId('assigned_by')->nullable()->constrained('users')->nullOnDelete();
            $table->string('jenis_tugas', 100);
            $table->text('catatan')->nullable();
            $table->string('status', 30)->default('Ditugaskan');
            $table->date('deadline')->nullable();
            $table->timestamp('mulai_at')->nullable();
            $table->timestamp('selesai_at')->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('penugasan');

        Schema::table('transaksi', function (Blueprint $table) {
            $table->dropColumn([
                'metode_pembayaran',
                'status_pembayaran',
                'bukti_pembayaran',
                'waktu_bayar',
                'catatan_pembayaran',
            ]);
        });
    }
};
