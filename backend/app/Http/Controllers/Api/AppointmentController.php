<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Appointment;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class AppointmentController extends Controller
{
    public function index(Request $request)
    {
        $user = $request->user();
        if ($user->role === 'klien') {
            return response()->json(['message' => 'Akses ditolak.'], 403);
        }

        $query = Appointment::with('user')->orderBy('jadwal');
        if ($user->role !== 'admin') {
            $query->where('user_id', $user->id);
        }

        if ($request->filled('status')) {
            $query->where('status', $request->status);
        }

        if ($request->filled('search')) {
            $search = $request->search;
            $query->where(function ($q) use ($search) {
                $q->where('nama_klien', 'like', "%$search%")
                  ->orWhere('no_hp', 'like', "%$search%")
                  ->orWhere('keperluan', 'like', "%$search%");
            });
        }

        return response()->json($query->paginate(15));
    }

    public function store(Request $request)
    {
        $user = $request->user();
        if ($user->role === 'klien') {
            return response()->json(['message' => 'Akses ditolak.'], 403);
        }

        $data = $request->validate([
            'nama_klien' => 'required|string|max:255',
            'no_hp'      => 'nullable|string|max:30',
            'jadwal'     => 'required|date',
            'keperluan'  => 'nullable|string',
        ]);

        $appointment = Appointment::create($data + ['user_id' => $user->id]);
        $appointment->load('user');

        return response()->json(['message' => 'Appointment berhasil dibuat', 'data' => $appointment], 201);
    }

    public function update(Request $request, $id)
    {
        $appointment = Appointment::findOrFail($id);
        $user = $request->user();
        if ($user->role === 'klien' || ($user->role !== 'admin' && $appointment->user_id !== $user->id)) {
            return response()->json(['message' => 'Akses ditolak.'], 403);
        }

        $data = $request->validate([
            'nama_klien' => 'sometimes|required|string|max:255',
            'no_hp'      => 'nullable|string|max:30',
            'status'     => ['sometimes', Rule::in(['Dijadwalkan', 'Selesai', 'Dibatalkan'])],
            'jadwal'     => 'sometimes|date',
            'keperluan'  => 'nullable|string',
        ]);

        $appointment->update($data);
        $appointment->load('user');

        return response()->json(['message' => 'Appointment diperbarui', 'data' => $appointment]);
    }

    public function destroy(Request $request, $id)
    {
        $appointment = Appointment::findOrFail($id);
        $user = $request->user();
        if ($user->role === 'klien' || ($user->role !== 'admin' && $appointment->user_id !== $user->id)) {
            return response()->json(['message' => 'Akses ditolak.'], 403);
        }

        $appointment->delete();

        return response()->json(['message' => 'Appointment berhasil dihapus']);
    }
}
