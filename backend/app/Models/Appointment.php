<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Appointment extends Model
{
    protected $fillable = [
        'user_id',
        'nama_klien',
        'no_hp',
        'jadwal',
        'keperluan',
        'status',
    ];

    protected $casts = [
        'jadwal' => 'datetime',
    ];

    public function user()
    {
        return $this->belongsTo(User::class);
    }
}
