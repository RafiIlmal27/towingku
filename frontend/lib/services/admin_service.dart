import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_service.dart';

class AdminService {
  static Map<String, String> get _header => {
    'Content-Type': 'application/json',
    'Authorization': 'Bearer ${ApiService.token}',
  };

  static Future<Map<String, dynamic>> adminStats() async {
    final r = await http.get(
      Uri.parse('${ApiService.baseUrl}/admin/stats'),
      headers: _header,
    );
    return _baca(r);
  }

  static Future<Map<String, dynamic>> adminPesanan() async {
    final r = await http.get(
      Uri.parse('${ApiService.baseUrl}/admin/orders'),
      headers: _header,
    );
    return _baca(r);
  }

  static Future<Map<String, dynamic>> adminPengguna() async {
    final r = await http.get(
      Uri.parse('${ApiService.baseUrl}/admin/users'),
      headers: _header,
    );
    return _baca(r);
  }

  static Future<Map<String, dynamic>> adminDriver() async {
    final r = await http.get(
      Uri.parse('${ApiService.baseUrl}/admin/drivers'),
      headers: _header,
    );
    return _baca(r);
  }

  static Future<Map<String, dynamic>> adminTambahDriver({
    required String nama,
    required String platTowing,
    String? telepon,
    String? jenisTowing,
  }) async {
    final r = await http.post(
      Uri.parse('${ApiService.baseUrl}/admin/drivers'),
      headers: _header,
      body: jsonEncode({
        'nama': nama,
        'plat_towing': platTowing,
        'telepon': telepon,
        'jenis_towing': jenisTowing,
      }),
    );
    return _baca(r);
  }

  static Future<Map<String, dynamic>> adminUbahOnline(int id) async {
    final r = await http.patch(
      Uri.parse('${ApiService.baseUrl}/admin/drivers/$id/online'),
      headers: _header,
    );
    return _baca(r);
  }

  static Map<String, dynamic> _baca(http.Response response) {
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    data['berhasil'] = response.statusCode >= 200 && response.statusCode < 300;
    return data;
  }
}
