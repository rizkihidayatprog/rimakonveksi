import 'dart:convert';
import 'package:http/http.dart' as http;
import '../constants/api_constants.dart';
import '../models/appointment_model.dart';
import 'auth_service.dart';

class AppointmentService {
  final _auth = AuthService();

  Future<Map<String, String>> _headers() async {
    final token = await _auth.getToken();
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  Future<Map<String, dynamic>> getPaginated({
    int page = 1,
    String? status,
    String? search,
  }) async {
    final queryParams = <String, String>{'page': page.toString()};
    if (status != null && status.isNotEmpty) queryParams['status'] = status;
    if (search != null && search.isNotEmpty) queryParams['search'] = search;

    final uri = Uri.parse(ApiConstants.appointments).replace(queryParameters: queryParams);
    final response = await http.get(uri, headers: await _headers());

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw Exception(_extractError(response, 'Gagal mengambil data appointment'));
  }

  Future<List<AppointmentModel>> getAll({String? status, String? search}) async {
    final res = await getPaginated(page: 1, status: status, search: search);
    final List list = res['data'] ?? [];
    return list.map((e) => AppointmentModel.fromJson(e)).toList();
  }

  Future<AppointmentModel> create(AppointmentModel appointment) async {
    final response = await http.post(
      Uri.parse(ApiConstants.appointments),
      headers: await _headers(),
      body: jsonEncode(appointment.toJson()),
    );

    if (response.statusCode == 201 || response.statusCode == 200) {
      return AppointmentModel.fromJson(jsonDecode(response.body)['data']);
    }
    throw Exception(_extractError(response, 'Gagal membuat appointment'));
  }

  Future<AppointmentModel> update(int id, Map<String, dynamic> data) async {
    final response = await http.put(
      Uri.parse('${ApiConstants.appointments}/$id'),
      headers: await _headers(),
      body: jsonEncode(data),
    );

    if (response.statusCode == 200) {
      return AppointmentModel.fromJson(jsonDecode(response.body)['data']);
    }
    throw Exception(_extractError(response, 'Gagal memperbarui appointment'));
  }

  Future<void> delete(int id) async {
    final response = await http.delete(
      Uri.parse('${ApiConstants.appointments}/$id'),
      headers: await _headers(),
    );

    if (response.statusCode != 200) {
      throw Exception(_extractError(response, 'Gagal menghapus appointment'));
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
