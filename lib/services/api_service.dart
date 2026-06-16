import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import 'demo_mode_service.dart';

class ApiService {
  static const String baseUrl = 'http://localhost:3000/api';

  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  Future<String?> _token() async {
    if (DemoModeService.isEnabled) {
      return null;
    }
    return _auth.currentUser?.getIdToken();
  }

  Future<Map<String, String>> _headers() async => {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${await _token()}',
      };

  Future<void> registerUser({
    required String name,
    required int age,
    required String email,
    required String phone,
    required String address,
    required String password,
  }) async {
    if (DemoModeService.isEnabled) {
      return;
    }

    final response = await http.post(
      Uri.parse('$baseUrl/auth/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'name': name,
        'age': age,
        'email': email,
        'phone': phone,
        'address': address,
        'password': password,
      }),
    );
    if (response.statusCode != 200) {
      throw Exception('Registration failed: ${response.body}');
    }
  }

  Future<Map<String, dynamic>> getProfile() async {
    if (DemoModeService.isEnabled) {
      return DemoModeService.getProfile();
    }

    final response = await http.get(
      Uri.parse('$baseUrl/auth/profile'),
      headers: await _headers(),
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to get profile: ${response.body}');
    }
    return jsonDecode(response.body);
  }

  Future<void> updateProfile({
    required String name,
    required int age,
    required String phone,
    required String address,
    String? photoUrl,
  }) async {
    if (DemoModeService.isEnabled) {
      return;
    }

    final response = await http.put(
      Uri.parse('$baseUrl/auth/profile'),
      headers: await _headers(),
      body: jsonEncode({
        'name': name,
        'age': age,
        'phone': phone,
        'address': address,
        'photo_url': photoUrl ?? '',
      }),
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to update profile: ${response.body}');
    }
  }

  Future<List<dynamic>> getPotholes() async {
    if (DemoModeService.isEnabled) {
      return DemoModeService.getPotholes();
    }

    final res = await http.get(
      Uri.parse('$baseUrl/potholes'),
      headers: await _headers(),
    );
    if (res.statusCode != 200) {
      throw Exception('Failed to get potholes: ${res.body}');
    }
    return jsonDecode(res.body);
  }

  Future<List<dynamic>> getNearby(double lat, double lng) async {
    if (DemoModeService.isEnabled) {
      return DemoModeService.getNearby(lat, lng);
    }

    final res = await http.get(
      Uri.parse('$baseUrl/potholes/nearby?lat=$lat&lng=$lng'),
      headers: await _headers(),
    );
    if (res.statusCode != 200) {
      throw Exception('Failed to get nearby potholes: ${res.body}');
    }
    return jsonDecode(res.body);
  }

  Future<void> addPothole({
    required double latitude,
    required double longitude,
    required double area,
    required double confidence,
    required String dangerLevel,
    String? locationId,
    String? location,
    String? imageUrl,
  }) async {
    if (DemoModeService.isEnabled) {
      return;
    }

    final response = await http.post(
      Uri.parse('$baseUrl/potholes'),
      headers: await _headers(),
      body: jsonEncode({
        'latitude': latitude,
        'longitude': longitude,
        'area': area,
        'confidence': confidence,
        'danger_level': dangerLevel,
        'location_id': locationId,
        'location': location,
        'image_url': imageUrl,
      }),
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to add pothole: ${response.body}');
    }
  }

  Future<void> resolvePothole(String id) async {
    if (DemoModeService.isEnabled) {
      return;
    }

    final response = await http.put(
      Uri.parse('$baseUrl/potholes/$id'),
      headers: await _headers(),
      body: jsonEncode({'status': 'resolved'}),
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to resolve pothole: ${response.body}');
    }
  }

  Future<bool> checkWarning(double lat, double lng) async {
    if (DemoModeService.isEnabled) {
      return DemoModeService.checkWarning(lat, lng);
    }

    final res = await http.post(
      Uri.parse('$baseUrl/warnings/check'),
      headers: await _headers(),
      body: jsonEncode({'latitude': lat, 'longitude': lng}),
    );
    if (res.statusCode != 200) {
      throw Exception('Failed to check warning: ${res.body}');
    }
    final data = jsonDecode(res.body);
    return data['warning'] ?? false;
  }

  Future<void> submitAdminRequest({
    required String name,
    required String email,
    required String phone,
    required String address,
    String? photoUrl,
  }) async {
    if (DemoModeService.isEnabled) {
      return DemoModeService.submitAdminRequest();
    }

    final response = await http.post(
      Uri.parse('$baseUrl/admin-requests'),
      headers: await _headers(),
      body: jsonEncode({
        'name': name,
        'email': email,
        'phone': phone,
        'address': address,
        'photo_url': photoUrl,
      }),
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to submit admin request: ${response.body}');
    }
  }

  Future<List<dynamic>> getPendingRequests() async {
    if (DemoModeService.isEnabled) {
      return DemoModeService.getPendingRequests();
    }

    final res = await http.get(
      Uri.parse('$baseUrl/admin-requests'),
      headers: await _headers(),
    );
    if (res.statusCode != 200) {
      throw Exception('Failed to get pending requests: ${res.body}');
    }
    return jsonDecode(res.body);
  }

  Future<void> approveAdmin(String userId) async {
    if (DemoModeService.isEnabled) {
      return DemoModeService.approveAdmin(userId);
    }

    final response = await http.put(
      Uri.parse('$baseUrl/admin-requests/$userId'),
      headers: await _headers(),
      body: jsonEncode({'status': 'approved'}),
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to approve admin: ${response.body}');
    }
  }

  Future<void> rejectAdmin(String userId) async {
    if (DemoModeService.isEnabled) {
      return DemoModeService.rejectAdmin(userId);
    }

    final response = await http.put(
      Uri.parse('$baseUrl/admin-requests/$userId'),
      headers: await _headers(),
      body: jsonEncode({'status': 'rejected'}),
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to reject admin: ${response.body}');
    }
  }

  Future<Map<String, dynamic>> updateDistance(double km) async {
    if (DemoModeService.isEnabled) {
      return DemoModeService.updateDistance(km);
    }

    final res = await http.post(
      Uri.parse('$baseUrl/stats/distance'),
      headers: await _headers(),
      body: jsonEncode({'distance_km': km}),
    );
    if (res.statusCode != 200) {
      throw Exception('Failed to update distance: ${res.body}');
    }
    return jsonDecode(res.body);
  }

  Future<Map<String, dynamic>> getEarnings(String adminId) async {
    if (DemoModeService.isEnabled) {
      return DemoModeService.getEarnings(adminId);
    }

    final res = await http.get(
      Uri.parse('$baseUrl/stats/$adminId/earnings'),
      headers: await _headers(),
    );
    if (res.statusCode != 200) {
      throw Exception('Failed to get earnings: ${res.body}');
    }
    return jsonDecode(res.body);
  }

  Future<void> sendEmailToRTO({
    required String potholeId,
    required String rtoEmail,
  }) async {
    if (DemoModeService.isEnabled) {
      return;
    }

    final response = await http.post(
      Uri.parse('$baseUrl/email/report'),
      headers: await _headers(),
      body: jsonEncode({
        'pothole_id': potholeId,
        'rto_email': rtoEmail,
      }),
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to send email: ${response.body}');
    }
  }

  Future<void> assignRole(String userId, String role) async {
    if (DemoModeService.isEnabled) {
      if (role == 'admin') {
        await DemoModeService.approveAdmin(userId);
      }
      return;
    }

    final response = await http.post(
      Uri.parse('$baseUrl/roles/assign'),
      headers: await _headers(),
      body: jsonEncode({'target_uid': userId, 'role': role}),
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to assign role: ${response.body}');
    }
  }

  Future<List<dynamic>> getAllUsers() async {
    if (DemoModeService.isEnabled) {
      return DemoModeService.getAllUsers();
    }

    final res = await http.get(
      Uri.parse('$baseUrl/roles/users'),
      headers: await _headers(),
    );
    if (res.statusCode != 200) {
      throw Exception('Failed to get users: ${res.body}');
    }
    return jsonDecode(res.body);
  }

  Future<List<dynamic>> getAdmins() async {
    if (DemoModeService.isEnabled) {
      return DemoModeService.getAdmins();
    }

    try {
      final users = await getAllUsers();
      return users
          .where((u) => (u as Map<String, dynamic>)['role'] == 'admin')
          .toList();
    } catch (e) {
      // Fallback to Firestore if API is unavailable
      try {
        final snapshot = await _db
            .collection('users')
            .where('role', isEqualTo: 'admin')
            .get();
        return snapshot.docs
            .map((doc) => {
                  ...doc.data(),
                  'user_id': doc.id,
                })
            .toList();
      } catch (firestoreError) {
        throw Exception(
            'Failed to get admins: $e, Firestore error: $firestoreError');
      }
    }
  }

  Future<Map<String, dynamic>> getAdminStats(String adminId) async {
    final res = await getEarnings(adminId);
    return res;
  }

  Future<void> payAdmin(String adminId, double amount) async {
    if (DemoModeService.isEnabled) {
      return;
    }

    final response = await http.post(
      Uri.parse('$baseUrl/stats/$adminId/pay'),
      headers: await _headers(),
      body: jsonEncode({'amount': amount}),
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to process payment: ${response.body}');
    }
  }
}
