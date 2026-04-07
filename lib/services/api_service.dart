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

  // ✅ FIXED: Updated path to '/create-bill' to match backend routes
  static Future<bool> createBill(Map<String, dynamic> billData) async {
    try {
      final token = await _getToken();
      final response = await http.post(
        Uri.parse('$baseUrl/payments/create-bill'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(billData),
      );
      return response.statusCode == 201 || response.statusCode == 200;
    } catch (e) {
      debugPrint("❌ createBill Error: $e");
      return false;
    }
  }

  /// FETCH ALL PAYMENTS (Admin View)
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
      debugPrint("❌ fetchAllPayments Error: $e");
      return [];
    }
  }

  /// FETCH MY BILLS (Resident View)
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

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return [];
    } catch (e) {
      debugPrint("❌ fetchMyBills Error: $e");
      return [];
    }
  }

  /// GET PAYMONGO URL (Resident Checkout)
  static Future<String?> getPayMongoUrl(
    String billId,
    double amount,
    String type,
  ) async {
    try {
      final token = await _getToken();
      final response = await http.post(
        Uri.parse('$baseUrl/payments/paymongo-link'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'billId': billId, 'amount': amount, 'type': type}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['checkoutUrl'];
      } else {
        debugPrint("❌ PayMongo URL Error: ${response.body}");
        return null;
      }
    } catch (e) {
      debugPrint("❌ Network Error getPayMongoUrl: $e");
      return null;
    }
  }

  /// GENERATE BILL (Admin Create)
  /// ✅ FIXED: Updated path to '/create-bill' to match backend routes
  static Future<bool> generateBill(Map<String, dynamic> billData) async {
    try {
      final token = await _getToken();
      final response = await http.post(
        Uri.parse('$baseUrl/payments/create-bill'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
        body: jsonEncode(billData),
      );
      return response.statusCode == 201 || response.statusCode == 200;
    } catch (e) {
      debugPrint("❌ generateBill Error: $e");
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
      debugPrint("Error fetching announcements: $e");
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
              'file',
              file.bytes!,
              filename: file.name,
            ),
          );
        } else if (file.path != null) {
          request.files.add(
            await http.MultipartFile.fromPath(
              'file',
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
      debugPrint("❌ API Error creating announcement: $e");
      return false;
    }
  }

  static Future<bool> updateAnnouncementStatus(
    String id,
    String status,
    bool? isPinned,
  ) async {
    try {
      final token = await _getToken();
      final response = await http.post(
        Uri.parse('$baseUrl/announcements/status/$id'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'status': status.toUpperCase(),
          'isPinned': isPinned ?? false,
        }),
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint("🌐 Connection Error updating status: $e");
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
      debugPrint("❌ API Error fetching users: $e");
      return [];
    }
  }

  static Future<Map<String, dynamic>> updateUserStatus(
    String userId,
    String status,
  ) async {
    try {
      final token = await _getToken();
      final response = await http.put(
        Uri.parse('$baseUrl/auth/update-status/$userId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'status': status.toLowerCase()}),
      );
      return jsonDecode(response.body);
    } catch (e) {
      return {'message': 'error'};
    }
  }

  // ✅ ADDED: Update User Profile (for Edit function)
  static Future<bool> updateUser(
    String userId,
    Map<String, dynamic> updatedData,
  ) async {
    try {
      final token = await _getToken();
      final response = await http.put(
        Uri.parse('$baseUrl/auth/update-profile/$userId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(updatedData),
      );

      if (response.statusCode == 200) {
        debugPrint("✅ User updated successfully");
        return true;
      } else {
        debugPrint("❌ Failed to update user: ${response.body}");
        return false;
      }
    } catch (e) {
      debugPrint("🌐 API Error updating user: $e");
      return false;
    }
  }

  static Future<Map<String, dynamic>> archiveUser(String userId) async {
    return await updateUserStatus(userId, 'archived');
  }

  static Future<void> logout() async {
    _token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    debugPrint("👋 Logged out. Token cleared.");
  }
}
