class KatalogGambar {
  final int id;
  final String gambar;

  KatalogGambar({required this.id, required this.gambar});

  factory KatalogGambar.fromJson(Map<String, dynamic> json) {
    return KatalogGambar(
      id: json['id'] is int ? json['id'] : int.parse(json['id'].toString()),
      gambar: json['gambar'] ?? '',
    );
  }
}

class KatalogModel {
  final int? id;
  final String judul;
  final String? deskripsi;
  final String? gambar;
  final String? createdAt;
  final List<KatalogGambar>? gallery;

  KatalogModel({
    this.id,
    required this.judul,
    this.deskripsi,
    this.gambar,
    this.createdAt,
    this.gallery,
  });

  factory KatalogModel.fromJson(Map<String, dynamic> json) {
    List<KatalogGambar>? gal;
    if (json['gambars'] != null) {
      gal = (json['gambars'] as List).map((e) => KatalogGambar.fromJson(e)).toList();
    }
    return KatalogModel(
      id: json['id'] != null ? int.tryParse(json['id'].toString()) : null,
      judul: json['judul'] ?? '',
      deskripsi: json['deskripsi'],
      gambar: json['gambar'],
      createdAt: json['created_at'],
      gallery: gal,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'judul': judul,
      'deskripsi': deskripsi,
      'gambar': gambar,
    };
  }
}
