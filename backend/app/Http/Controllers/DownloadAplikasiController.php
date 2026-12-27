<?php

namespace App\Http\Controllers;

use Illuminate\Support\Facades\Storage;

class DownloadAplikasiController extends Controller
{
    private const APK_RELATIVE_PATH = 'apk/rima-konveksi.apk';
    private const META_RELATIVE_PATH = 'apk/version.json';

    public function index()
    {
        $disk = Storage::disk('public');
        $available = $disk->exists(self::APK_RELATIVE_PATH);
        $meta = [];

        if ($disk->exists(self::META_RELATIVE_PATH)) {
            $decoded = json_decode($disk->get(self::META_RELATIVE_PATH), true);
            if (is_array($decoded)) {
                $meta = $decoded;
            }
        }

        $sizeBytes = $available ? $disk->size(self::APK_RELATIVE_PATH) : 0;
        $updatedAt = $meta['built_at'] ?? ($available ? date('Y-m-d H:i:s', $disk->lastModified(self::APK_RELATIVE_PATH)) : null);

        return view('download-aplikasi', [
            'available' => $available,
            'version'   => $meta['version'] ?? '1.0.0',
            'commit'    => $meta['commit'] ?? null,
            'sha256'    => $meta['sha256'] ?? null,
            'updatedAt' => $updatedAt,
            'sizeMb'    => $sizeBytes > 0 ? number_format($sizeBytes / 1048576, 2) : null,
        ]);
    }

    public function download()
    {
        $disk = Storage::disk('public');
        if (! $disk->exists(self::APK_RELATIVE_PATH)) {
            return redirect()->route('download-aplikasi.index')
                ->with('error', 'File APK belum tersedia. Silakan jalankan build APK terlebih dahulu.');
        }

        $version = 'latest';
        if ($disk->exists(self::META_RELATIVE_PATH)) {
            $meta = json_decode($disk->get(self::META_RELATIVE_PATH), true);
            if (! empty($meta['version'])) {
                $version = preg_replace('/[^0-9A-Za-z._-]/', '', (string) $meta['version']);
            }
        }

        return response()->download(
            $disk->path(self::APK_RELATIVE_PATH),
            "RimaKonveksi-v{$version}.apk",
            [
                'Content-Type'  => 'application/vnd.android.package-archive',
                'Cache-Control' => 'no-store, no-cache, must-revalidate, max-age=0',
            ]
        );
    }
}
