import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/demo_account_preset.dart';

class DemoModeService {
  DemoModeService._();

  static const String _storageKey = 'demo_mode_state_v1';

  static bool _enabled = false;
  static bool _loaded = false;
  static String? _reason;
  static String? _currentUserId;

  static final ValueNotifier<String?> roleNotifier = ValueNotifier<String?>(
    null,
  );

  static final Map<String, Map<String, dynamic>> _users = {};
  static final List<Map<String, dynamic>> _adminRequests = [];
  static final List<Map<String, dynamic>> _potholes = [];
  static final Map<String, Map<String, dynamic>> _adminStats = {};

  static bool get isEnabled => _enabled;
  static String? get reason => _reason;
  static String? get currentUserId => _currentUserId;
  static String? get currentRole => roleNotifier.value;

  static Future<void> enable({String? reason}) async {
    if (_enabled) {
      return;
    }
    _enabled = true;
    _reason = reason;

    await _loadOrSeed();
    _syncRoleFromCurrentUser();
  }

  static Future<void> login(String email, String password) async {
    final normalizedEmail = email.trim().toLowerCase();
    final normalizedPassword = password.trim();

    final user = _users.values.cast<Map<String, dynamic>>().firstWhere(
          (candidate) =>
              (candidate['email'] ?? '').toString().toLowerCase() ==
                  normalizedEmail &&
              (candidate['password'] ?? '').toString() == normalizedPassword,
          orElse: () => throw Exception('invalid-credential'),
        );

    _currentUserId = user['user_id'] as String?;
    roleNotifier.value = user['role'] as String?;
    await _persist();
  }

  static Future<void> logout() async {
    _currentUserId = null;
    roleNotifier.value = null;
    await _persist();
  }

  static Future<void> register({
    required String name,
    required int age,
    required String email,
    required String phone,
    required String address,
    required String password,
    required String role,
    String photoUrl = '',
  }) async {
    final normalizedRole = _normalizeRole(role);
    final trimmedEmail = email.trim();
    final preset = _matchingPreset(normalizedRole, trimmedEmail);
    final presetUserId = preset != null ? _userIdForRole(normalizedRole) : null;
    final existingUserId = _existingUserIdForEmail(trimmedEmail);

    if (existingUserId != null && existingUserId != presetUserId) {
      throw Exception('email-already-in-use');
    }

    final userId = presetUserId ?? 'demo-$normalizedRole-${_users.length + 1}';

    _users[userId] = {
      'user_id': userId,
      'name': name,
      'age': age,
      'email': trimmedEmail,
      'phone': phone.trim(),
      'address': address.trim(),
      'photo_url': photoUrl,
      'role': normalizedRole,
      'password': password,
      'request_status': normalizedRole == 'user' ? 'none' : 'approved',
      'created_at': DateTime.now().toIso8601String(),
    };

    if (normalizedRole == 'admin') {
      _adminStats[userId] = {
        'admin_id': userId,
        'total_distance': 84.2,
        'earnings': 757.8,
        'created_at': DateTime.now().toIso8601String(),
      };
    }

    _currentUserId = userId;
    roleNotifier.value = normalizedRole;
    await _persist();
  }

  static Future<String> getCurrentUserRole() async {
    return currentRole ?? 'user';
  }

  static Future<Map<String, dynamic>?> getUserData() async {
    if (_currentUserId == null) {
      return null;
    }
    final user = _users[_currentUserId];
    if (user == null) {
      return null;
    }
    return _sanitizeUser(user);
  }

  static Future<void> submitAdminRequest() async {
    final user = _currentUser();
    if (user == null) {
      return;
    }

    final existingIndex = _adminRequests.indexWhere(
      (request) => request['user_id'] == user['user_id'],
    );

    final request = {
      'user_id': user['user_id'],
      'name': user['name'],
      'email': user['email'],
      'phone': user['phone'],
      'address': user['address'],
      'photo_url': user['photo_url'] ?? '',
      'status': 'pending',
      'created_at': DateTime.now().toIso8601String(),
    };

    if (existingIndex >= 0) {
      _adminRequests[existingIndex] = request;
    } else {
      _adminRequests.add(request);
    }

    user['request_status'] = 'pending';
    await _persist();
  }

  static Future<List<dynamic>> getPendingRequests() async {
    return _adminRequests
        .where((request) => request['status'] == 'pending')
        .map((request) => Map<String, dynamic>.from(request))
        .toList();
  }

  static Future<void> approveAdmin(String userId) async {
    final requestIndex = _adminRequests.indexWhere(
      (request) => request['user_id'] == userId,
    );
    if (requestIndex >= 0) {
      _adminRequests[requestIndex]['status'] = 'approved';
    }

    final user = _users[userId];
    if (user != null) {
      user['role'] = 'admin';
      user['request_status'] = 'approved';
      _adminStats[userId] = {
        'admin_id': userId,
        'total_distance': 42.5,
        'earnings': 382.5,
        'created_at': DateTime.now().toIso8601String(),
      };
      if (_currentUserId == userId) {
        roleNotifier.value = 'admin';
      }
    }
    await _persist();
  }

  static Future<void> rejectAdmin(String userId) async {
    final requestIndex = _adminRequests.indexWhere(
      (request) => request['user_id'] == userId,
    );
    if (requestIndex >= 0) {
      _adminRequests[requestIndex]['status'] = 'rejected';
    }

    final user = _users[userId];
    if (user != null) {
      user['request_status'] = 'rejected';
    }
    await _persist();
  }

  static Future<List<dynamic>> getAllUsers() async {
    return _users.values.map(_sanitizeUser).toList();
  }

  static Future<List<dynamic>> getAdmins() async {
    return _users.values
        .where((user) => user['role'] == 'admin')
        .map(_sanitizeUser)
        .toList();
  }

  static Future<List<dynamic>> getPotholes() async {
    return _potholes
        .map((pothole) => Map<String, dynamic>.from(pothole))
        .toList();
  }

  static Future<List<dynamic>> getNearby(double lat, double lng) async {
    return _potholes
        .where((pothole) {
          final dLat = ((pothole['latitude'] ?? 0.0) as num).toDouble() - lat;
          final dLng = ((pothole['longitude'] ?? 0.0) as num).toDouble() - lng;
          final distanceMeters =
              math.sqrt((dLat * dLat) + (dLng * dLng)) * 111000;
          return distanceMeters <= 100;
        })
        .map((pothole) => Map<String, dynamic>.from(pothole))
        .toList();
  }

  static Future<bool> checkWarning(double lat, double lng) async {
    final nearby = await getNearby(lat, lng);
    return nearby.isNotEmpty;
  }

  static Future<Map<String, dynamic>> getEarnings(String adminId) async {
    return Map<String, dynamic>.from(
      _adminStats[adminId] ??
          {
            'admin_id': adminId,
            'total_distance': 0.0,
            'earnings': 0.0,
          },
    );
  }

  static Future<Map<String, dynamic>> updateDistance(double km) async {
    final adminId = _currentUserId;
    if (adminId == null) {
      return {'total_distance': 0.0, 'earnings': 0.0};
    }

    final stats = _adminStats.putIfAbsent(adminId, () {
      return {
        'admin_id': adminId,
        'total_distance': 0.0,
        'earnings': 0.0,
      };
    });

    final nextDistance =
        ((stats['total_distance'] ?? 0.0) as num).toDouble() + km;
    stats['total_distance'] = nextDistance;
    stats['earnings'] = nextDistance * 9.0;

    await _persist();
    return Map<String, dynamic>.from(stats);
  }

  static Future<Map<String, dynamic>> getProfile() async {
    return (await getUserData()) ?? <String, dynamic>{};
  }

  static Map<String, dynamic>? _currentUser() {
    if (_currentUserId == null) {
      return null;
    }
    return _users[_currentUserId];
  }

  static Map<String, dynamic> _sanitizeUser(Map<String, dynamic> user) {
    final copy = Map<String, dynamic>.from(user);
    copy.remove('password');
    return copy;
  }

  static Future<void> _loadOrSeed() async {
    if (_loaded) {
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);

    if (raw != null && raw.isNotEmpty) {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      _restoreState(decoded);
    } else {
      _seedDefaults();
      await _persist(prefs: prefs);
    }

    _ensureSeedData();
    _loaded = true;
  }

  static void _restoreState(Map<String, dynamic> data) {
    _users
      ..clear()
      ..addAll(
        ((data['users'] as Map<String, dynamic>? ?? <String, dynamic>{}).map(
          (key, value) => MapEntry(
            key,
            Map<String, dynamic>.from(value as Map),
          ),
        )),
      );

    _adminRequests
      ..clear()
      ..addAll(
        (data['admin_requests'] as List<dynamic>? ?? <dynamic>[])
            .map((item) => Map<String, dynamic>.from(item as Map)),
      );

    _potholes
      ..clear()
      ..addAll(
        (data['potholes'] as List<dynamic>? ?? <dynamic>[])
            .map((item) => Map<String, dynamic>.from(item as Map)),
      );

    _adminStats
      ..clear()
      ..addAll(
        ((data['admin_stats'] as Map<String, dynamic>? ?? <String, dynamic>{})
            .map(
          (key, value) => MapEntry(
            key,
            Map<String, dynamic>.from(value as Map),
          ),
        )),
      );

    _currentUserId = data['current_user_id'] as String?;
  }

  static void _seedDefaults() {
    _users.clear();
    _adminRequests.clear();
    _potholes.clear();
    _adminStats.clear();
    _currentUserId = null;

    _seedUsers();
    _seedAdminRequests();
    _seedPotholes();
  }

  static void _ensureSeedData() {
    for (final preset in demoAccountPresets) {
      final userId = _userIdForRole(preset.role);
      _users.putIfAbsent(userId, () {
        return {
          'user_id': userId,
          'name': preset.name,
          'age': preset.age,
          'email': preset.email,
          'phone': preset.phone,
          'address': preset.address,
          'photo_url': '',
          'role': preset.role,
          'password': preset.password,
          'request_status': preset.role == 'user' ? 'none' : 'approved',
          'created_at': '2026-03-25T00:00:00.000Z',
        };
      });
    }

    _adminStats.putIfAbsent(_userIdForRole('admin'), () {
      return {
        'admin_id': _userIdForRole('admin'),
        'total_distance': 128.4,
        'earnings': 1155.6,
        'created_at': '2026-03-25T00:00:00.000Z',
      };
    });

    if (!_users.containsKey('demo-request-001')) {
      _seedAdminRequests();
    }

    if (_potholes.isEmpty) {
      _seedPotholes();
    }
  }

  static Future<void> _persist({SharedPreferences? prefs}) async {
    if (!_enabled) {
      return;
    }

    final storage = prefs ?? await SharedPreferences.getInstance();
    await storage.setString(
      _storageKey,
      jsonEncode({
        'current_user_id': _currentUserId,
        'users': _users,
        'admin_requests': _adminRequests,
        'potholes': _potholes,
        'admin_stats': _adminStats,
      }),
    );
  }

  static void _syncRoleFromCurrentUser() {
    final user = _currentUser();
    roleNotifier.value = user?['role'] as String?;
  }

  static void _seedUsers() {
    for (final preset in demoAccountPresets) {
      final userId = _userIdForRole(preset.role);
      _users[userId] = {
        'user_id': userId,
        'name': preset.name,
        'age': preset.age,
        'email': preset.email,
        'phone': preset.phone,
        'address': preset.address,
        'photo_url': '',
        'role': preset.role,
        'password': preset.password,
        'request_status': preset.role == 'user' ? 'none' : 'approved',
        'created_at': '2026-03-25T00:00:00.000Z',
      };
    }

    _adminStats[_userIdForRole('admin')] = {
      'admin_id': _userIdForRole('admin'),
      'total_distance': 128.4,
      'earnings': 1155.6,
      'created_at': '2026-03-25T00:00:00.000Z',
    };
  }

  static void _seedAdminRequests() {
    const reviewerId = 'demo-request-001';
    _users[reviewerId] = {
      'user_id': reviewerId,
      'name': 'Road Inspector',
      'age': 31,
      'email': 'review.pending@potholeguard.app',
      'phone': '9876512345',
      'address': 'Ring Road, Mysuru',
      'photo_url': '',
      'role': 'user',
      'password': 'Demo@123',
      'request_status': 'pending',
      'created_at': '2026-03-24T10:15:00.000Z',
    };

    _adminRequests.add({
      'user_id': reviewerId,
      'name': 'Road Inspector',
      'email': 'review.pending@potholeguard.app',
      'phone': '9876512345',
      'address': 'Ring Road, Mysuru',
      'photo_url': '',
      'status': 'pending',
      'created_at': '2026-03-24T10:30:00.000Z',
    });
  }

  static void _seedPotholes() {
    _potholes.addAll([
      {
        'id': 'demo-pothole-001',
        'latitude': 17.3850,
        'longitude': 78.4867,
        'area': 2250.0,
        'confidence': 0.94,
        'danger_level': 'HIGH',
        'location_id': 'LOC-7A21C4F1',
        'location': 'Lakdikapul Junction, Hyderabad',
        'status': 'active',
        'timestamp': '2026-03-25T07:10:00.000Z',
        'detected_by': _userIdForRole('admin'),
      },
      {
        'id': 'demo-pothole-002',
        'latitude': 17.3898,
        'longitude': 78.4932,
        'area': 1480.0,
        'confidence': 0.88,
        'danger_level': 'MEDIUM',
        'location_id': 'LOC-19BC54D2',
        'location': 'Tank Bund Road, Hyderabad',
        'status': 'active',
        'timestamp': '2026-03-25T06:35:00.000Z',
        'detected_by': _userIdForRole('admin'),
      },
      {
        'id': 'demo-pothole-003',
        'latitude': 17.3724,
        'longitude': 78.4804,
        'area': 820.0,
        'confidence': 0.79,
        'danger_level': 'LOW',
        'location_id': 'LOC-4FD22AE8',
        'location': 'Masab Tank, Hyderabad',
        'status': 'resolved',
        'timestamp': '2026-03-24T17:20:00.000Z',
        'detected_by': _userIdForRole('admin'),
      },
    ]);
  }

  static DemoAccountPreset? _matchingPreset(String role, String email) {
    final normalizedRole = _normalizeRole(role);
    final normalizedEmail = email.trim().toLowerCase();

    for (final preset in demoAccountPresets) {
      if (preset.role == normalizedRole &&
          preset.email.toLowerCase() == normalizedEmail) {
        return preset;
      }
    }
    return null;
  }

  static String? _existingUserIdForEmail(String email) {
    final normalizedEmail = email.trim().toLowerCase();

    for (final entry in _users.entries) {
      final userEmail =
          (entry.value['email'] ?? '').toString().trim().toLowerCase();
      if (userEmail == normalizedEmail) {
        return entry.key;
      }
    }

    return null;
  }

  static String _normalizeRole(String role) {
    switch (role) {
      case 'admin':
      case 'owner':
        return role;
      default:
        return 'user';
    }
  }

  static String _userIdForRole(String role) =>
      'demo-${_normalizeRole(role)}-001';
}
