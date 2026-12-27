<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Daftar Akun Pelanggan - Rima Konveksi</title>
    <script src="https://cdn.tailwindcss.com"></script>
    <link href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@400;500;600;700;800&display=swap" rel="stylesheet">
    <style>
        body { font-family: 'Plus Jakarta Sans', sans-serif; background-color: #F8FAFC; }
    </style>
</head>
<body class="text-slate-800 min-h-screen flex flex-col">
    <nav class="bg-white border-b border-slate-200 py-4 px-6 sticky top-0 z-50">
        <div class="max-w-7xl mx-auto flex justify-between items-center">
            <a href="{{ route('cek-pesanan') }}" class="text-xl md:text-2xl font-extrabold text-orange-600 tracking-tighter">
                RIMA KONVEKSI
            </a>
            <div class="flex items-center gap-5 text-sm font-semibold">
                <a href="{{ route('cek-pesanan') }}" class="text-slate-600 hover:text-orange-600">Lacak Pesanan</a>
                <a href="{{ route('katalog.index') }}" class="text-slate-600 hover:text-orange-600">Katalog</a>
                <a href="{{ route('download-aplikasi.index') }}" class="text-slate-600 hover:text-orange-600">Download Aplikasi</a>
                <a href="{{ route('login') }}" class="text-orange-600 font-bold hover:underline">Masuk</a>
            </div>
        </div>
    </nav>

    <main class="flex-1 flex items-center justify-center px-4 py-12">
        <div class="w-full max-w-md bg-white rounded-3xl border border-slate-200 shadow-sm p-8 md:p-10">
            <div class="mb-8 text-center">
                <div class="inline-flex items-center justify-center w-14 h-14 rounded-2xl bg-orange-50 text-orange-500 mb-4">
                    <svg class="w-7 h-7" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M18 9v3m0 0v3m0-3h3m-3 0h-3m-2-5a4 4 0 11-8 0 4 4 0 018 0zM3 20a6 6 0 0112 0v1H3v-1z"></path>
                    </svg>
                </div>
                <h1 class="text-2xl font-extrabold text-slate-900">Daftar Akun Pelanggan</h1>
                <p class="text-sm text-slate-500 mt-1">Buat akun gratis untuk memesan pakaian dan melacak status pesanan Anda.</p>
            </div>

            @if ($errors->any())
                <div class="mb-5 p-4 rounded-2xl bg-red-50 border border-red-200 text-red-700 text-sm font-semibold">
                    <ul class="list-disc pl-4 space-y-1">
                        @foreach ($errors->all() as $error)
                            <li>{{ $error }}</li>
                        @endforeach
                    </ul>
                </div>
            @endif

            <form action="{{ route('register.submit') }}" method="POST" class="space-y-4">
                @csrf
                <div>
                    <label for="nama" class="block text-xs font-bold uppercase tracking-wider text-slate-500 mb-2">Nama Lengkap</label>
                    <input id="nama" name="nama" type="text" value="{{ old('nama') }}" required autofocus
                        placeholder="Contoh: Budi Santoso"
                        class="w-full px-4 py-3.5 rounded-xl border border-slate-200 bg-slate-50 focus:bg-white focus:border-orange-500 focus:ring-2 focus:ring-orange-100 outline-none font-medium transition">
                </div>

                <div>
                    <label for="email" class="block text-xs font-bold uppercase tracking-wider text-slate-500 mb-2">Alamat Email</label>
                    <input id="email" name="email" type="email" value="{{ old('email') }}" required
                        placeholder="nama@email.com"
                        class="w-full px-4 py-3.5 rounded-xl border border-slate-200 bg-slate-50 focus:bg-white focus:border-orange-500 focus:ring-2 focus:ring-orange-100 outline-none font-medium transition">
                </div>

                <div>
                    <label for="password" class="block text-xs font-bold uppercase tracking-wider text-slate-500 mb-2">Kata Sandi</label>
                    <input id="password" name="password" type="password" required minlength="6"
                        placeholder="Minimal 6 karakter"
                        class="w-full px-4 py-3.5 rounded-xl border border-slate-200 bg-slate-50 focus:bg-white focus:border-orange-500 focus:ring-2 focus:ring-orange-100 outline-none font-medium transition">
                </div>

                <div>
                    <label for="password_confirmation" class="block text-xs font-bold uppercase tracking-wider text-slate-500 mb-2">Konfirmasi Kata Sandi</label>
                    <input id="password_confirmation" name="password_confirmation" type="password" required minlength="6"
                        placeholder="Ulangi kata sandi"
                        class="w-full px-4 py-3.5 rounded-xl border border-slate-200 bg-slate-50 focus:bg-white focus:border-orange-500 focus:ring-2 focus:ring-orange-100 outline-none font-medium transition">
                </div>

                <button type="submit"
                    class="w-full bg-orange-500 hover:bg-orange-600 text-white font-extrabold py-3.5 rounded-xl shadow-md shadow-orange-200 transition mt-2">
                    DAFTAR SEKARANG
                </button>
            </form>

            <p class="text-center text-sm text-slate-500 mt-6">
                Sudah punya akun pelanggan?
                <a href="{{ route('login') }}" class="text-orange-600 font-bold hover:underline">Masuk di sini</a>
            </p>
        </div>
    </main>
</body>
</html>
