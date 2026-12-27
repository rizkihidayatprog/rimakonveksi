<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Download Aplikasi Android - Rima Konveksi</title>
    <script src="https://cdn.tailwindcss.com"></script>
    <link href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@400;500;600;700;800&display=swap" rel="stylesheet">
    <style>
        body { font-family: 'Plus Jakarta Sans', sans-serif; background-color: #F8FAFC; }
        .orange-gradient { background: linear-gradient(135deg, #F97316 0%, #EA580C 100%); }
    </style>
</head>
<body class="text-slate-800 min-h-screen flex flex-col">
    <!-- Navbar -->
    <nav class="bg-white border-b border-slate-200 py-4 px-6 sticky top-0 z-50">
        <div class="max-w-7xl mx-auto flex flex-wrap justify-between items-center gap-4">
            <a href="{{ route('cek-pesanan') }}" class="text-xl md:text-2xl font-extrabold text-orange-600 tracking-tighter">
                RIMA KONVEKSI
            </a>
            <div class="flex flex-wrap items-center gap-4 md:gap-5 text-sm font-semibold">
                <a href="{{ route('cek-pesanan') }}" class="text-slate-600 hover:text-orange-600">Lacak Pesanan</a>
                <a href="{{ route('katalog.index') }}" class="text-slate-600 hover:text-orange-600">Katalog Model</a>
                <a href="{{ route('download-aplikasi.index') }}" class="text-orange-600 font-bold">Download Aplikasi</a>
                @if(auth()->check() && auth()->user()->role === 'klien')
                    <a href="{{ route('pemesanan.index') }}" class="bg-orange-500 hover:bg-orange-600 text-white px-4 py-2 rounded-xl text-xs font-bold transition">Pemesanan Saya</a>
                @else
                    <a href="{{ route('login') }}" class="bg-orange-500 hover:bg-orange-600 text-white px-4 py-2 rounded-xl text-xs font-bold transition">Masuk Pelanggan</a>
                @endif
            </div>
        </div>
    </nav>

    <!-- Header -->
    <header class="orange-gradient text-white py-14 px-6">
        <div class="max-w-4xl mx-auto text-center">
            <span class="inline-block bg-white/15 backdrop-blur px-3.5 py-1 rounded-full text-xs font-bold uppercase tracking-widest mb-4">
                Aplikasi Mobile Android (APK)
            </span>
            <h1 class="text-3xl md:text-5xl font-extrabold mb-3">Download Aplikasi Rima Konveksi</h1>
            <p class="text-orange-100 text-sm md:text-base max-w-2xl mx-auto">
                Aplikasi Android resmi untuk <strong>Admin & Karyawan</strong> Rima Konveksi — kelola pesanan, verifikasi QRIS, penugasan produksi, dan jadwal appointment langsung dari ponsel.
            </p>
        </div>
    </header>

    <main class="max-w-4xl mx-auto w-full py-10 px-6 flex-1">
        @if (session('error'))
            <div class="mb-6 p-4 rounded-2xl bg-red-50 border border-red-200 text-red-700 text-sm font-bold">
                {{ session('error') }}
            </div>
        @endif

        <div class="bg-white rounded-3xl border border-slate-200 p-6 md:p-10 shadow-sm">
            <div class="flex flex-col md:flex-row md:items-center justify-between gap-6 pb-8 border-b border-slate-100">
                <div class="flex items-start gap-4">
                    <div class="w-16 h-16 rounded-2xl orange-gradient text-white flex items-center justify-center shrink-0 shadow-lg shadow-orange-200">
                        <svg class="w-9 h-9" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 18h.01M8 21h8a2 2 0 002-2V5a2 2 0 00-2-2H8a2 2 0 00-2 2v14a2 2 0 002 2z"></path>
                        </svg>
                    </div>
                    <div>
                        <div class="flex flex-wrap items-center gap-2">
                            <h2 class="text-2xl font-extrabold text-slate-900">Rima Konveksi Android</h2>
                            <span class="px-2.5 py-0.5 rounded-full text-xs font-extrabold {{ $available ? 'bg-emerald-50 text-emerald-700 border border-emerald-200' : 'bg-amber-50 text-amber-700 border border-amber-200' }}">
                                {{ $available ? 'v' . $version : 'Menunggu Build' }}
                            </span>
                        </div>
                        <p class="text-sm text-slate-500 mt-1">Build rilis terbaru yang otomatis diperbarui setiap ada update aplikasi Flutter.</p>
                    </div>
                </div>

                @if ($available)
                    <a href="{{ route('download-aplikasi.apk') }}"
                        class="inline-flex items-center justify-center gap-2.5 bg-orange-500 hover:bg-orange-600 text-white font-extrabold px-6 py-4 rounded-2xl shadow-lg shadow-orange-200 transition text-sm shrink-0">
                        <svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2.2" d="M4 16v1a3 3 0 003 3h10a3 3 0 003-3v-1m-4-4l-4 4m0 0l-4-4m4 4V4"></path>
                        </svg>
                        DOWNLOAD APK ({{ $sizeMb }} MB)
                    </a>
                @else
                    <span class="inline-flex items-center justify-center px-6 py-4 rounded-2xl bg-slate-100 text-slate-400 font-extrabold text-sm shrink-0">
                        APK Belum Tersedia
                    </span>
                @endif
            </div>

            <div class="grid grid-cols-1 sm:grid-cols-3 gap-4 py-6 border-b border-slate-100 text-sm">
                <div class="bg-slate-50 rounded-2xl p-4">
                    <span class="text-[11px] font-bold uppercase text-slate-400 block">Versi Rilis</span>
                    <span class="font-extrabold text-slate-900 mt-1 block">v{{ $version }}{{ $commit ? ' (' . $commit . ')' : '' }}</span>
                </div>
                <div class="bg-slate-50 rounded-2xl p-4">
                    <span class="text-[11px] font-bold uppercase text-slate-400 block">Ukuran File</span>
                    <span class="font-extrabold text-slate-900 mt-1 block">{{ $sizeMb ? $sizeMb . ' MB' : '-' }}</span>
                </div>
                <div class="bg-slate-50 rounded-2xl p-4">
                    <span class="text-[11px] font-bold uppercase text-slate-400 block">Terakhir Diperbarui</span>
                    <span class="font-extrabold text-slate-900 mt-1 block">{{ $updatedAt ?? '-' }}</span>
                </div>
            </div>

            @if ($sha256)
                <div class="mt-5 p-3.5 rounded-xl bg-slate-50 border border-slate-200 text-xs text-slate-500 break-all">
                    <strong class="text-slate-700">SHA-256:</strong> <code>{{ $sha256 }}</code>
                </div>
            @endif

            <div class="mt-8 grid grid-cols-1 md:grid-cols-2 gap-6">
                <div>
                    <h3 class="font-extrabold text-slate-900 text-sm uppercase tracking-wider mb-3">Cara Instalasi di Android</h3>
                    <ol class="list-decimal pl-5 space-y-2 text-sm text-slate-600">
                        <li>Tekan tombol <strong>Download APK</strong> di atas dan tunggu hingga file selesai diunduh.</li>
                        <li>Buka file <code>RimaKonveksi-v{{ $version }}.apk</code> dari notifikasi atau folder <em>Downloads</em>.</li>
                        <li>Jika muncul peringatan keamanan, aktifkan izin <strong>Instal aplikasi tidak dikenal</strong> untuk browser Anda, lalu ketuk <strong>Instal</strong>.</li>
                    </ol>
                </div>
                <div class="bg-orange-50 border border-orange-100 rounded-2xl p-5">
                    <h3 class="font-extrabold text-orange-900 text-sm uppercase tracking-wider mb-2">Catatan Penggunaan</h3>
                    <p class="text-xs text-orange-800 leading-relaxed">
                        Aplikasi Android ini ditujukan bagi <strong>Admin & Karyawan</strong> Rima Konveksi. Bagi <strong>Pelanggan</strong>, silakan gunakan website ini langsung untuk melihat katalog, membuat pesanan, membayar via QRIS, dan melacak progres pengerjaan tanpa perlu menginstal aplikasi.
                    </p>
                </div>
            </div>
        </div>
    </main>

    <footer class="bg-white border-t border-slate-200 py-8 mt-12">
        <div class="max-w-7xl mx-auto px-6 text-center">
            <p class="text-xs text-slate-400 font-semibold">&copy; {{ date('Y') }} Rima Konveksi. Seluruh Hak Cipta Dilindungi.</p>
        </div>
    </footer>
</body>
</html>
