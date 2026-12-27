<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Penugasan;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class PenugasanController extends Controller
{
    private const RELATIONS = [
        'transaksi.pelanggan',
        'transaksi.produk',
        'transaksi.user',
        'karyawan:id,nama,email',
        'pemberiTugas:id,nama',
    ];

    public function karyawanList()
    {
        $karyawan = User::where('role', 'karyawan')
            ->select('id', 'nama', 'email')
            ->orderBy('nama')
            ->get()
            ->map(function ($u) {
                $u->tugas_aktif_count = Penugasan::where('karyawan_id', $u->id)
                    ->whereIn('status', ['Ditugaskan', 'Dikerjakan'])
                    ->count();
                return $u;
            });

        return response()->json(['data' => $karyawan]);
    }

    public function index(Request $request)
    {
        $user = $request->user();
        if (! in_array($user->role, ['admin', 'karyawan'], true)) {
            return response()->json(['message' => 'Hanya admin dan karyawan yang dapat mengakses penugasan.'], 403);
        }

        $query = Penugasan::with(self::RELATIONS);

        if ($user->role === 'karyawan') {
            $query->where('karyawan_id', $user->id);
        } elseif ($request->filled('karyawan_id')) {
            $query->where('karyawan_id', $request->karyawan_id);
        }

        if ($request->filled('transaksi_id')) {
            $query->where('transaksi_id', $request->transaksi_id);
        }

        if ($request->filled('status')) {
            $status = $request->status;
            if (is_array($status)) {
                $query->whereIn('status', $status);
            } else {
                $query->where('status', $status);
            }
        }

        if ($request->filled('search')) {
            $search = $request->search;
            $query->where(function ($q) use ($search) {
                $q->where('jenis_tugas', 'like', "%$search%")
                    ->orWhere('catatan', 'like', "%$search%")
                    ->orWhereHas('karyawan', fn ($kq) => $kq->where('nama', 'like', "%$search%"))
                    ->orWhereHas('transaksi.produk', fn ($pq) => $pq->where('nama_produk', 'like', "%$search%"))
                    ->orWhereHas('transaksi.pelanggan', fn ($plq) => $plq->where('nama', 'like', "%$search%"))
                    ->orWhereHas('transaksi.user', fn ($uq) => $uq->where('nama', 'like', "%$search%"));
            });
        }

        $penugasan = $query
            ->orderByRaw("FIELD(status, 'Dikerjakan', 'Ditugaskan', 'Selesai')")
            ->latest()
            ->paginate(15);

        return response()->json($penugasan);
    }

    public function store(Request $request)
    {
        $validated = $request->validate([
            'transaksi_id' => 'required|exists:transaksi,id',
            'karyawan_id'  => ['required', Rule::exists('users', 'id')->where('role', 'karyawan')],
            'jenis_tugas'  => 'required|string|max:100',
            'catatan'      => 'nullable|string|max:1000',
            'deadline'     => 'nullable|date',
        ], [
            'karyawan_id.exists' => 'Karyawan yang dipilih tidak valid.',
        ]);

        $penugasan = Penugasan::create([
            ...$validated,
            'assigned_by' => $request->user()->id,
            'status'      => 'Ditugaskan',
        ]);

        return response()->json([
            'message' => 'Pekerjaan berhasil ditetapkan ke karyawan.',
            'data'    => $penugasan->load(self::RELATIONS),
        ], 201);
    }

    public function update(Request $request, $id)
    {
        $user = $request->user();
        if (! in_array($user->role, ['admin', 'karyawan'], true)) {
            return response()->json(['message' => 'Akses ditolak.'], 403);
        }

        $penugasan = Penugasan::with('transaksi')->findOrFail($id);

        if ($user->role === 'karyawan') {
            if ($penugasan->karyawan_id !== $user->id) {
                return response()->json(['message' => 'Anda hanya dapat memperbarui tugas milik Anda sendiri.'], 403);
            }
            $data = $request->validate([
                'status' => 'required|in:Ditugaskan,Dikerjakan,Selesai',
            ]);
        } else {
            $data = $request->validate([
                'karyawan_id' => ['sometimes', 'required', Rule::exists('users', 'id')->where('role', 'karyawan')],
                'jenis_tugas' => 'sometimes|required|string|max:100',
                'catatan'     => 'nullable|string|max:1000',
                'deadline'    => 'nullable|date',
                'status'      => 'sometimes|required|in:Ditugaskan,Dikerjakan,Selesai',
            ]);
        }

        if (isset($data['status'])) {
            if ($data['status'] === 'Dikerjakan') {
                if (! $penugasan->mulai_at) {
                    $data['mulai_at'] = now();
                }
                $data['selesai_at'] = null;
            } elseif ($data['status'] === 'Selesai') {
                if (! $penugasan->mulai_at) {
                    $data['mulai_at'] = now();
                }
                $data['selesai_at'] = now();
            } elseif ($data['status'] === 'Ditugaskan') {
                $data['selesai_at'] = null;
            }
        }

        $penugasan->update($data);

        // Otomatis majukan status transaksi ke Diproses saat karyawan mulai mengerjakan
        if (($data['status'] ?? null) === 'Dikerjakan' && $penugasan->transaksi && $penugasan->transaksi->status === 'Pesanan Dibuat') {
            $penugasan->transaksi->update(['status' => 'Diproses']);
        }

        return response()->json([
            'message' => 'Progres penugasan berhasil diperbarui.',
            'data'    => $penugasan->fresh(self::RELATIONS),
        ]);
    }

    public function destroy($id)
    {
        Penugasan::findOrFail($id)->delete();

        return response()->json(['message' => 'Penugasan berhasil dihapus.']);
    }
}
