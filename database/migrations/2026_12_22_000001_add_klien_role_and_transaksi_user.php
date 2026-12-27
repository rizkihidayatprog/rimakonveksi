<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        DB::statement("ALTER TABLE users MODIFY role ENUM('admin', 'karyawan', 'klien') NOT NULL DEFAULT 'karyawan'");

        Schema::table('transaksi', function (Blueprint $table) {
            $table->foreignId('user_id')->nullable()->after('id')->constrained('users')->nullOnDelete();
            $table->foreignId('pelanggan_id')->nullable()->change();
        });
    }

    public function down(): void
    {
        Schema::table('transaksi', function (Blueprint $table) {
            $table->dropConstrainedForeignId('user_id');
            $table->foreignId('pelanggan_id')->nullable(false)->change();
        });

        DB::statement("ALTER TABLE users MODIFY role ENUM('admin', 'karyawan') NOT NULL DEFAULT 'karyawan'");
    }
};
