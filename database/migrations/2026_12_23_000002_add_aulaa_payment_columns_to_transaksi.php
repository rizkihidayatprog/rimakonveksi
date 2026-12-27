<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::table('transaksi', function (Blueprint $table) {
            $table->string('aulaa_order_id', 100)->nullable()->unique()->after('catatan_pembayaran');
            $table->string('aulaa_payment_id', 100)->nullable()->after('aulaa_order_id');
            $table->string('aulaa_payment_url', 500)->nullable()->after('aulaa_payment_id');
        });
    }

    public function down(): void
    {
        Schema::table('transaksi', function (Blueprint $table) {
            $table->dropUnique(['aulaa_order_id']);
            $table->dropColumn(['aulaa_order_id', 'aulaa_payment_id', 'aulaa_payment_url']);
        });
    }
};
