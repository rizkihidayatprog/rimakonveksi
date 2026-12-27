<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Penugasan extends Model
{
    protected $table = 'penugasan';

    protected $fillable = [
        'transaksi_id',
        'karyawan_id',
        'assigned_by',
        'jenis_tugas',
        'catatan',
        'status',
        'deadline',
        'mulai_at',
        'selesai_at',
    ];

    public function transaksi()
    {
        return $this->belongsTo(Transaksi::class, 'transaksi_id');
    }

    public function karyawan()
    {
        return $this->belongsTo(User::class, 'karyawan_id');
    }

    public function pemberiTugas()
    {
        return $this->belongsTo(User::class, 'assigned_by');
    }
}
