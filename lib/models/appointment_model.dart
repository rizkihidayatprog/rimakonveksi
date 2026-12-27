class AppointmentModel {
  final int? id;
  final String namaKlien;
  final String? noHp;
  final DateTime jadwal;
  final String? keperluan;
  final String status;
  final String? namaKaryawan;

  AppointmentModel({
    this.id,
    required this.namaKlien,
    this.noHp,
    required this.jadwal,
    this.keperluan,
    this.status = 'Dijadwalkan',
    this.namaKaryawan,
  });

  factory AppointmentModel.fromJson(Map<String, dynamic> json) {
    return AppointmentModel(
      id: json['id'] != null ? int.tryParse(json['id'].toString()) : null,
      namaKlien: json['nama_klien'] ?? '',
      noHp: json['no_hp'],
      jadwal: DateTime.tryParse(json['jadwal'] ?? '')?.toLocal() ?? DateTime.now(),
      keperluan: json['keperluan'],
      status: json['status'] ?? 'Dijadwalkan',
      namaKaryawan: json['user']?['nama'],
    );
  }

  static String formatJadwalForApi(DateTime dt) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${dt.year}-${two(dt.month)}-${two(dt.day)} ${two(dt.hour)}:${two(dt.minute)}:00';
  }

  Map<String, dynamic> toJson() => {
        'nama_klien': namaKlien,
        'no_hp': noHp,
        'jadwal': formatJadwalForApi(jadwal),
        'keperluan': keperluan,
      };
}
