import 'dart:convert';
import 'package:http/http.dart' as http;
import '../constants/api_constants.dart';
import '../models/penugasan_model.dart';
import 'auth_service.dart';

class PenugasanService {
  final _auth = AuthService();

  Future<Map<String, String>> _headers() async {
    final token = await _auth.getToken();
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  Future<List<KaryawanOption>> getKaryawanList() async {
    final response = await http.get(
      Uri.parse(ApiConstants.karyawan),
      headers: await _headers(),
    );
    if (response.statusCode == 200) {
      final List data = jsonDecode(response.body)['data'] ?? [];
      return data.map((e) => KaryawanOption.fromJson(e)).toList();
    }
    throw Exception(_extractError(response, 'Gagal mengambil daftar karyawan'));
  }

  Future<Map<String, dynamic>> getPaginated({
    int page = 1,
    dynamic status,
    int? karyawanId,
    int? transaksiId,
    String? search,
  }) async {
    String url = '${ApiConstants.penugasan}?page=$page';
    if (status != null) {
      if (status is List) {
        for (final s in status) {
          url += '&status[]=$s';
        }
      } else if (status.toString().isNotEmpty) {
        url += '&status=$status';
      }
    }
    if (karyawanId != null) url += '&karyawan_id=$karyawanId';
    if (transaksiId != null) url += '&transaksi_id=$transaksiId';
    if (search != null && search.isNotEmpty) url += '&search=$search';

    final response = await http.get(
      Uri.parse(Uri.encodeFull(url)),
      headers: await _headers(),
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw Exception(_extractError(response, 'Gagal mengambil data penugasan'));
  }

  Future<PenugasanModel> create({
    required int transaksiId,
    required int karyawanId,
    required String jenisTugas,
    String? catatan,
    String? deadline,
  }) async {
    final response = await http.post(
      Uri.parse(ApiConstants.penugasan),
      headers: await _headers(),
      body: jsonEncode({
        'transaksi_id': transaksiId,
        'karyawan_id': karyawanId,
        'jenis_tugas': jenisTugas,
        if (catatan != null && catatan.isNotEmpty) 'catatan': catatan,
        if (deadline != null && deadline.isNotEmpty) 'deadline': deadline,
      }),
    );
    if (response.statusCode == 201 || response.statusCode == 200) {
      return PenugasanModel.fromJson(jsonDecode(response.body)['data']);
    }
    throw Exception(_extractError(response, 'Gagal menetapkan pekerjaan'));
  }

  Future<PenugasanModel> update(int id, Map<String, dynamic> data) async {
    final response = await http.put(
      Uri.parse('${ApiConstants.penugasan}/$id'),
      headers: await _headers(),
      body: jsonEncode(data),
    );
    if (response.statusCode == 200) {
      return PenugasanModel.fromJson(jsonDecode(response.body)['data']);
    }
    throw Exception(_extractError(response, 'Gagal memperbarui penugasan'));
  }

  Future<void> delete(int id) async {
    final response = await http.delete(
      Uri.parse('${ApiConstants.penugasan}/$id'),
      headers: await _headers(),
    );
    if (response.statusCode != 200) {
      throw Exception(_extractError(response, 'Gagal menghapus penugasan'));
    }
  }

  String _extractError(http.Response response, String fallback) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map && decoded['message'] != null) {
        return decoded['message'].toString();
      }
    } catch (_) {}
    return fallback;
  }
}
