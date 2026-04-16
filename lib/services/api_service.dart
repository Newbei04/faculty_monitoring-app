import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_file/open_file.dart';
import 'package:flutter/material.dart';
import '../models/user.dart';

class ApiService {
  static const String baseUrl = 'https://gallantly-gentleman-mace.ngrok-free.dev/api';

  static Map<String, String> _headers({String? token}) {
    return {
      if (token != null) 'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
      'ngrok-skip-browser-warning': 'true',
    };
  }

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  static Future<void> setToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
  }

  static Future<void> removeToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
  }

  static Future<Map<String, dynamic>> login(
      String email,
      String password,
      ) async {
    final response = await http.post(
      Uri.parse('$baseUrl/login'),
      headers: _headers(),
      body: jsonEncode({'email': email, 'password': password}),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      await setToken(data['token']);
      return data;
    } else {
      throw Exception('Login failed: ${response.body}');
    }
  }

  static Future<User> getUser() async {
    final token = await getToken();
    final response = await http.get(
      Uri.parse('$baseUrl/user'),
      headers: _headers(token: token),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return User.fromJson(data);
    } else {
      throw Exception('Failed to get user');
    }
  }

  static Future<List<dynamic>> getSchedules() async {
    final token = await getToken();
    final response = await http.get(
      Uri.parse('$baseUrl/admin/schedules'),
      headers: _headers(token: token),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to get schedules');
    }
  }

  static Future<List<dynamic>> getUsers() async {
    final token = await getToken();
    final response = await http.get(
      Uri.parse('$baseUrl/admin/users'),
      headers: _headers(token: token),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to get users');
    }
  }

  static Future<List<dynamic>> getFaculties() async {
    final token = await getToken();
    final response = await http.get(
      Uri.parse('$baseUrl/admin/faculties'),
      headers: _headers(token: token),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to get faculties');
    }
  }

  static Future<List<dynamic>> getSubjects() async {
    final token = await getToken();
    final response = await http.get(
      Uri.parse('$baseUrl/admin/subjects'),
      headers: _headers(token: token),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to get subjects');
    }
  }

  static Future<String> generateReport() async {
    final token = await getToken();
    final response = await http.get(
      Uri.parse('$baseUrl/admin/generate-report'),
      headers: _headers(token: token),
    );

    if (response.statusCode == 200) {
      return response.body;
    } else {
      throw Exception('Failed to generate report');
    }
  }

  static Future<List<dynamic>> getAvailableRooms() async {
    final token = await getToken();
    final response = await http.get(
      Uri.parse('$baseUrl/faculty/rooms'),
      headers: _headers(token: token),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to get rooms');
    }
  }

  static Future<List<dynamic>> getAdminRooms() async {
    final token = await getToken();
    final response = await http.get(
      Uri.parse('$baseUrl/admin/rooms'),
      headers: _headers(token: token),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to get rooms');
    }
  }

  static Future<List<dynamic>> getAttendance() async {
    final token = await getToken();
    final response = await http.get(
      Uri.parse('$baseUrl/faculty/attendance'),
      headers: _headers(token: token),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to get attendance');
    }
  }

  static Future<List<dynamic>> getAdminAttendance() async {
    final token = await getToken();
    final response = await http.get(
      Uri.parse('$baseUrl/admin/attendance'),
      headers: _headers(token: token),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to get attendance');
    }
  }

  static Future<Map<String, dynamic>> scanQr(String roomId) async {
    final token = await getToken();
    final response = await http.post(
      Uri.parse('$baseUrl/faculty/scan-qr'),
      headers: _headers(token: token),
      body: jsonEncode({'room_id': roomId}),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to scan QR: ${response.body}');
    }
  }

  static Future<List<dynamic>> getFacultySchedules() async {
    final token = await getToken();
    final response = await http.get(
      Uri.parse('$baseUrl/faculty/schedules'),
      headers: _headers(token: token),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to get schedules');
    }
  }

  static Future<void> downloadAttendancePDF() async {
    try {
      final token = await getToken();

      final dio = Dio();
      dio.options = BaseOptions(
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 60),
        followRedirects: true,
        maxRedirects: 5,
      );

      final response = await dio.get(
        '$baseUrl/admin/generate-report?format=pdf',
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Accept': 'application/pdf',
            'ngrok-skip-browser-warning': 'true',
          },
          responseType: ResponseType.bytes,
          validateStatus: (status) => status != null && status < 500,
        ),
      );

      // Check status code
      if (response.statusCode != 200) {
        String errorMsg = 'Server error: ${response.statusCode}';
        try {
          final jsonBody = String.fromCharCodes(response.data);
          final decoded = jsonDecode(jsonBody);
          errorMsg = decoded['message'] ?? errorMsg;
        } catch (_) {}
        throw Exception(errorMsg);
      }

      // Validate content type
      final contentType = response.headers.value('content-type') ?? '';
      if (!contentType.contains('pdf')) {
        throw Exception('Server did not return a PDF. Check server logs.');
      }

      // Save to documents directory
      final dir = await getApplicationDocumentsDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final filePath = '${dir.path}/attendance_report_$timestamp.pdf';

      final file = File(filePath);
      await file.writeAsBytes(response.data);

      // Open the PDF
      final result = await OpenFile.open(filePath);
      if (result.type != ResultType.done) {
        throw Exception('Could not open PDF: ${result.message}');
      }
    } catch (e) {
      throw Exception('Failed to download PDF: $e');
    }
  }
}