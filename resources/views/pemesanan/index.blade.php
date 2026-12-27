<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Pemesanan Pelanggan - Rima Konveksi</title>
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
            <div class="flex flex-wrap items-center gap-5 text-sm font-semibold">
                <a href="{{ route('cek-pesanan') }}" class="text-slate-600 hover:text-orange-600">Lacak Pesanan</a>
                <a href="{{ route('katalog.index') }}" class="text-slate-600 hover:text-orange-600">Katalog Model</a>
                <a href="{{ route('download-aplikasi.index') }}" class="text-slate-600 hover:text-orange-600">Download Aplikasi</a>
                <a href="{{ route('pemesanan.index') }}" class="text-orange-600 font-bold">Pemesanan Saya</a>
                <div class="flex items-center gap-3 pl-3 border-l border-slate-200">
                    <span class="text-xs font-bold text-slate-700 bg-slate-100 px-3 py-1.5 rounded-full">{{ $user->nama }}</span>
                    <form action="{{ route('logout') }}" method="POST" class="inline">
                        @csrf
                        <button type="submit" class="text-xs font-bold text-red-600 hover:text-red-700 bg-red-50 px-3 py-1.5 rounded-xl transition">
                            Keluar
                        </button>
                    </form>
                </div>
            </div>
        </div>
    </nav>

    <!-- Header -->
    <header class="orange-gradient text-white py-12 px-6">
        <div class="max-w-7xl mx-auto flex flex-col md:flex-row md:items-center md:justify-between gap-6">
            <div>
                <p class="text-orange-100 text-xs font-bold uppercase tracking-widest mb-2">Portal Pelanggan Rima Konveksi</p>
                <h1 class="text-3xl md:text-4xl font-extrabold">Halo, {{ $user->nama }}!</h1>
                <p class="text-orange-100 mt-1 text-sm md:text-base">Buat pesanan konveksi baru dan pantau progres pengerjaan Anda secara langsung.</p>
            </div>
            <div class="grid grid-cols-3 gap-3 md:gap-4">
                <div class="bg-white/15 backdrop-blur rounded-2xl px-4 py-3 text-center">
                    <div class="text-2xl font-extrabold">{{ $totalPesanan }}</div>
                    <div class="text-[11px] font-semibold text-orange-100">Total</div>
                </div>
                <div class="bg-white/15 backdrop-blur rounded-2xl px-4 py-3 text-center">
                    <div class="text-2xl font-extrabold">{{ $pesananAktif }}</div>
                    <div class="text-[11px] font-semibold text-orange-100">Diproses</div>
                </div>
                <div class="bg-white/15 backdrop-blur rounded-2xl px-4 py-3 text-center">
                    <div class="text-2xl font-extrabold">{{ $pesananSelesai }}</div>
                    <div class="text-[11px] font-semibold text-orange-100">Selesai</div>
                </div>
            </div>
        </div>
    </header>

    <main class="max-w-7xl mx-auto w-full py-10 px-6 flex-1">
        @if (session('success'))
            <div class="mb-6 p-4 rounded-2xl bg-emerald-50 border border-emerald-200 text-emerald-700 text-sm font-bold flex items-center justify-between">
                <span>{{ session('success') }}</span>
            </div>
        @endif

        @if ($errors->any())
            <div class="mb-6 p-4 rounded-2xl bg-red-50 border border-red-200 text-red-700 text-sm font-semibold">
                <ul class="list-disc pl-4 space-y-1">
                    @foreach ($errors->all() as $error)
                        <li>{{ $error }}</li>
                    @endforeach
                </ul>
            </div>
        @endif

        <div class="grid grid-cols-1 lg:grid-cols-12 gap-8 items-start">
            <!-- Form Buat Pesanan -->
            <section class="lg:col-span-5 bg-white rounded-3xl border border-slate-200 p-6 md:p-8 shadow-sm">
                <div class="mb-6">
                    <span class="text-xs font-extrabold uppercase tracking-wider text-orange-600 bg-orange-50 px-3 py-1 rounded-full">Form Pemesanan</span>
                    <h2 class="text-xl font-extrabold text-slate-900 mt-3">Buat Pesanan Baru</h2>
                    <p class="text-xs text-slate-500 mt-1">Pilih produk/model dan masukkan jumlah yang diinginkan. Harga akhir akan dikonfirmasi oleh Admin setelah proses produksi.</p>
                </div>

                @if ($produkList->isEmpty())
                    <div class="p-6 rounded-2xl bg-slate-50 border border-dashed border-slate-300 text-center text-sm text-slate-500">
                        Belum ada daftar produk tersedia saat ini. Silakan hubungi Admin Rima Konveksi.
                    </div>
                @else
                    <form action="{{ route('pemesanan.store') }}" method="POST" class="space-y-5">
                        @csrf
                        <div>
                            <label for="produk_id" class="block text-xs font-bold uppercase tracking-wider text-slate-500 mb-2">Model / Produk</label>
                            <select id="produk_id" name="produk_id" required
                                class="w-full px-4 py-3.5 rounded-xl border border-slate-200 bg-slate-50 focus:bg-white focus:border-orange-500 focus:ring-2 focus:ring-orange-100 outline-none font-semibold text-sm transition">
                                <option value="">-- Pilih Produk / Model --</option>
                                @foreach ($produkList as $produk)
                                    <option value="{{ $produk->id }}" {{ old('produk_id') == $produk->id ? 'selected' : '' }}>
                                        {{ $produk->nama_produk }} ({{ $produk->jenis_produk }})
                                    </option>
                                @endforeach
                            </select>
                        </div>

                        <div>
                            <label for="jumlah" class="block text-xs font-bold uppercase tracking-wider text-slate-500 mb-2">Jumlah Pesanan (Pcs)</label>
                            <input id="jumlah" name="jumlah" type="number" min="1" max="10000" value="{{ old('jumlah', 1) }}" required
                                class="w-full px-4 py-3.5 rounded-xl border border-slate-200 bg-slate-50 focus:bg-white focus:border-orange-500 focus:ring-2 focus:ring-orange-100 outline-none font-bold text-sm transition">
                        </div>

                        <button type="submit"
                            class="w-full bg-orange-500 hover:bg-orange-600 text-white font-extrabold py-4 rounded-xl shadow-md shadow-orange-200 transition text-sm tracking-wide">
                            KIRIM PESANAN SEKARANG
                        </button>
                    </form>
                @endif

                <div class="mt-6 pt-6 border-t border-slate-100 flex items-center justify-between text-xs text-slate-500">
                    <span>Ingin lihat referensi model dulu?</span>
                    <a href="{{ route('katalog.index') }}" class="text-orange-600 font-bold hover:underline">Buka Katalog &rarr;</a>
                </div>
            </section>

            <!-- Daftar Status Pesanan -->
            <section class="lg:col-span-7 space-y-5">
                <div class="flex flex-wrap items-center justify-between gap-3">
                    <h2 class="text-xl font-extrabold text-slate-900">Riwayat & Status Pesanan Saya</h2>
                    <div class="flex flex-wrap gap-2">
                        @php
                            $tabs = [
                                ['label' => 'Semua', 'val' => null],
                                ['label' => 'Dibuat', 'val' => 'Pesanan Dibuat'],
                                ['label' => 'Diproses', 'val' => 'Diproses'],
                                ['label' => 'Selesai', 'val' => 'Selesai'],
                            ];
                        @endphp
                        @foreach ($tabs as $tab)
                            @php $active = $statusFilter === $tab['val']; @endphp
                            <a href="{{ $tab['val'] ? route('pemesanan.index', ['status' => $tab['val']]) : route('pemesanan.index') }}"
                                class="px-3.5 py-1.5 rounded-full text-xs font-bold border transition {{ $active ? 'bg-orange-500 text-white border-orange-500' : 'bg-white text-slate-600 border-slate-200 hover:border-orange-300' }}">
                                {{ $tab['label'] }}
                            </a>
                        @endforeach
                    </div>
                </div>

                @if ($pesanan->isEmpty())
                    <div class="bg-white rounded-3xl border border-slate-200 p-12 text-center">
                        <div class="inline-flex items-center justify-center w-14 h-14 rounded-2xl bg-slate-100 text-slate-400 mb-4">
                            <svg class="w-7 h-7" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                                <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M20 13V6a2 2 0 00-2-2H6a2 2 0 00-2 2v7m16 0v5a2 2 0 01-2 2H6a2 2 0 01-2-2v-5m16 0h-2.586a1 1 0 00-.707.293l-2.414 2.414a1 1 0 01-.707.293h-3.172a1 1 0 01-.707-.293l-2.414-2.414A1 1 0 006.586 13H4"></path>
                            </svg>
                        </div>
                        <h3 class="font-extrabold text-slate-700">Belum ada pesanan</h3>
                        <p class="text-sm text-slate-400 mt-1">Gunakan form di sebelah kiri untuk membuat pesanan pertama Anda.</p>
                    </div>
                @else
                    <div class="space-y-4">
                        @foreach ($pesanan as $item)
                            @php
                                $isDone = str_contains($item->status, 'Selesai');
                                $isProcess = $item->status === 'Diproses' || str_contains($item->status, 'Pengerjaan');
                                $pct = $isDone ? 100 : ($isProcess ? 70 : 30);
                                $badgeClass = $isDone
                                    ? 'bg-emerald-50 text-emerald-600'
                                    : ($isProcess ? 'bg-orange-50 text-orange-600' : 'bg-blue-50 text-blue-600');
                                $statusMsg = $isDone
                                    ? 'Pesanan selesai dan siap diambil di outlet Rima Konveksi.'
                                    : ($isProcess ? 'Tim penjahit sedang mengerjakan pesanan Anda.' : 'Pesanan diterima dan masuk antrean produksi.');
                            @endphp
                            <div class="bg-white rounded-3xl border border-slate-200 p-6 shadow-sm">
                                <div class="flex flex-wrap items-start justify-between gap-3">
                                    <div>
                                        <span class="text-xs font-semibold text-slate-400">
                                            #{{ $item->id }} &bull; {{ \Carbon\Carbon::parse($item->tanggal ?? $item->created_at)->format('d M Y, H:i') }}
                                        </span>
                                        <h3 class="text-lg font-extrabold text-slate-900 mt-1">
                                            {{ $item->produk->nama_produk ?? 'Produk' }}
                                        </h3>
                                    </div>
                                    <span class="px-3 py-1 rounded-xl text-xs font-extrabold uppercase tracking-wider {{ $badgeClass }}">
                                        {{ $item->status }}
                                    </span>
                                </div>

                                <div class="mt-4">
                                    <div class="flex justify-between text-xs font-bold text-slate-500 mb-1.5">
                                        <span>{{ $statusMsg }}</span>
                                        <span class="text-orange-600">{{ $pct }}%</span>
                                    </div>
                                    <div class="w-full h-2 bg-slate-100 rounded-full overflow-hidden">
                                        <div class="h-full rounded-full {{ $isDone ? 'bg-emerald-500' : 'bg-orange-500' }}" style="width: {{ $pct }}%"></div>
                                    </div>
                                </div>

                                @php
                                    $payStatus = $item->status_pembayaran ?? 'Belum Bayar';
                                    $hasPrice = $item->total_harga && $item->total_harga > 0;
                                    $payBadge = match ($payStatus) {
                                        'Lunas' => 'bg-emerald-50 text-emerald-700 border-emerald-200',
                                        'Menunggu Verifikasi' => 'bg-amber-50 text-amber-700 border-amber-200',
                                        'Ditolak' => 'bg-red-50 text-red-700 border-red-200',
                                        default => 'bg-slate-100 text-slate-600 border-slate-200',
                                    };
                                @endphp
                                <div class="mt-5 pt-4 border-t border-slate-100 flex flex-wrap justify-between items-center gap-4 text-sm">
                                    <div>
                                        <span class="text-[10px] font-bold uppercase text-slate-400 block">Jumlah</span>
                                        <span class="font-extrabold text-slate-800">{{ $item->jumlah }} Pcs</span>
                                    </div>
                                    <div>
                                        <span class="text-[10px] font-bold uppercase text-slate-400 block mb-1">Pembayaran</span>
                                        <span class="inline-flex items-center px-2.5 py-0.5 rounded-lg text-[11px] font-extrabold border {{ $payBadge }}">
                                            {{ $payStatus }}{{ $item->metode_pembayaran ? ' • ' . $item->metode_pembayaran : '' }}
                                        </span>
                                    </div>
                                    <div class="text-right">
                                        <span class="text-[10px] font-bold uppercase text-slate-400 block">Total Harga</span>
                                        @if ($hasPrice)
                                            <span class="font-extrabold text-slate-900">Rp {{ number_format($item->total_harga, 0, ',', '.') }}</span>
                                        @else
                                            <span class="font-semibold text-slate-400 text-xs">Menunggu konfirmasi Admin</span>
                                        @endif
                                    </div>
                                </div>

                                @if ($payStatus === 'Ditolak' && $item->catatan_pembayaran)
                                    <div class="mt-3 p-3 rounded-xl bg-red-50 border border-red-200 text-xs text-red-700 font-semibold">
                                        Alasan penolakan: {{ $item->catatan_pembayaran }}
                                    </div>
                                @endif

                                @if ($hasPrice && in_array($payStatus, ['Belum Bayar', 'Ditolak']))
                                    <div class="mt-4 flex flex-wrap gap-2">
                                        @if (!empty($aulaaEnabled))
                                            <form action="{{ route('pemesanan.bayar-aulaa', $item->id) }}" method="POST" class="inline">
                                                @csrf
                                                <button type="submit"
                                                    class="w-full sm:w-auto inline-flex items-center justify-center gap-2 bg-orange-500 hover:bg-orange-600 text-white font-extrabold text-xs px-5 py-3 rounded-xl shadow-sm transition">
                                                    Bayar QRIS Otomatis (Aulaa)
                                                </button>
                                            </form>
                                        @endif
                                        <button type="button"
                                            onclick="openQrisModal({{ $item->id }}, 'Rp {{ number_format($item->total_harga, 0, ',', '.') }}', '{{ route('pemesanan.bayar-qris', $item->id) }}')"
                                            class="w-full sm:w-auto inline-flex items-center justify-center gap-2 bg-slate-900 hover:bg-orange-600 text-white font-extrabold text-xs px-5 py-3 rounded-xl transition">
                                            <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                                                <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 4v1m6 11h2m-6 0h-2v4m0-11v3m0 0h.01M12 12h4.01M16 20h4M4 12h4m12 0h.01M5 8h2a1 1 0 001-1V5a1 1 0 00-1-1H5a1 1 0 00-1 1v2a1 1 0 001 1zm12 0h2a1 1 0 001-1V5a1 1 0 00-1-1h-2a1 1 0 00-1 1v2a1 1 0 001 1zM5 20h2a1 1 0 001-1v-2a1 1 0 00-1-1H5a1 1 0 00-1 1v2a1 1 0 001 1z"></path>
                                            </svg>
                                            {{ $payStatus === 'Ditolak' ? 'Kirim Ulang Bukti QRIS' : (!empty($aulaaEnabled) ? 'Unggah Bukti Manual' : 'Bayar via QRIS') }}
                                        </button>
                                    </div>
                                @elseif ($payStatus === 'Menunggu Verifikasi')
                                    <div class="mt-4 p-3 rounded-xl bg-amber-50 border border-amber-200 flex flex-wrap items-center justify-between gap-2 text-xs text-amber-800 font-semibold">
                                        <span>Bukti QRIS terkirim, sedang diverifikasi oleh Admin.</span>
                                        @if ($item->bukti_pembayaran)
                                            <a href="{{ asset('storage/' . $item->bukti_pembayaran) }}" target="_blank" class="underline font-extrabold">Lihat Bukti</a>
                                        @endif
                                    </div>
                                @elseif ($payStatus === 'Lunas' && $item->bukti_pembayaran)
                                    <div class="mt-3 text-right">
                                        <a href="{{ asset('storage/' . $item->bukti_pembayaran) }}" target="_blank" class="text-xs font-bold text-emerald-700 hover:underline">Lihat Bukti Pembayaran &rarr;</a>
                                    </div>
                                @endif
                            </div>
                        @endforeach
                    </div>
                @endif
            </section>
        </div>
    </main>

    <!-- Modal Pembayaran QRIS -->
    <div id="qrisModal" class="fixed inset-0 z-50 hidden items-center justify-center bg-slate-900/60 backdrop-blur-sm p-4">
        <div class="bg-white rounded-3xl max-w-md w-full p-6 shadow-2xl max-h-[92vh] overflow-y-auto">
            <div class="flex items-center justify-between mb-4">
                <div>
                    <span class="text-[10px] font-extrabold uppercase tracking-wider text-orange-600 bg-orange-50 px-2.5 py-1 rounded-full">Pembayaran Digital</span>
                    <h3 class="text-lg font-extrabold text-slate-900 mt-1">Bayar dengan QRIS</h3>
                </div>
                <button type="button" onclick="closeQrisModal()" class="w-9 h-9 rounded-full bg-slate-100 hover:bg-slate-200 text-slate-600 font-bold">&times;</button>
            </div>

            <div class="bg-slate-50 border border-slate-200 rounded-2xl p-4 text-center mb-4">
                <p class="text-xs font-semibold text-slate-500">Pesanan <strong id="qrisOrderLabel" class="text-slate-800">#-</strong></p>
                <p class="text-2xl font-extrabold text-orange-600 mt-1" id="qrisAmountLabel">Rp 0</p>
                <div class="mt-3 flex justify-center">
                    <img src="{{ $qrisUrl }}" alt="QRIS Rima Konveksi" class="w-56 h-auto rounded-2xl border border-slate-200 bg-white p-2 shadow-sm">
                </div>
                <p class="text-[11px] text-slate-500 mt-3 leading-relaxed">
                    Scan QRIS di atas menggunakan <strong>GoPay, OVO, DANA, ShopeePay, LinkAja, atau Mobile Banking</strong> sesuai nominal tagihan, lalu unggah bukti pembayarannya.
                </p>
            </div>

            <form id="qrisForm" method="POST" enctype="multipart/form-data" class="space-y-4">
                @csrf
                <div>
                    <label for="bukti_pembayaran" class="block text-xs font-bold uppercase tracking-wider text-slate-500 mb-1.5">Unggah Bukti Pembayaran (JPG/PNG/WEBP)</label>
                    <input id="bukti_pembayaran" name="bukti_pembayaran" type="file" accept="image/*" required
                        class="w-full text-xs text-slate-600 file:mr-3 file:py-2 file:px-4 file:rounded-xl file:border-0 file:text-xs file:font-bold file:bg-orange-50 file:text-orange-600 hover:file:bg-orange-100 border border-slate-200 rounded-xl p-2 bg-slate-50">
                </div>
                <div>
                    <label for="catatan_pembayaran" class="block text-xs font-bold uppercase tracking-wider text-slate-500 mb-1.5">Catatan (Opsional)</label>
                    <input id="catatan_pembayaran" name="catatan_pembayaran" type="text" maxlength="255" placeholder="Contoh: Transfer via DANA a.n. Budi"
                        class="w-full px-3.5 py-2.5 rounded-xl border border-slate-200 bg-slate-50 focus:bg-white focus:border-orange-500 outline-none text-sm">
                </div>
                <div class="flex gap-2 pt-1">
                    <button type="button" onclick="closeQrisModal()" class="flex-1 py-3 rounded-xl border border-slate-200 font-bold text-xs text-slate-600 hover:bg-slate-50">Batal</button>
                    <button type="submit" class="flex-1 py-3 rounded-xl bg-orange-500 hover:bg-orange-600 text-white font-extrabold text-xs shadow-md shadow-orange-200">Kirim Bukti QRIS</button>
                </div>
            </form>
        </div>
    </div>

    <script>
        function openQrisModal(orderId, amount, actionUrl) {
            document.getElementById('qrisOrderLabel').textContent = '#' + orderId;
            document.getElementById('qrisAmountLabel').textContent = amount;
            document.getElementById('qrisForm').action = actionUrl;
            const modal = document.getElementById('qrisModal');
            modal.classList.remove('hidden');
            modal.classList.add('flex');
        }
        function closeQrisModal() {
            const modal = document.getElementById('qrisModal');
            modal.classList.add('hidden');
            modal.classList.remove('flex');
        }
    </script>

    <footer class="bg-white border-t border-slate-200 py-8 mt-12">
        <div class="max-w-7xl mx-auto px-6 text-center">
            <p class="text-xs text-slate-400 font-semibold">&copy; {{ date('Y') }} Rima Konveksi. Seluruh Hak Cipta Dilindungi.</p>
        </div>
    </footer>
</body>
</html>
