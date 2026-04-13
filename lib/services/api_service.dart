import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const String baseUrl = "https://fcapp-backend.onrender.com/api";
  static String? _token;

  static Future<String?> _getToken() async {
    if (_token != null) return _token;
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('auth_token') ?? prefs.getString('jwt_token');
    return _token;
  }

  // Helper to get standard headers
  static Future<Map<String, String>> _getHeaders() async {
    final token = await _getToken();
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  // ================= AUTHENTICATION =================

  static Future<Map<String, dynamic>?> login(
    String email,
    String password, {
    bool isAdmin = true,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/auth/login'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'email': email.trim(),
              'password': password,
              'isAdminLogin': isAdmin,
            }),
          )
          .timeout(const Duration(seconds: 45));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _token = data['token'];
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('auth_token', _token!);
        debugPrint("✅ Login Successful. Token stored.");
        return data;
      } else {
        debugPrint("❌ Login Failed: ${response.statusCode}");
        return null;
      }
    } catch (e) {
      debugPrint("🌐 Network Error during login: $e");
      return null;
    }
  }

  // ================= PAYMENTS & BILLING =================

  static Future<bool> sendManualReminder(String billId) async {
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse('$baseUrl/payments/send-reminder'),
        headers: headers,
        body: jsonEncode({'billId': billId}),
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  // ✅ ADDED: Archive Bill (Soft Delete)
  static Future<bool> archiveBill(String billId) async {
    try {
      final headers = await _getHeaders();
      final response = await http.delete(
        Uri.parse('$baseUrl/payments/$billId'),
        headers: headers,
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint("🌐 Archive Error: $e");
      return false;
    }
  }

  // ✅ ADDED: Restore Bill
  static Future<bool> restoreBill(String billId) async {
    try {
      final headers = await _getHeaders();
      final response = await http.put(
        Uri.parse('$baseUrl/payments/restore/$billId'),
        headers: headers,
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint("🌐 Restore Error: $e");
      return false;
    }
  }

  static Future<bool> createBill(Map<String, dynamic> billData) async {
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse('$baseUrl/payments/create-bill'),
        headers: headers,
        body: jsonEncode(billData),
      );
      return response.statusCode == 201 || response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  static Future<List<dynamic>> fetchAllPayments() async {
    try {
      final token = await _getToken();
      if (token == null) return [];
      final response = await http
          .get(
            Uri.parse('$baseUrl/payments/all'),
            headers: {
              'Authorization': 'Bearer $token',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 20));
      if (response.statusCode == 200) {
        final decodedData = jsonDecode(response.body);
        if (decodedData is List) return decodedData;
        if (decodedData is Map && decodedData.containsKey('data'))
          return decodedData['data'];
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<List<dynamic>> fetchMyBills() async {
    try {
      final token = await _getToken();
      if (token == null) return [];
      final response = await http
          .get(
            Uri.parse('$baseUrl/payments/my-bills'),
            headers: {
              'Authorization': 'Bearer $token',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 20));
      if (response.statusCode == 200) return jsonDecode(response.body);
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<String?> getPayMongoUrl(
    String billId,
    double amount,
    String type,
  ) async {
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse('$baseUrl/payments/paymongo-link'),
        headers: headers,
        body: jsonEncode({'billId': billId, 'amount': amount, 'type': type}),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['checkoutUrl'];
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  static Future<bool> generateBill(Map<String, dynamic> billData) async {
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse('$baseUrl/payments/create-bill'),
        headers: headers,
        body: jsonEncode(billData),
      );
      return response.statusCode == 201 || response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  // ================= ANNOUNCEMENTS =================

  static Future<dynamic> getAnnouncements() async {
    try {
      final token = await _getToken();
      if (token == null) return [];
      final response = await http
          .get(
            Uri.parse('$baseUrl/announcements'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 45));
      if (response.statusCode == 200) {
        final decodedData = jsonDecode(response.body);
        if (decodedData is Map && decodedData.containsKey('data'))
          return decodedData['data'];
        return decodedData;
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<bool> createAnnouncement({
    required String title,
    required String content,
    required String type,
    PlatformFile? file,
  }) async {
    try {
      final token = await _getToken();
      var uri = Uri.parse('$baseUrl/announcements');
      var request = http.MultipartRequest('POST', uri);
      request.headers['Authorization'] = 'Bearer $token';
      request.fields['title'] = title;
      request.fields['content'] = content;
      request.fields['type'] = type;
      request.fields['status'] = "PUBLISHED";
      request.fields['date'] = DateTime.now().toIso8601String();
      if (file != null) {
        if (kIsWeb && file.bytes != null) {
          request.files.add(
            http.MultipartFile.fromBytes(
              'image',
              file.bytes!,
              filename: file.name,
            ),
          );
        } else if (file.path != null) {
          request.files.add(
            await http.MultipartFile.fromPath(
              'image',
              file.path!,
              filename: file.name,
            ),
          );
        }
      }
      var streamedResponse = await request.send().timeout(
        const Duration(seconds: 60),
      );
      var response = await http.Response.fromStream(streamedResponse);
      return response.statusCode == 201 || response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> updateAnnouncementStatus(
    String id,
    String status,
    bool? isPinned,
  ) async {
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse('$baseUrl/announcements/status/$id'),
        headers: headers,
        body: jsonEncode({
          'status': status.toUpperCase(),
          'isPinned': isPinned ?? false,
        }),
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  // ================= USER MANAGEMENT =================

  static Future<List<dynamic>> fetchAllUsers() async {
    try {
      final token = await _getToken();
      if (token == null) return [];
      final response = await http.get(
        Uri.parse('$baseUrl/auth/all-users'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode == 200) {
        final decodedData = jsonDecode(response.body);
        if (decodedData is List) return decodedData;
        if (decodedData is Map && decodedData.containsKey('data'))
          return decodedData['data'];
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<Map<String, dynamic>> updateUserStatus(
    String userId,
    String status,
  ) async {
    try {
      final headers = await _getHeaders();
      final response = await http.put(
        Uri.parse('$baseUrl/auth/update-status/$userId'),
        headers: headers,
        body: jsonEncode({'status': status.toLowerCase()}),
      );
      return jsonDecode(response.body);
    } catch (e) {
      return {'message': 'error'};
    }
  }

  static Future<bool> updateUser(
    String userId,
    Map<String, dynamic> updatedData,
  ) async {
    try {
      final headers = await _getHeaders();
      final response = await http.put(
        Uri.parse('$baseUrl/auth/update-profile/$userId'),
        headers: headers,
        body: jsonEncode(updatedData),
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  static Future<Map<String, dynamic>> archiveUser(String userId) async {
    return await updateUserStatus(userId, 'archived');
  }

  // ================= INCIDENT & PANIC =================

  static Future<bool> updateIncidentStatus(String id, String status) async {
    try {
      final headers = await _getHeaders();
      final response = await http.patch(
        Uri.parse('$baseUrl/incidents/$id'),
        headers: headers,
        body: jsonEncode({'status': status.toLowerCase()}),
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> resolvePanicAlert(String id) async {
    try {
      final headers = await _getHeaders();
      final response = await http.patch(
        Uri.parse('$baseUrl/panic/resolve/$id'),
        headers: headers,
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  // ================= DASHBOARD =================

  static Future<Map<String, dynamic>?> fetchDashboardStats() async {
    try {
      final token = await _getToken();
      final response = await http.get(
        Uri.parse('$baseUrl/dashboard/stats'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode == 200) return jsonDecode(response.body);
      return null;
    } catch (e) {
      return null;
    }
  }

  // ================= SYSTEM =================

  static Future<void> logout() async {
    _token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
  }
}
