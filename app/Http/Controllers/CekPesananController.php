<?php

namespace App\Http\Controllers;

use App\Http\Controllers\Api\AulaaWebhookController;
use App\Models\Katalog;
use App\Models\Pelanggan;
use App\Models\Transaksi;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;

class CekPesananController extends Controller
{
    public function index(Request $request)
    {
        $search = $request->query('search');
        $pelanggan = null;

        if ($search) {
            $pelanggan = Pelanggan::where('nama', 'like', "%$search%")
                ->orWhere('no_hp', 'like', "%$search%")
                ->latest()
                ->get();
        }

        $katalog = Katalog::latest()->take(6)->get();

        return view('cek-pesanan', compact('pelanggan', 'search', 'katalog'));
    }

    public function verify(Request $request)
    {
        $p = Pelanggan::findOrFail($request->id);

        if ($request->no_hp != $p->no_hp) {
            return response()->json(['success' => false, 'message' => 'Nomor WhatsApp tidak cocok!']);
        }

        // Simpan tanda verifikasi di session
        session(["verified_customer_{$p->id}" => true]);

        return response()->json([
            'success' => true,
            'redirect' => route('cek-pesanan.hasil', $p->id)
        ]);
    }

    public function showHasil($id)
    {
        // Pastikan sudah verifikasi via session
        if (!session("verified_customer_{$id}")) {
            return redirect()->route('cek-pesanan')->with('error', 'Silakan verifikasi nomor HP Anda terlebih dahulu.');
        }

        if (request()->filled('cek_aulaa')) {
            $trxCek = Transaksi::where('id', (int) request()->query('cek_aulaa'))
                ->where('pelanggan_id', $id)
                ->first();
            if ($trxCek && $trxCek->aulaa_payment_id && $trxCek->status_pembayaran !== 'Lunas') {
                try {
                    AulaaWebhookController::syncAulaaStatus($trxCek);
                } catch (\Throwable $e) {
                    // Abaikan error jaringan sementara agar halaman lacak tetap tampil
                }
            }
        }

        $p = Pelanggan::with(['transaksi.produk'])->findOrFail($id);

        // Format history
        $history = $p->transaksi->map(function($t) {
            $progress = 0;
            $step = 0;
            $msg = "";
            if ($t->status == 'Pesanan Dibuat') { 
                $progress = 30; $step = 1; 
                $msg = "Pesanan sedang dalam antrean potong kain.";
            } elseif ($t->status == 'Diproses' || $t->status == 'Sedang Dalam Pengerjaan') { 
                $progress = 70; $step = 2; 
                $msg = "Tim penjahit sedang mengerjakan pesanan Anda.";
            } elseif (in_array($t->status, ['Pesanan Selesai', 'Selesai'])) { 
                $progress = 100; $step = 3; 
                $msg = "Pesanan siap dijemput di outlet Rima Konveksi.";
            }

            $hasPrice = $t->total_harga && $t->total_harga > 0;

            return (object) [
                'id' => $t->id,
                'produk' => $t->produk->nama_produk ?? '-',
                'jumlah' => $t->jumlah,
                'status' => $t->status,
                'progress' => $progress,
                'step' => $step,
                'msg' => $msg,
                'tanggal' => $t->created_at->format('d M Y'),
                'total_harga_raw' => (float) ($t->total_harga ?? 0),
                'total_harga' => $hasPrice
                    ? 'Rp ' . number_format($t->total_harga, 0, ',', '.')
                    : 'Menunggu Konfirmasi Admin',
                'metode_pembayaran' => $t->metode_pembayaran,
                'status_pembayaran' => $t->status_pembayaran ?? 'Belum Bayar',
                'bukti_pembayaran' => $t->bukti_pembayaran,
                'catatan_pembayaran' => $t->catatan_pembayaran,
            ];
        });

        $qrisPath = Transaksi::qrisPath();
        $qrisUrl = $qrisPath ? asset('storage/' . $qrisPath) : asset('images/qris-default.svg');
        $aulaaEnabled = filled(config('services.aulaa.api_key'));

        // Ukuran
        $ukuran = [];
        $fields = [
            'Baju' => [
                'baju_pu' => 'Pundak',
                'baju_pi' => 'Pinggang',
                'baju_pa' => 'Panggul',
                'baju_lt' => 'Lengan',
                'baju_gn' => 'Geni/Sikut',
                'baju_le' => 'Leher',
                'baju_da' => 'Dada'
            ],
            'Celana' => [
                'celana_pi' => 'Pinggang',
                'celana_pa' => 'Panggul',
                'celana_ph' => 'Paha',
                'celana_lt' => 'Lutut'
            ]
        ];
        
        foreach($fields as $cat => $map) {
            foreach($map as $key => $label) {
                if($p->$key) $ukuran[$cat][$label] = $p->$key;
            }
        }

        return view('detail-pesanan', compact('p', 'history', 'ukuran', 'qrisUrl', 'aulaaEnabled'));
    }

    public function bayarAulaa(Request $request, $pelangganId, $transaksiId)
    {
        if (! session("verified_customer_{$pelangganId}")) {
            return redirect()->route('cek-pesanan')->with('error', 'Silakan verifikasi nomor HP Anda terlebih dahulu.');
        }

        $transaksi = Transaksi::where('id', $transaksiId)
            ->where('pelanggan_id', $pelangganId)
            ->firstOrFail();

        try {
            $result = AulaaWebhookController::createAulaaInvoice($transaksi, route('cek-pesanan.hasil', ['id' => $pelangganId, 'cek_aulaa' => $transaksi->id]));
            return redirect()->away($result['payment_link']);
        } catch (\RuntimeException $e) {
            return back()->withErrors(['qris' => $e->getMessage()]);
        }
    }

    public function bayarQris(Request $request, $pelangganId, $transaksiId)
    {
        if (! session("verified_customer_{$pelangganId}")) {
            return redirect()->route('cek-pesanan')->with('error', 'Silakan verifikasi nomor HP Anda terlebih dahulu.');
        }

        $transaksi = Transaksi::where('id', $transaksiId)
            ->where('pelanggan_id', $pelangganId)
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

        return redirect()->route('cek-pesanan.hasil', $pelangganId)
            ->with('success', "Bukti pembayaran QRIS untuk transaksi #{$transaksi->id} berhasil dikirim. Menunggu verifikasi Admin.");
    }
}
