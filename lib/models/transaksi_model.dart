import 'pelanggan_model.dart';
import 'produk_model.dart';
import 'penugasan_model.dart';

class TransaksiModel {
  final int? id;
  final int? pelangganId;
  final int produkId;
  final int jumlah;
  final double? totalHarga;
  final String? metodePembayaran;
  final String statusPembayaran;
  final String? buktiPembayaran;
  final String? waktuBayar;
  final String? catatanPembayaran;
  final String status;
  final String? tanggal;
  final String? namaPelanggan;
  final String? namaProduk;
  final PelangganModel? pelanggan;
  final ProdukModel? produk;
  final List<PenugasanModel> penugasan;

  TransaksiModel({
    this.id,
    this.pelangganId,
    required this.produkId,
    required this.jumlah,
    this.totalHarga,
    this.metodePembayaran,
    this.statusPembayaran = 'Belum Bayar',
    this.buktiPembayaran,
    this.waktuBayar,
    this.catatanPembayaran,
    required this.status,
    this.tanggal,
    this.namaPelanggan,
    this.namaProduk,
    this.pelanggan,
    this.produk,
    this.penugasan = const [],
  });

  factory TransaksiModel.fromJson(Map<String, dynamic> json) {
    final rawPenugasan = json['penugasan'];
    return TransaksiModel(
      id: json['id'] != null ? int.tryParse(json['id'].toString()) : null,
      pelangganId: json['pelanggan_id'] != null ? int.tryParse(json['pelanggan_id'].toString()) : null,
      produkId: json['produk_id'] != null ? (int.tryParse(json['produk_id'].toString()) ?? 0) : 0,
      jumlah: json['jumlah'] != null ? (int.tryParse(json['jumlah'].toString()) ?? 0) : 0,
      totalHarga: json['total_harga'] != null ? double.tryParse(json['total_harga'].toString()) : null,
      metodePembayaran: json['metode_pembayaran']?.toString(),
      statusPembayaran: json['status_pembayaran']?.toString() ?? 'Belum Bayar',
      buktiPembayaran: json['bukti_pembayaran']?.toString(),
      waktuBayar: json['waktu_bayar']?.toString(),
      catatanPembayaran: json['catatan_pembayaran']?.toString(),
      status: json['status'] ?? 'Pesanan Dibuat',
      tanggal: json['tanggal'] ?? json['created_at'],
      namaPelanggan: json['pelanggan']?['nama'] ?? json['user']?['nama'],
      namaProduk: json['produk']?['nama_produk'],
      pelanggan: json['pelanggan'] != null ? PelangganModel.fromJson(json['pelanggan']) : null,
      produk: json['produk'] != null ? ProdukModel.fromJson(json['produk']) : null,
      penugasan: rawPenugasan is List
          ? rawPenugasan.map((e) => PenugasanModel.fromJson(e)).toList()
          : const [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (pelangganId != null) 'pelanggan_id': pelangganId,
      'produk_id': produkId,
      'jumlah': jumlah,
      if (totalHarga != null) 'total_harga': totalHarga,
      'status': status,
      'tanggal': tanggal,
    };
  }
}
