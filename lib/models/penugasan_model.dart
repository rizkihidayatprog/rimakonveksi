import 'transaksi_model.dart';

class KaryawanOption {
  final int id;
  final String nama;
  final String email;
  final int tugasAktifCount;

  KaryawanOption({
    required this.id,
    required this.nama,
    required this.email,
    this.tugasAktifCount = 0,
  });

  factory KaryawanOption.fromJson(Map<String, dynamic> json) {
    return KaryawanOption(
      id: int.tryParse(json['id'].toString()) ?? 0,
      nama: json['nama']?.toString() ?? '-',
      email: json['email']?.toString() ?? '',
      tugasAktifCount: int.tryParse(json['tugas_aktif_count']?.toString() ?? '0') ?? 0,
    );
  }
}

class PenugasanModel {
  final int? id;
  final int transaksiId;
  final int karyawanId;
  final String jenisTugas;
  final String? catatan;
  final String status;
  final String? deadline;
  final String? mulaiAt;
  final String? selesaiAt;
  final String? namaKaryawan;
  final String? namaPemberiTugas;
  final TransaksiModel? transaksi;

  PenugasanModel({
    this.id,
    required this.transaksiId,
    required this.karyawanId,
    required this.jenisTugas,
    this.catatan,
    this.status = 'Ditugaskan',
    this.deadline,
    this.mulaiAt,
    this.selesaiAt,
    this.namaKaryawan,
    this.namaPemberiTugas,
    this.transaksi,
  });

  factory PenugasanModel.fromJson(Map<String, dynamic> json) {
    return PenugasanModel(
      id: json['id'] != null ? int.tryParse(json['id'].toString()) : null,
      transaksiId: int.tryParse(json['transaksi_id']?.toString() ?? '0') ?? 0,
      karyawanId: int.tryParse(json['karyawan_id']?.toString() ?? '0') ?? 0,
      jenisTugas: json['jenis_tugas']?.toString() ?? '-',
      catatan: json['catatan']?.toString(),
      status: json['status']?.toString() ?? 'Ditugaskan',
      deadline: json['deadline']?.toString(),
      mulaiAt: json['mulai_at']?.toString(),
      selesaiAt: json['selesai_at']?.toString(),
      namaKaryawan: json['karyawan']?['nama']?.toString(),
      namaPemberiTugas: json['pemberi_tugas']?['nama']?.toString(),
      transaksi: json['transaksi'] != null ? TransaksiModel.fromJson(json['transaksi']) : null,
    );
  }
}
