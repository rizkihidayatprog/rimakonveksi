import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../models/appointment_model.dart';
import '../../services/appointment_service.dart';
import '../../services/auth_service.dart';

class AppointmentScreen extends StatefulWidget {
  const AppointmentScreen({super.key});

  @override
  State<AppointmentScreen> createState() => _AppointmentScreenState();
}

class _AppointmentScreenState extends State<AppointmentScreen> {
  final _service = AppointmentService();
  final _auth = AuthService();
  final _scrollController = ScrollController();
  final _searchController = TextEditingController();

  List<AppointmentModel> _list = [];
  bool _loading = true;
  bool _loadingMore = false;
  bool _isLastPage = false;
  int _page = 1;
  String _role = '';
  String? _selectedStatus;
  DateTime? _debounceTime;

  final List<Map<String, String?>> _statusFilters = [
    {'label': 'Semua', 'value': null},
    {'label': 'Dijadwalkan', 'value': 'Dijadwalkan'},
    {'label': 'Selesai', 'value': 'Selesai'},
    {'label': 'Dibatalkan', 'value': 'Dibatalkan'},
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
          _list = data.map((e) => AppointmentModel.fromJson(e)).toList();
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
          _list.addAll(data.map((e) => AppointmentModel.fromJson(e)).toList());
          _isLastPage = (res['current_page'] ?? 1) >= (res['last_page'] ?? 1);
          _page++;
        });
      }
    } catch (e) {
      debugPrint('Error load more appointment: $e');
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _openForm({AppointmentModel? existing}) async {
    final formKey = GlobalKey<FormState>();
    final namaCtrl = TextEditingController(text: existing?.namaKlien ?? '');
    final hpCtrl = TextEditingController(text: existing?.noHp ?? '');
    final keperluanCtrl = TextEditingController(text: existing?.keperluan ?? '');
    DateTime selectedDate = existing?.jadwal ?? DateTime.now().add(const Duration(hours: 1));
    String selectedStatus = existing?.status ?? 'Dijadwalkan';
    bool saving = false;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 16,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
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
                  const SizedBox(height: 18),
                  Text(
                    existing == null ? 'Buat Janji Temu Baru' : 'Edit Janji Temu',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: namaCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Nama Pelanggan',
                      prefixIcon: Icon(Icons.person_rounded),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Nama pelanggan wajib diisi' : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: hpCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Nomor HP / WhatsApp (Opsional)',
                      prefixIcon: Icon(Icons.phone_rounded),
                    ),
                  ),
                  const SizedBox(height: 14),
                  InkWell(
                    onTap: () async {
                      final pickedDate = await showDatePicker(
                        context: ctx,
                        initialDate: selectedDate,
                        firstDate: DateTime(2024),
                        lastDate: DateTime(2035),
                      );
                      if (pickedDate == null || !ctx.mounted) return;
                      final pickedTime = await showTimePicker(
                        context: ctx,
                        initialTime: TimeOfDay.fromDateTime(selectedDate),
                      );
                      if (pickedTime == null) return;
                      setModalState(() {
                        selectedDate = DateTime(
                          pickedDate.year,
                          pickedDate.month,
                          pickedDate.day,
                          pickedTime.hour,
                          pickedTime.minute,
                        );
                      });
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Tanggal & Jam Janji Temu',
                        prefixIcon: Icon(Icons.calendar_month_rounded),
                      ),
                      child: Text(
                        DateFormat('EEEE, dd MMM yyyy • HH:mm', 'id_ID').format(selectedDate),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: keperluanCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Keperluan (Ukur Baju, Fitting, Konsultasi, dll.)',
                      prefixIcon: Icon(Icons.notes_rounded),
                      alignLabelWithHint: true,
                    ),
                  ),
                  if (existing != null) ...[
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      value: selectedStatus,
                      decoration: const InputDecoration(
                        labelText: 'Status',
                        prefixIcon: Icon(Icons.flag_rounded),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'Dijadwalkan', child: Text('Dijadwalkan')),
                        DropdownMenuItem(value: 'Selesai', child: Text('Selesai')),
                        DropdownMenuItem(value: 'Dibatalkan', child: Text('Dibatalkan')),
                      ],
                      onChanged: (v) {
                        if (v != null) setModalState(() => selectedStatus = v);
                      },
                    ),
                  ],
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: saving
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate()) return;
                              setModalState(() => saving = true);
                              try {
                                if (existing == null) {
                                  await _service.create(AppointmentModel(
                                    namaKlien: namaCtrl.text.trim(),
                                    noHp: hpCtrl.text.trim().isEmpty ? null : hpCtrl.text.trim(),
                                    jadwal: selectedDate,
                                    keperluan: keperluanCtrl.text.trim().isEmpty
                                        ? null
                                        : keperluanCtrl.text.trim(),
                                  ));
                                } else {
                                  await _service.update(existing.id!, {
                                    'nama_klien': namaCtrl.text.trim(),
                                    'no_hp': hpCtrl.text.trim().isEmpty ? null : hpCtrl.text.trim(),
                                    'jadwal': AppointmentModel.formatJadwalForApi(selectedDate),
                                    'keperluan': keperluanCtrl.text.trim().isEmpty
                                        ? null
                                        : keperluanCtrl.text.trim(),
                                    'status': selectedStatus,
                                  });
                                }
                                if (ctx.mounted) Navigator.pop(ctx, true);
                              } catch (e) {
                                setModalState(() => saving = false);
                                if (ctx.mounted) {
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    SnackBar(
                                      content: Text('$e'),
                                      backgroundColor: Colors.redAccent,
                                    ),
                                  );
                                }
                              }
                            },
                      child: saving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : Text(
                              existing == null ? 'SIMPAN JANJI TEMU' : 'PERBARUI JANJI TEMU',
                              style: const TextStyle(fontWeight: FontWeight.w900),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    namaCtrl.dispose();
    hpCtrl.dispose();
    keperluanCtrl.dispose();

    if (saved == true) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(existing == null
                ? 'Janji temu berhasil dibuat'
                : 'Janji temu berhasil diperbarui'),
            backgroundColor: Colors.green,
          ),
        );
      }
      _loadInitial();
    }
  }

  Future<void> _updateStatus(AppointmentModel item, String newStatus) async {
    try {
      await _service.update(item.id!, {'status': newStatus});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Status diubah menjadi "$newStatus"'),
            backgroundColor: Colors.green,
          ),
        );
      }
      _loadInitial();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  Future<void> _deleteItem(AppointmentModel item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Hapus Janji Temu'),
        content: Text('Hapus jadwal janji temu dengan "${item.namaKlien}"?'),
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

    if (confirm != true) return;
    try {
      await _service.delete(item.id!);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Janji temu berhasil dihapus'), backgroundColor: Colors.green),
        );
      }
      _loadInitial();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1E293B),
        elevation: 0,
        title: Text(
          'Jadwal Appointment',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadInitial,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        backgroundColor: const Color(0xFFF97316),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Janji Temu', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 20, right: 20, top: 16, bottom: 8),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: const InputDecoration(
                hintText: 'Cari nama pelanggan, no HP, atau keperluan...',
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
                      side: BorderSide(
                        color: isSelected ? const Color(0xFFF97316) : const Color(0xFFE2E8F0),
                      ),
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
                        ? _emptyState()
                        : ListView.builder(
                            controller: _scrollController,
                            padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                            itemCount: _list.length + (_loadingMore ? 1 : 0),
                            itemBuilder: (ctx, i) {
                              if (i == _list.length) {
                                return const Padding(
                                  padding: EdgeInsets.all(20),
                                  child: Center(child: CircularProgressIndicator()),
                                );
                              }
                              return _buildCard(_list[i]);
                            },
                          ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard(AppointmentModel item) {
    Color textColor;
    Color bgColor;

    if (item.status == 'Selesai') {
      textColor = const Color(0xFF10B981);
      bgColor = const Color(0xFFF0FDF4);
    } else if (item.status == 'Dibatalkan') {
      textColor = const Color(0xFFEF4444);
      bgColor = const Color(0xFFFEF2F2);
    } else {
      textColor = const Color(0xFFF97316);
      bgColor = const Color(0xFFFFF7ED);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.schedule_rounded, size: 15, color: Color(0xFFF97316)),
                  const SizedBox(width: 6),
                  Text(
                    DateFormat('dd MMM yyyy • HH:mm', 'id_ID').format(item.jadwal),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF475569),
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  item.status.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    color: textColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            item.namaKlien,
            style: GoogleFonts.plusJakartaSans(
              fontWeight: FontWeight.w800,
              fontSize: 16,
              color: const Color(0xFF1E293B),
            ),
          ),
          if (item.noHp != null && item.noHp!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.phone_outlined, size: 14, color: Color(0xFF64748B)),
                const SizedBox(width: 6),
                Text(
                  item.noHp!,
                  style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                ),
              ],
            ),
          ],
          if (item.keperluan != null && item.keperluan!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                item.keperluan!,
                style: const TextStyle(fontSize: 12, color: Color(0xFF334155)),
              ),
            ),
          ],
          if (_role == 'admin' && item.namaKaryawan != null) ...[
            const SizedBox(height: 8),
            Text(
              'Karyawan: ${item.namaKaryawan}',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Color(0xFF94A3B8),
              ),
            ),
          ],
          const Divider(height: 24, color: Color(0xFFF1F5F9)),
          Row(
            children: [
              if (item.status == 'Dijadwalkan') ...[
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _updateStatus(item, 'Selesai'),
                    icon: const Icon(Icons.check_circle_outline_rounded, size: 16),
                    label: const Text('Selesai', style: TextStyle(fontSize: 12)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF10B981),
                      side: const BorderSide(color: Color(0xFF10B981)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _updateStatus(item, 'Dibatalkan'),
                    icon: const Icon(Icons.cancel_outlined, size: 16),
                    label: const Text('Batal', style: TextStyle(fontSize: 12)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFEF4444),
                      side: const BorderSide(color: Color(0xFFEF4444)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ] else
                const Spacer(),
              IconButton(
                tooltip: 'Edit',
                onPressed: () => _openForm(existing: item),
                icon: const Icon(Icons.edit_rounded, size: 20, color: Color(0xFF64748B)),
              ),
              IconButton(
                tooltip: 'Hapus',
                onPressed: () => _deleteItem(item),
                icon: const Icon(Icons.delete_outline_rounded, size: 20, color: Colors.redAccent),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return ListView(
      children: [
        SizedBox(height: MediaQuery.of(context).size.height * 0.18),
        const Icon(Icons.event_available_rounded, size: 64, color: Color(0xFFCBD5E1)),
        const SizedBox(height: 16),
        const Center(
          child: Text(
            'Belum ada jadwal appointment',
            style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF64748B)),
          ),
        ),
        const SizedBox(height: 4),
        const Center(
          child: Text(
            'Tekan tombol "+ Janji Temu" untuk menambahkan jadwal.',
            style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
          ),
        ),
      ],
    );
  }
}
