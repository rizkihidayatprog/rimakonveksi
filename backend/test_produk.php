<?php
require 'vendor/autoload.php';
$app = require_once 'bootstrap/app.php';
$app->make('Illuminate\Contracts\Console\Kernel')->bootstrap();

$products = \App\Models\Produk::all();
echo "Total Products: " . $products->count() . "\n";
foreach ($products as $p) {
    echo "ID: {$p->id}, Nama: {$p->nama_produk}, Jenis: {$p->jenis_produk}, Stok: {$p->stok}, Gambar: {$p->gambar}\n";
}
