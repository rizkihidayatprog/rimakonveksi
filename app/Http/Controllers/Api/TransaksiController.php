<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Katalog;
use App\Models\Pelanggan;
use App\Models\Penugasan;
use App\Models\Produk;
use App\Models\Transaksi;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\Rule;

class TransaksiController extends Controller
{
    public function index(Request $request)
    {
        $query = Transaksi::with(['pelanggan', 'produk', 'user', 'penugasan.karyawan']);

        if ($request->user()->role === 'klien') {
            $query->where('user_id', $request->user()->id);
        }

        if ($request->filled('status')) {
            $status = $request->status;
            if (is_array($status)) {
                $query->whereIn('status', $status);
            } else {
                $query->where('status', $status);
            }
        }

        if ($request->filled('status_pembayaran')) {
            $query->where('status_pembayaran', $request->status_pembayaran);
        }

        if ($request->filled('search')) {
            $search = $request->search;
            $query->where(function ($q) use ($search) {
                $q->whereHas('pelanggan', function ($pq) use ($search) {
                    $pq->where('nama', 'like', "%$search%");
                })->orWhereHas('user', function ($uq) use ($search) {
                    $uq->where('nama', 'like', "%$search%");
                })->orWhereHas('produk', function ($prq) use ($search) {
                    $prq->where('nama_produk', 'like', "%$search%");
                });
            });
        }

        $transaksi = $query->latest()->paginate(15);
        return response()->json($transaksi);
    }

    public function store(Request $request)
    {
        $isKlien = $request->user()->role === 'klien';
        $request->validate([
            'pelanggan_id' => [Rule::requiredIf(! $isKlien), 'nullable', 'exists:pelanggan,id'],
            'produk_id'    => 'required|exists:produk,id',
            'jumlah'       => 'required|integer|min:1',
            'total_harga'  => 'nullable|numeric|min:0',
        ]);

        $transaksi = Transaksi::create([
            'user_id'           => $isKlien ? $request->user()->id : null,
            'pelanggan_id'      => $request->pelanggan_id,
            'produk_id'         => $request->produk_id,
            'jumlah'            => $request->jumlah,
            'total_harga'       => $isKlien ? null : $request->total_harga,
            'status_pembayaran' => 'Belum Bayar',
            'status'            => 'Pesanan Dibuat',
            'tanggal'           => $request->tanggal ?? now()->toDateTimeString(),
        ]);

        $transaksi->load(['pelanggan', 'produk', 'user', 'penugasan.karyawan']);

        return response()->json(['message' => 'Pesanan Berhasil Dibuat', 'data' => $transaksi], 201);
    }

    public function update(Request $request, $id)
    {
        $transaksi = Transaksi::findOrFail($id);

        $request->validate([
            'status'             => 'sometimes|required|string',
            'total_harga'        => 'nullable|numeric|min:0',
            'metode_pembayaran'  => 'nullable|in:QRIS,Tunai',
            'status_pembayaran'  => 'sometimes|in:Belum Bayar,Menunggu Verifikasi,Lunas,Ditolak',
            'catatan_pembayaran' => 'nullable|string|max:255',
        ]);

        $oldStatus = $transaksi->status;
        $data = $request->only(['status', 'total_harga', 'metode_pembayaran', 'status_pembayaran', 'catatan_pembayaran']);
        if (($data['status_pembayaran'] ?? null) === 'Lunas' && ! $transaksi->waktu_bayar) {
            $data['waktu_bayar'] = now();
        }

        $transaksi->update($data);

        $message = 'Transaksi diperbarui';
        if ($oldStatus != $transaksi->status) {
            $message = 'Status Berubah: ' . $transaksi->status;
        }

        return response()->json([
            'message' => $message,
            'data'    => $transaksi->load(['pelanggan', 'produk', 'user', 'penugasan.karyawan']),
        ]);
    }

    // shortcut: QRIS statis dengan verifikasi bukti manual, upgrade ke webhook payment gateway (Midtrans/Xendit) jika perlu rekonsiliasi otomatis
    public function bayarQris(Request $request, $id)
    {
        $transaksi = Transaksi::findOrFail($id);
        $user = $request->user();

        if ($user->role === 'klien' && $transaksi->user_id !== $user->id) {
            return response()->json(['message' => 'Anda tidak berhak membayar pesanan ini.'], 403);
        }

        if (! $transaksi->total_harga || $transaksi->total_harga <= 0) {
            return response()->json(['message' => 'Total harga belum ditetapkan Admin.'], 422);
        }

        if ($transaksi->status_pembayaran === 'Lunas') {
            return response()->json(['message' => 'Pesanan ini sudah lunas.'], 422);
        }

        $request->validate([
            'bukti_pembayaran'   => 'required|image|mimes:jpg,jpeg,png,webp|max:5120',
            'catatan_pembayaran' => 'nullable|string|max:255',
        ]);

        if ($transaksi->bukti_pembayaran) {
            Storage::disk('public')->delete($transaksi->bukti_pembayaran);
        }

        $path = $request->file('bukti_pembayaran')->store('pembayaran', 'public');

        $transaksi->update([
            'metode_pembayaran'  => 'QRIS',
            'status_pembayaran'  => 'Menunggu Verifikasi',
            'bukti_pembayaran'   => $path,
            'waktu_bayar'        => now(),
            'catatan_pembayaran' => $request->catatan_pembayaran,
        ]);

        return response()->json([
            'message' => 'Bukti pembayaran QRIS berhasil dikirim dan menunggu verifikasi Admin.',
            'data'    => $transaksi->load(['pelanggan', 'produk', 'user', 'penugasan.karyawan']),
        ]);
    }

    public function verifikasiPembayaran(Request $request, $id)
    {
        $transaksi = Transaksi::findOrFail($id);

        $request->validate([
            'status_pembayaran'  => 'required|in:Lunas,Ditolak,Belum Bayar',
            'metode_pembayaran'  => 'nullable|in:QRIS,Tunai',
            'catatan_pembayaran' => 'nullable|string|max:255',
        ]);

        $data = [
            'status_pembayaran'  => $request->status_pembayaran,
            'catatan_pembayaran' => $request->catatan_pembayaran,
        ];

        if ($request->filled('metode_pembayaran')) {
            $data['metode_pembayaran'] = $request->metode_pembayaran;
        } elseif (! $transaksi->metode_pembayaran && $request->status_pembayaran === 'Lunas') {
            $data['metode_pembayaran'] = 'QRIS';
        }

        if ($request->status_pembayaran === 'Lunas' && ! $transaksi->waktu_bayar) {
            $data['waktu_bayar'] = now();
        }

        $transaksi->update($data);

        return response()->json([
            'message' => 'Status pembayaran diperbarui menjadi ' . $transaksi->status_pembayaran,
            'data'    => $transaksi->load(['pelanggan', 'produk', 'user', 'penugasan.karyawan']),
        ]);
    }

    public function getQris()
    {
        $path = Transaksi::qrisPath();

        return response()->json([
            'path'      => $path,
            'url'       => $path ? url('/api/storage/' . $path) : asset('images/qris-default.svg'),
            'is_custom' => (bool) $path,
        ]);
    }

    public function uploadQris(Request $request)
    {
        $request->validate([
            'qris' => 'required|image|mimes:jpg,jpeg,png,webp|max:5120',
        ]);

        foreach (Storage::disk('public')->files('qris') as $oldFile) {
            Storage::disk('public')->delete($oldFile);
        }

        $path = $request->file('qris')->store('qris', 'public');

        return response()->json([
            'message'   => 'Gambar QRIS berhasil diperbarui.',
            'path'      => $path,
            'url'       => url('/api/storage/' . $path),
            'is_custom' => true,
        ]);
    }

    public function destroy($id)
    {
        $transaksi = Transaksi::findOrFail($id);
        if ($transaksi->bukti_pembayaran) {
            Storage::disk('public')->delete($transaksi->bukti_pembayaran);
        }
        $transaksi->delete();
        return response()->json(['message' => 'Transaksi berhasil dihapus']);
    }

    public function dashboard()
    {
        // Hitung total pendapatan hanya dari pesanan yang sudah selesai
        $totalPendapatan = Transaksi::whereIn('status', ['Pesanan Selesai', 'Selesai'])->sum('total_harga');

        $totalTransaksi  = Transaksi::count();
        $totalPelanggan  = Pelanggan::count();
        $totalProduk     = Produk::count();

        // Hitung jumlah transaksi yang sudah selesai
        $transaksiSelesai = Transaksi::whereIn('status', ['Pesanan Selesai', 'Selesai'])->count();
        $menungguVerifikasiQris = Transaksi::where('status_pembayaran', 'Menunggu Verifikasi')->count();
        $tugasAktif = Penugasan::whereIn('status', ['Ditugaskan', 'Dikerjakan'])->count();

        $totalKatalog    = Katalog::count();
        $recentTransaksi = Transaksi::with(['pelanggan', 'produk', 'user', 'penugasan.karyawan'])->latest()->limit(5)->get();

        return response()->json([
            'total_pendapatan'         => $totalPendapatan,
            'total_transaksi'          => $totalTransaksi,
            'transaksi_selesai'        => $transaksiSelesai,
            'menunggu_verifikasi_qris' => $menungguVerifikasiQris,
            'tugas_aktif'              => $tugasAktif,
            'total_pelanggan'          => $totalPelanggan,
            'total_produk'             => $totalProduk,
            'total_katalog'            => $totalKatalog,
            'recent_transaksi'         => $recentTransaksi,
        ]);
    }

    public function exportPdf(Request $request)
    {
        $query = Transaksi::with(['pelanggan', 'produk', 'user']);

        $bulan = $request->input('bulan', date('m'));
        $tahun = $request->input('tahun', date('Y'));

        $query->whereMonth('created_at', $bulan)
              ->whereYear('created_at', $tahun);

        $transaksi = $query->orderBy('created_at', 'desc')->get();

        $pdf = \Barryvdh\DomPDF\Facade\Pdf::loadView('pdf.laporan_transaksi', [
            'transaksi' => $transaksi,
            'bulan'     => $bulan,
            'tahun'     => $tahun,
        ]);

        return $pdf->download("Laporan_Transaksi_{$bulan}_{$tahun}.pdf");
    }
}
