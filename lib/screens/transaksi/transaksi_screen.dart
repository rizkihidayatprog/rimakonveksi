import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shimmer/shimmer.dart';
import '../../constants/api_constants.dart';
import '../../models/transaksi_model.dart';
import '../../models/pelanggan_model.dart';
import '../../models/produk_model.dart';
import '../../models/penugasan_model.dart';
import '../../services/transaksi_service.dart';
import '../../services/pelanggan_service.dart';
import '../../services/produk_service.dart';
import '../../services/penugasan_service.dart';
import '../../services/auth_service.dart';

class TransaksiScreen extends StatefulWidget {
  const TransaksiScreen({super.key});
  @override
  State<TransaksiScreen> createState() => _TransaksiScreenState();
}

class _TransaksiScreenState extends State<TransaksiScreen> {
  final _ts = TransaksiService();
  final _penugasanService = PenugasanService();
  final _scrollController = ScrollController();
  final _auth = AuthService();

  List<TransaksiModel> _list = [];
  bool _loading = true;
  bool _loadingMore = false;
  bool _isLastPage = false;
  int _page = 1;
  String _role = '';
  dynamic _selectedStatus;
  String? _selectedPaymentFilter;

  final _searchController = TextEditingController();
  DateTime? _debounceTime;

  final List<Map<String, dynamic>> _statusFilters = [
    {'label': 'Semua', 'value': null, 'payment': null},
    {'label': 'Verifikasi QRIS', 'value': null, 'payment': 'Menunggu Verifikasi'},
    {'label': 'Dibuat', 'value': 'Pesanan Dibuat', 'payment': null},
    {'label': 'Proses', 'value': 'Diproses', 'payment': null},
    {'label': 'Selesai', 'value': ['Pesanan Selesai', 'Selesai'], 'payment': null},
  ];

  @override
  void initState() {
    super.initState();
    _loadInitial();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
      if (!_loading && !_loadingMore && !_isLastPage) {
        _loadMore();
      }
    }
  }

  Future<void> _loadInitial() async {
    setState(() {
      _loading = true;
      _page = 1;
      _isLastPage = false;
      _list = [];
    });
    try {
      final role = await _auth.getRole();
      final res = await _ts.getPaginated(
        page: 1,
        search: _searchController.text,
        status: _selectedStatus,
        statusPembayaran: _selectedPaymentFilter,
      );
      final List data = res['data'];
      if (mounted) {
        setState(() {
          _role = role ?? '';
          _list = data.map((e) => TransaksiModel.fromJson(e)).toList();
          _isLastPage = res['current_page'] >= res['last_page'];
          _page = 2;
        });
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadMore() async {
    setState(() => _loadingMore = true);
    try {
      final res = await _ts.getPaginated(
        page: _page,
        search: _searchController.text,
        status: _selectedStatus,
        statusPembayaran: _selectedPaymentFilter,
      );
      final List data = res['data'];
      if (mounted) {
        setState(() {
          _list.addAll(data.map((e) => TransaksiModel.fromJson(e)).toList());
          _isLastPage = res['current_page'] >= res['last_page'];
          _page++;
        });
      }
    } catch (e) {
      debugPrint('Error load more: $e');
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  void _onSearchChanged(String v) {
    if (_debounceTime?.isAfter(DateTime.now()) ?? false) return;
    _debounceTime = DateTime.now().add(const Duration(milliseconds: 600));
    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted) _loadInitial();
    });
  }

  Future<void> _openQrisSettingsDialog() async {
    Map<String, dynamic>? qrisData;
    try {
      qrisData = await _ts.getQris();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      return;
    }
    if (!mounted) return;

    bool uploading = false;
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final isCustom = qrisData?['is_custom'] == true;
          final url = qrisData?['url']?.toString();
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: const Text('Kelola QRIS Rima Konveksi'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isCustom && url != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.network(
                        url,
                        height: 220,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Icon(Icons.qr_code_2_rounded, size: 120, color: Color(0xFF94A3B8)),
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF7ED),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Column(
                        children: [
                          Icon(Icons.qr_code_2_rounded, size: 64, color: Color(0xFFF97316)),
                          SizedBox(height: 8),
                          Text(
                            'Belum ada gambar QRIS resmi. Saat ini web menampilkan placeholder QRIS.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12, color: Color(0xFF9A3412)),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 12),
                  const Text(
                    'Unggah gambar QRIS resmi toko (JPG/PNG/WEBP) agar pelanggan dapat langsung memindai saat membayar di web.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tutup')),
              ElevatedButton.icon(
                onPressed: uploading
                    ? null
                    : () async {
                        final picker = ImagePicker();
                        final picked = await picker.pickImage(source: ImageSource.gallery);
                        if (picked == null) return;
                        setDialogState(() => uploading = true);
                        try {
                          final bytes = await picked.readAsBytes();
                          final updated = await _ts.uploadQris(bytes, picked.name);
                          setDialogState(() {
                            qrisData = updated;
                            uploading = false;
                          });
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Gambar QRIS berhasil diperbarui!')),
                            );
                          }
                        } catch (e) {
                          setDialogState(() => uploading = false);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
                          }
                        }
                      },
                icon: uploading
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.upload_rounded, size: 18),
                label: Text(isCustom ? 'Ganti QRIS' : 'Unggah QRIS'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _openManageSheet(TransaksiModel t) async {
    if (_role != 'admin') return;

    final hargaCtrl = TextEditingController(
      text: t.totalHarga != null && t.totalHarga! > 0 ? t.totalHarga!.toInt().toString() : '',
    );
    String selectedStatus = ['Pesanan Dibuat', 'Diproses', 'Selesai'].contains(t.status)
        ? t.status
        : (t.status.contains('Selesai') ? 'Selesai' : 'Pesanan Dibuat');
    bool busy = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 16,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(color: const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                const SizedBox(height: 16),
                Text('Kelola Transaksi #${t.id}', style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.w800)),
                Text('${t.namaPelanggan ?? "-"} • ${t.namaProduk ?? "-"} (${t.jumlah} pcs)',
                    style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                const SizedBox(height: 18),

                // 1. Status & Harga
                const Text('STATUS & TOTAL HARGA', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF94A3B8))),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: selectedStatus,
                  decoration: const InputDecoration(labelText: 'Status Pesanan'),
                  items: const [
                    DropdownMenuItem(value: 'Pesanan Dibuat', child: Text('Pesanan Dibuat')),
                    DropdownMenuItem(value: 'Diproses', child: Text('Diproses')),
                    DropdownMenuItem(value: 'Selesai', child: Text('Selesai')),
                  ],
                  onChanged: (v) => setModalState(() => selectedStatus = v ?? selectedStatus),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: hargaCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Total Harga (Rp)',
                    hintText: 'Isi agar pelanggan bisa bayar via QRIS',
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: busy
                        ? null
                        : () async {
                            setModalState(() => busy = true);
                            try {
                              final payload = <String, dynamic>{'status': selectedStatus};
                              final parsed = double.tryParse(hargaCtrl.text.trim());
                              if (parsed != null) payload['total_harga'] = parsed;
                              await _ts.update(t.id!, payload);
                              if (ctx.mounted) Navigator.pop(ctx);
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Transaksi berhasil diperbarui')),
                                );
                                _loadInitial();
                              }
                            } catch (e) {
                              setModalState(() => busy = false);
                              if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
                            }
                          },
                    child: const Text('SIMPAN STATUS & HARGA'),
                  ),
                ),

                const Divider(height: 32),

                // 2. Verifikasi Pembayaran QRIS
                const Text('PEMBAYARAN QRIS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF94A3B8))),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${t.statusPembayaran}${t.metodePembayaran != null ? " (${t.metodePembayaran})" : ""}',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                    ),
                    if (t.waktuBayar != null)
                      Text(t.waktuBayar!, style: const TextStyle(fontSize: 10, color: Color(0xFF64748B))),
                  ],
                ),
                if (t.catatanPembayaran != null && t.catatanPembayaran!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text('Catatan: ${t.catatanPembayaran}', style: const TextStyle(fontSize: 12, color: Color(0xFF475569))),
                ],
                if (t.buktiPembayaran != null && t.buktiPembayaran!.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.network(
                      ApiConstants.storageUrl(t.buktiPembayaran!),
                      height: 190,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Padding(
                        padding: EdgeInsets.all(12),
                        child: Text('Gagal memuat foto bukti pembayaran'),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                if (t.statusPembayaran != 'Lunas')
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF10B981)),
                          onPressed: busy
                              ? null
                              : () async {
                                  setModalState(() => busy = true);
                                  try {
                                    await _ts.verifikasiPembayaran(
                                      t.id!,
                                      statusPembayaran: 'Lunas',
                                      metodePembayaran: t.buktiPembayaran != null ? 'QRIS' : 'Tunai',
                                    );
                                    if (ctx.mounted) Navigator.pop(ctx);
                                    if (mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('Pembayaran diverifikasi LUNAS!')),
                                      );
                                      _loadInitial();
                                    }
                                  } catch (e) {
                                    setModalState(() => busy = false);
                                    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
                                  }
                                },
                          icon: const Icon(Icons.verified_rounded, size: 18),
                          label: Text(t.buktiPembayaran != null ? 'Verifikasi Lunas' : 'Tandai Lunas'),
                        ),
                      ),
                      if (t.buktiPembayaran != null) ...[
                        const SizedBox(width: 10),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(foregroundColor: Colors.redAccent),
                          onPressed: busy
                              ? null
                              : () async {
                                  final reason = await _askRejectReason();
                                  if (reason == null) return;
                                  setModalState(() => busy = true);
                                  try {
                                    await _ts.verifikasiPembayaran(
                                      t.id!,
                                      statusPembayaran: 'Ditolak',
                                      metodePembayaran: 'QRIS',
                                      catatanPembayaran: reason,
                                    );
                                    if (ctx.mounted) Navigator.pop(ctx);
                                    if (mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('Bukti pembayaran ditolak')),
                                      );
                                      _loadInitial();
                                    }
                                  } catch (e) {
                                    setModalState(() => busy = false);
                                    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
                                  }
                                },
                          icon: const Icon(Icons.close_rounded, size: 18),
                          label: const Text('Tolak'),
                        ),
                      ],
                    ],
                  ),

                const Divider(height: 32),

                // 3. Penugasan Karyawan
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('PENUGASAN KARYAWAN', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF94A3B8))),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _openQuickAssignDialog(t);
                      },
                      icon: const Icon(Icons.person_add_alt_1_rounded, size: 16),
                      label: const Text('Assign Karyawan'),
                    ),
                  ],
                ),
                if (t.penugasan.isEmpty)
                  const Text('Belum ada karyawan ditugaskan pada pesanan ini.',
                      style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)))
                else
                  ...t.penugasan.map((p) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.engineering_rounded, color: Color(0xFFF97316), size: 20),
                        title: Text('${p.jenisTugas} • ${p.namaKaryawan ?? "-"}',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                        subtitle: Text('Status: ${p.status}${p.deadline != null ? " • DL ${p.deadline}" : ""}',
                            style: const TextStyle(fontSize: 11)),
                      )),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<String?> _askRejectReason() async {
    final ctrl = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tolak Pembayaran QRIS'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: 'Alasan Penolakan',
            hintText: 'Contoh: Nominal tidak sesuai / bukti buram',
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim().isEmpty ? 'Bukti pembayaran tidak valid' : ctrl.text.trim()),
            child: const Text('Tolak'),
          ),
        ],
      ),
    );
  }

  Future<void> _openQuickAssignDialog(TransaksiModel t) async {
    List<KaryawanOption> karyawanList = [];
    try {
      karyawanList = await _penugasanService.getKaryawanList();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      return;
    }
    if (!mounted) return;
    if (karyawanList.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Belum ada karyawan terdaftar')));
      return;
    }

    int selectedKaryawanId = karyawanList.first.id;
    final tugasCtrl = TextEditingController(text: 'Jahit');
    final catatanCtrl = TextEditingController();
    bool saving = false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Text('Assign Pesanan #${t.id}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int>(
                  value: selectedKaryawanId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Karyawan'),
                  items: karyawanList
                      .map((k) => DropdownMenuItem<int>(
                            value: k.id,
                            child: Text('${k.nama} (${k.tugasAktifCount} aktif)', overflow: TextOverflow.ellipsis),
                          ))
                      .toList(),
                  onChanged: (v) => setDialogState(() => selectedKaryawanId = v ?? selectedKaryawanId),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: tugasCtrl,
                  decoration: const InputDecoration(labelText: 'Jenis Tugas', hintText: 'Potong Kain / Jahit / QC'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: catatanCtrl,
                  decoration: const InputDecoration(labelText: 'Catatan (Opsional)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (tugasCtrl.text.trim().isEmpty) return;
                      setDialogState(() => saving = true);
                      try {
                        await _penugasanService.create(
                          transaksiId: t.id!,
                          karyawanId: selectedKaryawanId,
                          jenisTugas: tugasCtrl.text.trim(),
                          catatan: catatanCtrl.text.trim(),
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Karyawan berhasil ditugaskan!')),
                          );
                          _loadInitial();
                        }
                      } catch (e) {
                        setDialogState(() => saving = false);
                        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
                      }
                    },
              child: const Text('Assign'),
            ),
          ],
        ),
      ),
    );
  }

  String _formatCurrency(double? n) => NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0).format(n ?? 0);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text('Riwayat Transaksi', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800)),
        actions: [
          if (_role == 'admin')
            IconButton(
              icon: const Icon(Icons.qr_code_2_rounded),
              tooltip: 'Kelola QRIS',
              onPressed: _openQrisSettingsDialog,
            ),
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _loadInitial),
        ],
      ),
      floatingActionButton: _role == 'admin'
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.pushNamed(context, '/transaksi-form').then((_) => _loadInitial()),
              icon: const Icon(Icons.add_shopping_cart_rounded),
              label: const Text('Pesanan Baru'),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 20, right: 20, top: 20, bottom: 10),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: const InputDecoration(hintText: 'Cari Pelanggan / Produk...', prefixIcon: Icon(Icons.search_rounded)),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Row(
              children: _statusFilters.map((f) {
                final isSelected = _selectedStatus == f['value'] && _selectedPaymentFilter == f['payment'];
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(
                      f['label']!,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        color: isSelected ? Colors.white : const Color(0xFF64748B),
                      ),
                    ),
                    selected: isSelected,
                    onSelected: (_) {
                      setState(() {
                        _selectedStatus = f['value'];
                        _selectedPaymentFilter = f['payment'];
                      });
                      _loadInitial();
                    },
                    selectedColor: const Color(0xFFF97316),
                    backgroundColor: Colors.white,
                    checkmarkColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(50),
                      side: BorderSide(color: isSelected ? const Color(0xFFF97316) : const Color(0xFFE2E8F0)),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: _loading
                ? _buildInitialShimmer()
                : RefreshIndicator(
                    onRefresh: _loadInitial,
                    child: _list.isEmpty
                        ? _emptyState()
                        : ListView.builder(
                            controller: _scrollController,
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            itemCount: _list.length + 1,
                            itemBuilder: (ctx, i) {
                              if (i == _list.length) {
                                return _loadingMore ? _buildMoreShimmer() : (_isLastPage && _list.isNotEmpty ? _buildFooter() : const SizedBox(height: 100));
                              }
                              return _buildTransactionCard(_list[i]);
                            },
                          ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionCard(TransaksiModel t) {
    Color textColor;
    Color bgColor;

    if (t.status.contains('Selesai')) {
      textColor = const Color(0xFF10B981);
      bgColor = const Color(0xFFF0FDF4);
    } else if (t.status == 'Diproses') {
      textColor = const Color(0xFFF97316);
      bgColor = const Color(0xFFFFF7ED);
    } else {
      textColor = const Color(0xFF3B82F6);
      bgColor = const Color(0xFFEFF6FF);
    }

    Color payColor;
    Color payBg;
    if (t.statusPembayaran == 'Lunas') {
      payColor = const Color(0xFF047857);
      payBg = const Color(0xFFECFDF5);
    } else if (t.statusPembayaran == 'Menunggu Verifikasi') {
      payColor = const Color(0xFFB45309);
      payBg = const Color(0xFFFFFBEB);
    } else if (t.statusPembayaran == 'Ditolak') {
      payColor = const Color(0xFFB91C1C);
      payBg = const Color(0xFFFEF2F2);
    } else {
      payColor = const Color(0xFF64748B);
      payBg = const Color(0xFFF1F5F9);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: const Color(0xFFE2E8F0))),
      child: InkWell(
        onTap: () => _openManageSheet(t),
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '#${t.id} • ${DateFormat('dd MMM yyyy, HH:mm').format(DateTime.parse(t.tanggal ?? DateTime.now().toIso8601String()))}',
                    style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8), fontWeight: FontWeight.bold),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(8)),
                    child: Text(t.status.toUpperCase(), style: TextStyle(color: textColor, fontSize: 9, fontWeight: FontWeight.w900)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(t.namaPelanggan ?? '-', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 4),
              Text(t.namaProduk ?? '-', style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: payBg, borderRadius: BorderRadius.circular(8)),
                    child: Text(
                      '${t.statusPembayaran}${t.metodePembayaran != null ? " • ${t.metodePembayaran}" : ""}',
                      style: TextStyle(color: payColor, fontSize: 10, fontWeight: FontWeight.w800),
                    ),
                  ),
                  if (t.penugasan.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: const Color(0xFFEEF2FF), borderRadius: BorderRadius.circular(8)),
                      child: Text(
                        '${t.penugasan.length} Tugas: ${t.penugasan.map((p) => p.namaKaryawan ?? "-").toSet().join(", ")}',
                        style: const TextStyle(color: Color(0xFF4338CA), fontSize: 10, fontWeight: FontWeight.w700),
                      ),
                    ),
                ],
              ),
              const Divider(height: 28, color: Color(0xFFF1F5F9)),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('JUMLAH', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.grey)),
                      Text('${t.jumlah} Pcs', style: const TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text('TOTAL HARGA', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.grey)),
                      Text(_formatCurrency(t.totalHarga), style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w900, color: const Color(0xFF1E293B), fontSize: 16)),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInitialShimmer() {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: 5,
      itemBuilder: (_, __) => Shimmer.fromColors(
        baseColor: Colors.grey[300]!,
        highlightColor: Colors.grey[100]!,
        child: Container(
          height: 180,
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
        ),
      ),
    );
  }

  Widget _buildMoreShimmer() {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: Container(
        height: 150,
        margin: const EdgeInsets.only(bottom: 24),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
      ),
    );
  }

  Widget _buildFooter() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 40),
      child: Center(child: Text('Semua riwayat telah dimuat', style: TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.bold))),
    );
  }

  Widget _emptyState() {
    return ListView(
      children: [
        SizedBox(height: MediaQuery.of(context).size.height * 0.2),
        const Icon(Icons.receipt_long_rounded, size: 64, color: Color(0xFFCBD5E1)),
        const SizedBox(height: 16),
        const Center(child: Text('Belum ada riwayat transaksi.', style: TextStyle(color: Color(0xFF64748B)))),
      ],
    );
  }
}

class TransaksiFormScreen extends StatefulWidget {
  const TransaksiFormScreen({super.key});
  @override
  State<TransaksiFormScreen> createState() => _TransaksiFormScreenState();
}

class _TransaksiFormScreenState extends State<TransaksiFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _ts = TransaksiService();
  final _pelangganService = PelangganService();
  final _produkService = ProdukService();

  List<PelangganModel> _pelangganList = [];
  List<ProdukModel> _produkList = [];
  PelangganModel? _selectedPelanggan;
  ProdukModel? _selectedProduk;
  final _jumlahCtrl = TextEditingController(text: '1');
  final _hargaCtrl = TextEditingController();
  bool _loading = false;
  bool _loadingData = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _jumlahCtrl.dispose();
    _hargaCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final p = await _pelangganService.getAll();
      final pr = await _produkService.getAll();
      if (mounted) setState(() { _pelangganList = p; _produkList = pr; _loadingData = false; });
    } catch (e) {
      if (mounted) { ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e'))); setState(() => _loadingData = false); }
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedPelanggan == null || _selectedProduk == null) return;
    setState(() => _loading = true);
    try {
      final t = TransaksiModel(
        pelangganId: _selectedPelanggan!.id!,
        produkId: _selectedProduk!.id!,
        jumlah: int.parse(_jumlahCtrl.text),
        totalHarga: double.tryParse(_hargaCtrl.text.trim()),
        status: 'Pesanan Dibuat',
        tanggal: DateTime.now().toIso8601String(),
      );
      await _ts.create(t);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pesanan Berhasil Dibuat!')));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(title: Text('Input Pesanan Baru', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800))),
      body: _loadingData
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(color: const Color(0xFFFFF7ED), borderRadius: BorderRadius.circular(24), border: Border.all(color: const Color(0xFFFFEDD5))),
                    child: Row(
                      children: [
                        const Icon(Icons.verified_user_rounded, color: Color(0xFFF97316)),
                        const SizedBox(width: 16),
                        Expanded(child: Text('Isi Total Harga jika ingin pelanggan langsung dapat membayar melalui QRIS.', style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.bold, color: const Color(0xFF9A3412)))),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  DropdownButtonFormField<PelangganModel>(
                    decoration: const InputDecoration(labelText: 'Pilih Pelanggan', prefixIcon: Icon(Icons.person_search_rounded)),
                    value: _selectedPelanggan,
                    items: _pelangganList.map((p) => DropdownMenuItem(value: p, child: Text(p.nama, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)))).toList(),
                    onChanged: (v) => setState(() => _selectedPelanggan = v),
                    validator: (v) => v == null ? 'Pilih pelanggan' : null,
                  ),
                  const SizedBox(height: 20),
                  DropdownButtonFormField<ProdukModel>(
                    decoration: const InputDecoration(labelText: 'Model / Jenis Bahan', prefixIcon: Icon(Icons.inventory_2_rounded)),
                    value: _selectedProduk,
                    items: _produkList.map((p) => DropdownMenuItem(value: p, child: Text(p.namaProduk, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)))).toList(),
                    onChanged: (v) => setState(() => _selectedProduk = v),
                    validator: (v) => v == null ? 'Pilih produk' : null,
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _jumlahCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Jumlah Pesanan (Pcs)', prefixIcon: Icon(Icons.add_shopping_cart_rounded)),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                    validator: (v) => v!.isEmpty ? 'Wajib diisi' : null,
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _hargaCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Total Harga (Rp) - Opsional', prefixIcon: Icon(Icons.payments_rounded), hintText: 'Contoh: 250000'),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 48),
                  SizedBox(
                    height: 60,
                    child: ElevatedButton(
                      onPressed: _loading ? null : _save,
                      child: _loading ? const CircularProgressIndicator(color: Colors.white) : const Text('BUAT PESANAN SEKARANG', style: TextStyle(letterSpacing: 1, fontWeight: FontWeight.w900)),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
    );
  }
}
