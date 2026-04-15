import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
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
      Uri.parse('$baseUrl/admin/report'),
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
}