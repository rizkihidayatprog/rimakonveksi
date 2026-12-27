<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Transaksi;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

class AulaaWebhookController extends Controller
{
    public function handle(Request $request)
    {
        $secret = (string) config('services.aulaa.webhook_secret');
        if ($secret === '') {
            Log::error('Aulaa webhook dipanggil tetapi AULAA_WEBHOOK_SECRET belum dikonfigurasi.');
            return response()->json(['message' => 'Webhook secret belum dikonfigurasi.'], 503);
        }

        $rawBody = $request->getContent();
        $signature = (string) $request->header('X-Webhook-Signature', '');
        $expected = hash_hmac('sha256', $rawBody, $secret);

        if ($signature === '' || ! hash_equals($expected, strtolower($signature))) {
            Log::warning('Aulaa webhook signature tidak valid.', [
                'ip' => $request->ip(),
                'has_signature' => $signature !== '',
            ]);
            return response()->json(['message' => 'Invalid webhook signature.'], 401);
        }

        $payload = json_decode($rawBody, true);
        if (! is_array($payload)) {
            return response()->json(['message' => 'Payload JSON tidak valid.'], 400);
        }

        $data = is_array($payload['data'] ?? null) ? $payload['data'] : $payload;
        $orderId = (string) ($data['order_id'] ?? $payload['order_id'] ?? '');
        $paymentId = (string) ($data['id'] ?? $data['payment_id'] ?? $payload['id'] ?? '');
        $status = strtolower((string) ($data['status'] ?? $payload['status'] ?? ''));
        $event = strtolower((string) ($payload['event'] ?? ''));
        $method = strtoupper((string) ($data['payment_method'] ?? $payload['payment_method'] ?? 'QRIS'));
        $amount = isset($data['amount']) ? (float) $data['amount'] : (isset($payload['amount']) ? (float) $payload['amount'] : null);
        $isTest = (bool) ($data['is_test'] ?? $payload['is_test'] ?? false);

        if ($orderId === '') {
            return response()->json(['message' => 'Field order_id tidak ditemukan.'], 422);
        }

        $transaksi = $this->findTransaksi($orderId, $paymentId);
        if (! $transaksi) {
            Log::warning('Aulaa webhook: transaksi tidak ditemukan.', ['order_id' => $orderId, 'payment_id' => $paymentId]);
            return response()->json(['message' => 'Transaksi tidak ditemukan.'], 404);
        }

        $isPaid = in_array($status, ['paid', 'settled', 'completed'], true) || $event === 'payment.paid';
        $isFailed = in_array($status, ['expired', 'cancelled', 'canceled', 'failed', 'refunded'], true)
            || in_array($event, ['payment.expired', 'payment.failed', 'payment.cancelled', 'payment.refunded'], true);

        if ($isPaid) {
            if ($amount !== null && $transaksi->total_harga > 0 && $amount < floor((float) $transaksi->total_harga)) {
                Log::warning('Aulaa webhook: nominal kurang dari tagihan.', [
                    'transaksi_id' => $transaksi->id,
                    'expected' => $transaksi->total_harga,
                    'received' => $amount,
                ]);
                return response()->json(['message' => 'Nominal pembayaran tidak sesuai tagihan.'], 422);
            }

            // Idempoten: jangan timpa transaksi yang sudah lunas saat webhook di-retry
            if ($transaksi->status_pembayaran === 'Lunas') {
                return response()->json([
                    'received' => true,
                    'already_paid' => true,
                    'transaksi_id' => $transaksi->id,
                ]);
            }

            $tagMode = $isTest ? ' [Sandbox]' : '';
            $transaksi->update([
                'metode_pembayaran'  => $method ?: 'QRIS',
                'status_pembayaran'  => 'Lunas',
                'waktu_bayar'        => now(),
                'aulaa_order_id'     => $transaksi->aulaa_order_id ?: $orderId,
                'aulaa_payment_id'   => $paymentId ?: $transaksi->aulaa_payment_id,
                'catatan_pembayaran' => "Terverifikasi otomatis via Aulaa{$tagMode}" . ($paymentId ? " ({$paymentId})" : ''),
            ]);
        } elseif ($isFailed && $transaksi->status_pembayaran !== 'Lunas') {
            $transaksi->update([
                'status_pembayaran'  => $status === 'failed' ? 'Ditolak' : 'Belum Bayar',
                'aulaa_payment_id'   => $paymentId ?: $transaksi->aulaa_payment_id,
                'catatan_pembayaran' => 'Pembayaran Aulaa: ' . ($status ?: $event),
            ]);
        }

        return response()->json([
            'received'          => true,
            'transaksi_id'      => $transaksi->id,
            'status_pembayaran' => $transaksi->status_pembayaran,
        ]);
    }

    public function createPayment(Request $request, $id)
    {
        $transaksi = Transaksi::findOrFail($id);
        $user = $request->user();

        if ($user->role === 'klien' && $transaksi->user_id !== $user->id) {
            return response()->json(['message' => 'Anda tidak berhak membayar pesanan ini.'], 403);
        }

        try {
            $result = self::createAulaaInvoice($transaksi, $request->input('redirect_url', url('/pemesanan')));
        } catch (\RuntimeException $e) {
            return response()->json(['message' => $e->getMessage()], 422);
        }

        return response()->json([
            'message'      => 'Link pembayaran QRIS Aulaa berhasil dibuat.',
            'payment_link' => $result['payment_link'],
            'order_id'     => $result['order_id'],
            'data'         => $transaksi->fresh(['pelanggan', 'produk', 'user', 'penugasan.karyawan']),
        ]);
    }

    public function checkStatus(Request $request, $id)
    {
        $transaksi = Transaksi::findOrFail($id);
        $user = $request->user();

        if ($user->role === 'klien' && $transaksi->user_id !== $user->id) {
            return response()->json(['message' => 'Akses ditolak.'], 403);
        }

        try {
            $status = self::syncAulaaStatus($transaksi);
        } catch (\RuntimeException $e) {
            return response()->json(['message' => $e->getMessage()], 422);
        }

        return response()->json([
            'aulaa_status'      => $status,
            'status_pembayaran' => $transaksi->fresh()->status_pembayaran,
            'data'              => $transaksi->fresh(['pelanggan', 'produk', 'user', 'penugasan.karyawan']),
        ]);
    }

    public static function syncAulaaStatus(Transaksi $transaksi): ?string
    {
        $apiKey = (string) config('services.aulaa.api_key');
        if ($apiKey === '' || ! $transaksi->aulaa_payment_id) {
            return null;
        }

        $apiUrl = rtrim((string) config('services.aulaa.api_url', 'https://api.aulaa.co/v1'), '/');
        $response = Http::withToken($apiKey)
            ->acceptJson()
            ->timeout(10)
            ->get("{$apiUrl}/payments/{$transaksi->aulaa_payment_id}");

        if (! $response->successful()) {
            throw new \RuntimeException('Gagal memeriksa status pembayaran Aulaa (HTTP ' . $response->status() . ').');
        }

        $body = $response->json();
        $data = is_array($body['data'] ?? null) ? $body['data'] : $body;
        $status = strtolower((string) ($data['status'] ?? ''));
        $method = strtoupper((string) ($data['payment_method'] ?? 'QRIS'));
        $isTest = (bool) ($data['is_test'] ?? false);

        if (in_array($status, ['paid', 'settled', 'completed'], true) && $transaksi->status_pembayaran !== 'Lunas') {
            $tagMode = $isTest ? ' [Sandbox]' : '';
            $transaksi->update([
                'metode_pembayaran'  => $method ?: 'QRIS',
                'status_pembayaran'  => 'Lunas',
                'waktu_bayar'        => now(),
                'catatan_pembayaran' => "Terverifikasi otomatis via Aulaa{$tagMode} ({$transaksi->aulaa_payment_id})",
            ]);
        } elseif (in_array($status, ['expired', 'cancelled', 'canceled', 'failed', 'refunded'], true) && $transaksi->status_pembayaran !== 'Lunas') {
            $transaksi->update([
                'status_pembayaran'  => $status === 'failed' ? 'Ditolak' : 'Belum Bayar',
                'aulaa_order_id'     => null,
                'aulaa_payment_id'   => null,
                'aulaa_payment_url'  => null,
                'catatan_pembayaran' => "Pembayaran Aulaa: {$status}",
            ]);
        }

        return $status;
    }

    public static function createAulaaInvoice(Transaksi $transaksi, string $redirectUrl): array
    {
        $apiKey = (string) config('services.aulaa.api_key');
        if ($apiKey === '') {
            throw new \RuntimeException('Pembayaran otomatis Aulaa belum dikonfigurasi (AULAA_API_KEY kosong).');
        }

        $amount = (int) round((float) ($transaksi->total_harga ?? 0));
        if ($amount < 1000) {
            throw new \RuntimeException('Total harga minimal Rp 1.000 untuk pembayaran QRIS Aulaa.');
        }

        if ($transaksi->status_pembayaran === 'Lunas') {
            throw new \RuntimeException('Pesanan ini sudah lunas.');
        }

        // Reuse order_id stabil saat retry jika tagihan pending sudah ada; buat baru jika belum ada
        $orderId = $transaksi->aulaa_order_id ?: ('RIMA-' . $transaksi->id . '-' . time());
        $apiUrl = rtrim((string) config('services.aulaa.api_url', 'https://api.aulaa.co/v1'), '/');

        $payload = [
            'order_id'     => $orderId,
            'amount'       => $amount,
            'redirect_url' => $redirectUrl,
        ];
        // Batas QRIS Aulaa: Rp1.000 - Rp10.000.000; di atas 10jt biarkan pelanggan pilih VA di halaman Aulaa
        if ($amount <= 10000000) {
            $payload['payment_method'] = 'qris';
        }

        $response = Http::withToken($apiKey)
            ->acceptJson()
            ->timeout(15)
            ->post("{$apiUrl}/payments", $payload);

        if (! $response->successful()) {
            Log::error('Gagal membuat pembayaran Aulaa.', [
                'transaksi_id' => $transaksi->id,
                'status' => $response->status(),
                'body' => $response->body(),
            ]);
            throw new \RuntimeException('Gagal menghubungi Aulaa: ' . ($response->json('message') ?? 'HTTP ' . $response->status()));
        }

        $body = $response->json();
        $data = is_array($body['data'] ?? null) ? $body['data'] : $body;
        $paymentLink = $data['payment_link'] ?? $data['checkout_url'] ?? $data['url'] ?? null;
        $paymentId = $data['id'] ?? $data['payment_id'] ?? null;

        if (! $paymentLink) {
            throw new \RuntimeException('Respon Aulaa tidak menyertakan payment_link.');
        }

        $transaksi->update([
            'metode_pembayaran' => $amount <= 10000000 ? 'QRIS' : 'Aulaa',
            'aulaa_order_id'    => $orderId,
            'aulaa_payment_id'  => $paymentId,
            'aulaa_payment_url' => $paymentLink,
        ]);

        return [
            'order_id'     => $orderId,
            'payment_id'   => $paymentId,
            'payment_link' => $paymentLink,
        ];
    }

    private function findTransaksi(string $orderId, string $paymentId): ?Transaksi
    {
        $byOrder = Transaksi::where('aulaa_order_id', $orderId)->first();
        if ($byOrder) {
            return $byOrder;
        }

        if ($paymentId !== '') {
            $byPayment = Transaksi::where('aulaa_payment_id', $paymentId)->first();
            if ($byPayment) {
                return $byPayment;
            }
        }

        if (preg_match('/^RIMA-(\d+)(?:-|$)/i', $orderId, $m) || preg_match('/^(\d+)$/', $orderId, $m)) {
            return Transaksi::find((int) $m[1]);
        }

        return null;
    }
}
