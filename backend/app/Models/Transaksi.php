<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Facades\Storage;

class Transaksi extends Model
{
    protected $table = 'transaksi';

    protected $fillable = [
        'user_id',
        'pelanggan_id',
        'produk_id',
        'jumlah',
        'total_harga',
        'metode_pembayaran',
        'status_pembayaran',
        'bukti_pembayaran',
        'waktu_bayar',
        'catatan_pembayaran',
        'aulaa_order_id',
        'aulaa_payment_id',
        'aulaa_payment_url',
        'status',
        'tanggal',
    ];

    public static function qrisPath(): ?string
    {
        $files = Storage::disk('public')->files('qris');
        return $files[0] ?? null;
    }

    public function user()
    {
        return $this->belongsTo(User::class, 'user_id');
    }

    public function pelanggan()
    {
        return $this->belongsTo(Pelanggan::class, 'pelanggan_id');
    }

    public function produk()
    {
        return $this->belongsTo(Produk::class, 'produk_id');
    }

    public function penugasan()
    {
        return $this->hasMany(Penugasan::class, 'transaksi_id');
    }
}
