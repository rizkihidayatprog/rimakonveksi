<?php

namespace App\Http\Controllers;

use App\Http\Controllers\Api\AulaaWebhookController;
use App\Models\Produk;
use App\Models\Transaksi;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;

class PemesananWebController extends Controller
{
    public function index(Request $request)
    {
        $user = $request->user();
        if (! $user || $user->role !== 'klien') {
            return redirect()->route('login')
                ->withErrors(['email' => 'Silakan masuk dengan akun Pelanggan untuk mengakses halaman pemesanan.']);
        }

        $statusFilter = $request->query('status');

        if ($request->filled('cek_aulaa')) {
            $trxCek = Transaksi::where('id', (int) $request->query('cek_aulaa'))
                ->where('user_id', $user->id)
                ->first();
            if ($trxCek && $trxCek->aulaa_payment_id && $trxCek->status_pembayaran !== 'Lunas') {
                try {
                    AulaaWebhookController::syncAulaaStatus($trxCek);
                } catch (\Throwable $e) {
                    // Biarkan halaman tetap tampil normal bila cek status sementara gagal
                }
            }
        }

        $produkList = Produk::orderBy('nama_produk')->get();
        $qrisPath = Transaksi::qrisPath();
        $qrisUrl = $qrisPath ? asset('storage/' . $qrisPath) : asset('images/qris-default.svg');
        $aulaaEnabled = filled(config('services.aulaa.api_key'));

        $allOrders = Transaksi::with('produk')
            ->where('user_id', $user->id)
            ->latest()
            ->get();

        $totalPesanan = $allOrders->count();
        $pesananAktif = $allOrders->filter(fn ($t) => ! str_contains($t->status, 'Selesai'))->count();
        $pesananSelesai = $allOrders->filter(fn ($t) => str_contains($t->status, 'Selesai'))->count();

        $pesanan = $allOrders;
        if ($statusFilter === 'Selesai') {
            $pesanan = $allOrders->filter(fn ($t) => str_contains($t->status, 'Selesai'));
        } elseif ($statusFilter === 'Diproses') {
            $pesanan = $allOrders->filter(fn ($t) => $t->status === 'Diproses' || str_contains($t->status, 'Pengerjaan'));
        } elseif ($statusFilter === 'Pesanan Dibuat') {
            $pesanan = $allOrders->filter(fn ($t) => $t->status === 'Pesanan Dibuat');
        }

        return view('pemesanan.index', compact(
            'user',
            'produkList',
            'pesanan',
            'statusFilter',
            'totalPesanan',
            'pesananAktif',
            'pesananSelesai',
            'qrisUrl',
            'aulaaEnabled'
        ));
    }

    public function store(Request $request)
    {
        $user = $request->user();
        if (! $user || $user->role !== 'klien') {
            return redirect()->route('login');
        }

        $data = $request->validate([
            'produk_id' => 'required|exists:produk,id',
            'jumlah'    => 'required|integer|min:1|max:10000',
        ], [
            'produk_id.required' => 'Silakan pilih model / produk terlebih dahulu.',
            'produk_id.exists'   => 'Produk yang dipilih tidak ditemukan.',
            'jumlah.required'    => 'Jumlah pesanan wajib diisi.',
            'jumlah.integer'     => 'Jumlah harus berupa angka.',
            'jumlah.min'         => 'Minimal pemesanan adalah 1 pcs.',
        ]);

        Transaksi::create([
            'user_id'           => $user->id,
            'pelanggan_id'      => null,
            'produk_id'         => $data['produk_id'],
            'jumlah'            => $data['jumlah'],
            'status_pembayaran' => 'Belum Bayar',
            'status'            => 'Pesanan Dibuat',
            'tanggal'           => now()->toDateTimeString(),
        ]);

        return redirect()->route('pemesanan.index')
            ->with('success', 'Pesanan berhasil dikirim! Tim Rima Konveksi akan segera memprosesnya.');
    }

    public function bayarQris(Request $request, $id)
    {
        $user = $request->user();
        if (! $user || $user->role !== 'klien') {
            return redirect()->route('login');
        }

        $transaksi = Transaksi::where('id', $id)
            ->where('user_id', $user->id)
            ->firstOrFail();

        if (! $transaksi->total_harga || $transaksi->total_harga <= 0) {
            return back()->withErrors(['qris' => 'Total harga belum ditetapkan oleh Admin.']);
        }

        if ($transaksi->status_pembayaran === 'Lunas') {
            return back()->withErrors(['qris' => 'Pesanan ini sudah lunas.']);
        }

        $request->validate([
            'bukti_pembayaran'   => 'required|image|mimes:jpg,jpeg,png,webp|max:5120',
            'catatan_pembayaran' => 'nullable|string|max:255',
        ], [
            'bukti_pembayaran.required' => 'Silakan unggah bukti transfer QRIS.',
            'bukti_pembayaran.image'    => 'File bukti pembayaran harus berupa gambar.',
            'bukti_pembayaran.max'      => 'Ukuran gambar maksimal 5 MB.',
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

        return redirect()->route('pemesanan.index')
            ->with('success', "Bukti pembayaran QRIS untuk pesanan #{$transaksi->id} berhasil dikirim. Menunggu verifikasi Admin.");
    }

    public function bayarAulaa(Request $request, $id)
    {
        $user = $request->user();
        if (! $user || $user->role !== 'klien') {
            return redirect()->route('login');
        }

        $transaksi = Transaksi::where('id', $id)
            ->where('user_id', $user->id)
            ->firstOrFail();

        try {
            $result = AulaaWebhookController::createAulaaInvoice($transaksi, route('pemesanan.index', ['cek_aulaa' => $transaksi->id]));
            return redirect()->away($result['payment_link']);
        } catch (\RuntimeException $e) {
            return back()->withErrors(['qris' => $e->getMessage()]);
        }
    }
}
