import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../models/penugasan_model.dart';
import '../../models/transaksi_model.dart';
import '../../models/pelanggan_model.dart';
import '../../services/penugasan_service.dart';
import '../../services/transaksi_service.dart';
import '../../services/auth_service.dart';

class PenugasanScreen extends StatefulWidget {
  const PenugasanScreen({super.key});

  @override
  State<PenugasanScreen> createState() => _PenugasanScreenState();
}

class _PenugasanScreenState extends State<PenugasanScreen> {
  final _service = PenugasanService();
  final _transaksiService = TransaksiService();
  final _auth = AuthService();
  final _scrollController = ScrollController();
  final _searchController = TextEditingController();

  List<PenugasanModel> _list = [];
  bool _loading = true;
  bool _loadingMore = false;
  bool _isLastPage = false;
  int _page = 1;
  String _role = '';
  String? _selectedStatus;
  DateTime? _debounceTime;

  static const List<String> _jenisTugasPreset = [
    'Potong Kain',
    'Jahit',
    'Obras',
    'Bordir',
    'Finishing & QC',
    'Packing',
  ];

  final List<Map<String, String?>> _statusFilters = const [
    {'label': 'Semua', 'value': null},
    {'label': 'Ditugaskan', 'value': 'Ditugaskan'},
    {'label': 'Dikerjakan', 'value': 'Dikerjakan'},
    {'label': 'Selesai', 'value': 'Selesai'},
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
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      if (!_loading && !_loadingMore && !_isLastPage) {
        _loadMore();
      }
    }
  }

  void _onSearchChanged(String _) {
    if (_debounceTime?.isAfter(DateTime.now()) ?? false) return;
    _debounceTime = DateTime.now().add(const Duration(milliseconds: 500));
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) _loadInitial();
    });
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
      final res = await _service.getPaginated(
        page: 1,
        status: _selectedStatus,
        search: _searchController.text.trim(),
      );
      final List data = res['data'] ?? [];
      if (mounted) {
        setState(() {
          _role = role ?? '';
          _list = data.map((e) => PenugasanModel.fromJson(e)).toList();
          _isLastPage = (res['current_page'] ?? 1) >= (res['last_page'] ?? 1);
          _page = 2;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e'), backgroundColor: Colors.redAccent),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadMore() async {
    setState(() => _loadingMore = true);
    try {
      final res = await _service.getPaginated(
        page: _page,
        status: _selectedStatus,
        search: _searchController.text.trim(),
      );
      final List data = res['data'] ?? [];
      if (mounted) {
        setState(() {
          _list.addAll(data.map((e) => PenugasanModel.fromJson(e)).toList());
          _isLastPage = (res['current_page'] ?? 1) >= (res['last_page'] ?? 1);
          _page++;
        });
      }
    } catch (e) {
      debugPrint('Error load more penugasan: $e');
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _updateStatus(PenugasanModel item, String newStatus) async {
    try {
      await _service.update(item.id!, {'status': newStatus});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Status tugas diubah ke $newStatus')),
        );
        _loadInitial();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  Future<void> _deletePenugasan(PenugasanModel item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Penugasan'),
        content: Text('Hapus tugas "${item.jenisTugas}" milik ${item.namaKaryawan ?? "karyawan"}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    try {
      await _service.delete(item.id!);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Penugasan berhasil dihapus')),
        );
        _loadInitial();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  Future<void> _openAssignSheet({PenugasanModel? existing}) async {
    List<KaryawanOption> karyawanList = [];
    List<TransaksiModel> transaksiList = [];

    try {
      karyawanList = await _service.getKaryawanList();
      if (existing == null) {
        final trxRes = await _transaksiService.getPaginated(page: 1);
        final List trxData = trxRes['data'] ?? [];
        transaksiList = trxData.map((e) => TransaksiModel.fromJson(e)).toList();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e'), backgroundColor: Colors.redAccent),
        );
      }
      return;
    }

    if (!mounted) return;
    if (karyawanList.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Belum ada akun karyawan terdaftar.')),
      );
      return;
    }

    int? selectedTransaksiId = existing?.transaksiId ??
        (transaksiList.isNotEmpty ? transaksiList.first.id : null);
    int? selectedKaryawanId = existing?.karyawanId ?? karyawanList.first.id;
    final tugasCtrl = TextEditingController(text: existing?.jenisTugas ?? _jenisTugasPreset.first);
    final catatanCtrl = TextEditingController(text: existing?.catatan ?? '');
    String? selectedDeadline = existing?.deadline;
    String selectedStatus = existing?.status ?? 'Ditugaskan';
    bool saving = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  existing == null ? 'Assign Pekerjaan ke Karyawan' : 'Edit Penugasan',
                  style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 16),
                if (existing == null) ...[
                  DropdownButtonFormField<int>(
                    value: selectedTransaksiId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Pilih Pesanan / Transaksi',
                      prefixIcon: Icon(Icons.receipt_long_rounded),
                    ),
                    items: transaksiList
                        .map((t) => DropdownMenuItem<int>(
                              value: t.id,
                              child: Text(
                                '#${t.id} • ${t.namaProduk ?? "-"} (${t.namaPelanggan ?? "-"}, ${t.jumlah} pcs)',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                              ),
                            ))
                        .toList(),
                    onChanged: (v) => setModalState(() => selectedTransaksiId = v),
                  ),
                  const SizedBox(height: 14),
                ],
                DropdownButtonFormField<int>(
                  value: selectedKaryawanId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Pilih Karyawan',
                    prefixIcon: Icon(Icons.engineering_rounded),
                  ),
                  items: karyawanList
                      .map((k) => DropdownMenuItem<int>(
                            value: k.id,
                            child: Text(
                              '${k.nama} (${k.tugasAktifCount} tugas aktif)',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                          ))
                      .toList(),
                  onChanged: (v) => setModalState(() => selectedKaryawanId = v),
                ),
                const SizedBox(height: 14),
                const Text('Jenis Tugas', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF64748B))),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _jenisTugasPreset.map((preset) {
                    final active = tugasCtrl.text == preset;
                    return ChoiceChip(
                      label: Text(preset, style: TextStyle(fontSize: 12, color: active ? Colors.white : const Color(0xFF334155))),
                      selected: active,
                      selectedColor: const Color(0xFFF97316),
                      onSelected: (_) => setModalState(() => tugasCtrl.text = preset),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: tugasCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nama Tugas',
                    hintText: 'Contoh: Potong Kain / Jahit / QC',
                  ),
                ),
                const SizedBox(height: 14),
                if (existing != null) ...[
                  DropdownButtonFormField<String>(
                    value: selectedStatus,
                    decoration: const InputDecoration(labelText: 'Status Tugas'),
                    items: const [
                      DropdownMenuItem(value: 'Ditugaskan', child: Text('Ditugaskan')),
                      DropdownMenuItem(value: 'Dikerjakan', child: Text('Dikerjakan')),
                      DropdownMenuItem(value: 'Selesai', child: Text('Selesai')),
                    ],
                    onChanged: (v) => setModalState(() => selectedStatus = v ?? 'Ditugaskan'),
                  ),
                  const SizedBox(height: 14),
                ],
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: selectedDeadline != null
                          ? (DateTime.tryParse(selectedDeadline!) ?? DateTime.now())
                          : DateTime.now().add(const Duration(days: 3)),
                      firstDate: DateTime(2024),
                      lastDate: DateTime(2035),
                    );
                    if (picked != null) {
                      setModalState(() => selectedDeadline = DateFormat('yyyy-MM-dd').format(picked));
                    }
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Deadline (Opsional)',
                      prefixIcon: Icon(Icons.calendar_today_rounded),
                    ),
                    child: Text(
                      selectedDeadline ?? 'Ketuk untuk pilih tanggal deadline',
                      style: TextStyle(
                        color: selectedDeadline != null ? const Color(0xFF1E293B) : const Color(0xFF94A3B8),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: catatanCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Catatan / Instruksi Produksi (Opsional)',
                    hintText: 'Contoh: Prioritas kirim Jumat, cek ukuran lengan',
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: saving
                        ? null
                        : () async {
                            if (selectedKaryawanId == null || tugasCtrl.text.trim().isEmpty) return;
                            if (existing == null && selectedTransaksiId == null) return;
                            setModalState(() => saving = true);
                            try {
                              if (existing == null) {
                                await _service.create(
                                  transaksiId: selectedTransaksiId!,
                                  karyawanId: selectedKaryawanId!,
                                  jenisTugas: tugasCtrl.text.trim(),
                                  catatan: catatanCtrl.text.trim(),
                                  deadline: selectedDeadline,
                                );
                              } else {
                                await _service.update(existing.id!, {
                                  'karyawan_id': selectedKaryawanId,
                                  'jenis_tugas': tugasCtrl.text.trim(),
                                  'catatan': catatanCtrl.text.trim(),
                                  'deadline': selectedDeadline,
                                  'status': selectedStatus,
                                });
                              }
                              if (ctx.mounted) Navigator.pop(ctx);
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(existing == null
                                        ? 'Pekerjaan berhasil ditetapkan!'
                                        : 'Penugasan diperbarui!'),
                                  ),
                                );
                                _loadInitial();
                              }
                            } catch (e) {
                              setModalState(() => saving = false);
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('$e'), backgroundColor: Colors.redAccent),
                                );
                              }
                            }
                          },
                    child: saving
                        ? const CircularProgressIndicator(color: Colors.white)
                        : Text(existing == null ? 'TETAPKAN PEKERJAAN' : 'SIMPAN PERUBAHAN',
                            style: const TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showDetailSheet(PenugasanModel item) {
    final t = item.transaksi;
    final PelangganModel? p = t?.pelanggan;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(item.jenisTugas, style: GoogleFonts.plusJakartaSans(fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(
                'Pesanan #${item.transaksiId} • ${t?.namaProduk ?? "-"} (${t?.jumlah ?? 0} pcs)',
                style: const TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 16),
              _infoRow('Karyawan', item.namaKaryawan ?? '-'),
              _infoRow('Pelanggan', t?.namaPelanggan ?? '-'),
              _infoRow('Status Tugas', item.status),
              if (item.deadline != null) _infoRow('Deadline', item.deadline!),
              if (item.catatan != null && item.catatan!.isNotEmpty)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(top: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7ED),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFFEDD5)),
                  ),
                  child: Text('Instruksi: ${item.catatan}', style: const TextStyle(fontSize: 12, color: Color(0xFF9A3412))),
                ),
              if (p != null) ...[
                const Divider(height: 28),
                const Text('UKURAN PRODUKSI PELANGGAN (CM)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF94A3B8))),
                const SizedBox(height: 10),
                _buildSizeWrap(p),
              ],
              const SizedBox(height: 20),
              if (item.status == 'Ditugaskan')
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _updateStatus(item, 'Dikerjakan');
                    },
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('MULAI KERJAKAN'),
                  ),
                )
              else if (item.status == 'Dikerjakan')
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF10B981)),
                    onPressed: () {
                      Navigator.pop(ctx);
                      _updateStatus(item, 'Selesai');
                    },
                    icon: const Icon(Icons.check_circle_rounded),
                    label: const Text('TANDAI SELESAI'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
          Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF1E293B))),
        ],
      ),
    );
  }

  Widget _buildSizeWrap(PelangganModel p) {
    final entries = <String, String?>{
      'PU': p.bajuPu,
      'PI': p.bajuPi,
      'PA': p.bajuPa,
      'LT': p.bajuLt,
      'DA': p.bajuDa,
      'CLN PI': p.celanaPi,
      'CLN PA': p.celanaPa,
      'CLN PH': p.celanaPh,
      'ROK PI': p.rokPi,
    }.entries.where((e) => e.value != null && e.value!.isNotEmpty && e.value != 'null').toList();

    if (entries.isEmpty) {
      return const Text('Belum ada data ukuran tercatat.', style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)));
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: entries
          .map((e) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Text('${e.key}: ${e.value}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              ))
          .toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = _role == 'admin';
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          isAdmin ? 'Penugasan Karyawan' : 'Tugas Produksi Saya',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _loadInitial),
        ],
      ),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              onPressed: () => _openAssignSheet(),
              icon: const Icon(Icons.assignment_ind_rounded),
              label: const Text('Assign Tugas'),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: const InputDecoration(
                hintText: 'Cari tugas, karyawan, produk, pelanggan...',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: _statusFilters.map((f) {
                final isSelected = _selectedStatus == f['value'];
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
                      setState(() => _selectedStatus = f['value']);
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
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _loadInitial,
                    child: _list.isEmpty
                        ? ListView(
                            children: [
                              SizedBox(height: MediaQuery.of(context).size.height * 0.2),
                              const Icon(Icons.assignment_turned_in_rounded, size: 64, color: Color(0xFFCBD5E1)),
                              const SizedBox(height: 12),
                              Center(
                                child: Text(
                                  isAdmin
                                      ? 'Belum ada pekerjaan yang ditetapkan.'
                                      : 'Belum ada tugas produksi untuk Anda.',
                                  style: const TextStyle(color: Color(0xFF64748B)),
                                ),
                              ),
                            ],
                          )
                        : ListView.builder(
                            controller: _scrollController,
                            padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
                            itemCount: _list.length + (_loadingMore ? 1 : 0),
                            itemBuilder: (ctx, i) {
                              if (i == _list.length) {
                                return const Padding(
                                  padding: EdgeInsets.all(16),
                                  child: Center(child: CircularProgressIndicator()),
                                );
                              }
                              return _buildCard(_list[i], isAdmin);
                            },
                          ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard(PenugasanModel item, bool isAdmin) {
    final Color statusColor;
    final Color statusBg;
    if (item.status == 'Selesai') {
      statusColor = const Color(0xFF10B981);
      statusBg = const Color(0xFFF0FDF4);
    } else if (item.status == 'Dikerjakan') {
      statusColor = const Color(0xFFF97316);
      statusBg = const Color(0xFFFFF7ED);
    } else {
      statusColor = const Color(0xFF3B82F6);
      statusBg = const Color(0xFFEFF6FF);
    }

    final t = item.transaksi;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: InkWell(
        onTap: () => _showDetailSheet(item),
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Pesanan #${item.transaksiId}${item.deadline != null ? ' • DL ${item.deadline}' : ''}',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF94A3B8)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(8)),
                    child: Text(
                      item.status.toUpperCase(),
                      style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: statusColor),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(item.jenisTugas, style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(
                '${t?.namaProduk ?? "-"} (${t?.jumlah ?? 0} pcs) • Pelanggan: ${t?.namaPelanggan ?? "-"}',
                style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
              if (isAdmin) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.person_rounded, size: 14, color: Color(0xFFF97316)),
                    const SizedBox(width: 4),
                    Text(
                      'Karyawan: ${item.namaKaryawan ?? "-"}',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF334155)),
                    ),
                  ],
                ),
              ],
              if (item.catatan != null && item.catatan!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  item.catatan!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: Color(0xFF64748B)),
                ),
              ],
              const Divider(height: 24, color: Color(0xFFF1F5F9)),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (item.status == 'Ditugaskan')
                    TextButton.icon(
                      onPressed: () => _updateStatus(item, 'Dikerjakan'),
                      icon: const Icon(Icons.play_arrow_rounded, size: 18),
                      label: const Text('Mulai'),
                    ),
                  if (item.status == 'Dikerjakan')
                    TextButton.icon(
                      style: TextButton.styleFrom(foregroundColor: const Color(0xFF10B981)),
                      onPressed: () => _updateStatus(item, 'Selesai'),
                      icon: const Icon(Icons.check_circle_rounded, size: 18),
                      label: const Text('Selesai'),
                    ),
                  if (isAdmin) ...[
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 18, color: Color(0xFF64748B)),
                      onPressed: () => _openAssignSheet(existing: item),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Colors.redAccent),
                      onPressed: () => _deletePenugasan(item),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
