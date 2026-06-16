import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:uuid/uuid.dart';
import '../models/pothole_model.dart';
import 'api_service.dart';

class FirestoreService {
  static const String _potholes = 'potholes';
  static const String _users = 'users';
  static const String _adminStats = 'admin_stats';
  static const String _adminReqs = 'admin_requests';
  static const String _emailLogs = 'email_logs';

  static const double _earningsPerKm = 9.0;

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final ApiService _api = ApiService();
  final Uuid _uuid = const Uuid();

  String? get _uid => _auth.currentUser?.uid;

  Future<void> createUserProfile({
    required String name,
    required int age,
    required String email,
    required String phone,
    required String address,
  }) async {
    if (_uid == null) return;
    await _db.collection(_users).doc(_uid).set({
      'user_id': _uid,
      'name': name,
      'age': age,
      'email': email,
      'phone': phone,
      'address': address,
      'photo_url': '',
      'role': 'user',
      'request_status': 'none',
      'created_at': FieldValue.serverTimestamp(),
    });
  }

  Future<Map<String, dynamic>?> getUserProfile(String uid) async {
    final doc = await _db.collection(_users).doc(uid).get();
    return doc.exists ? doc.data() : null;
  }

  Future<String> getCurrentUserRole() async {
    try {
      final profile = await _api.getProfile();
      return profile['role'] ?? 'user';
    } catch (e) {
      // Fallback to direct Firestore
      if (_uid == null) return 'user';
      final doc = await _db.collection(_users).doc(_uid).get();
      return doc.exists ? (doc.data()?['role'] ?? 'user') : 'user';
    }
  }

  Future<void> submitAdminRequest({
    required String name,
    required String email,
    required String phone,
    required String address,
    String photoUrl = '',
  }) async {
    if (_uid == null) return;
    await _db.collection(_adminReqs).doc(_uid).set({
      'user_id': _uid,
      'name': name,
      'email': email,
      'phone': phone,
      'address': address,
      'photo_url': photoUrl,
      'status': 'pending',
      'created_at': FieldValue.serverTimestamp(),
    });
  }

  Stream<QuerySnapshot> getPendingAdminRequests() {
    return _db
        .collection(_adminReqs)
        .where('status', isEqualTo: 'pending')
        .snapshots();
  }

  Future<void> approveAdminRequest(String userId) async {
    final batch = _db.batch();
    batch.update(_db.collection(_adminReqs).doc(userId),
        {'status': 'approved', 'updated_at': FieldValue.serverTimestamp()});
    batch.update(_db.collection(_users).doc(userId), {
      'role': 'admin',
      'request_status': 'approved',
      'updated_at': FieldValue.serverTimestamp(),
    });
    batch.set(_db.collection(_adminStats).doc(userId), {
      'admin_id': userId,
      'total_distance': 0.0,
      'earnings': 0.0,
      'created_at': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  Future<void> rejectAdminRequest(String userId) async {
    final batch = _db.batch();
    batch.update(_db.collection(_adminReqs).doc(userId), {
      'status': 'rejected',
      'updated_at': FieldValue.serverTimestamp(),
    });
    batch.set(_db.collection(_users).doc(userId), {
      'request_status': 'rejected',
      'updated_at': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await batch.commit();
  }

  Future<String?> savePothole(PotholeDetection detection) async {
    final locationId = _buildLocationId(detection.id);
    final location = _buildLocationLabel(
      detection.latitude,
      detection.longitude,
    );
    try {
      // Use API to save pothole
      await _api.addPothole(
        latitude: detection.latitude,
        longitude: detection.longitude,
        area: detection.boundingBox.width * detection.boundingBox.height,
        confidence: detection.confidence,
        dangerLevel: detection.dangerLevel.name.toUpperCase(),
        locationId: locationId,
        location: location,
      );
      return detection.id;
    } catch (e) {
      // Fallback to direct Firestore
      try {
        final docRef = _db.collection(_potholes).doc(detection.id);
        await docRef.set({
          ...detection.toFirestore(),
          'location_id': locationId,
          'location': location,
          'detected_by': _uid,
          'status': 'active',
        });
        return detection.id;
      } catch (_) {
        return null;
      }
    }
  }

  Future<PotholeDetection?> createAndSave({
    required double latitude,
    required double longitude,
    required double confidence,
    required BoundingBox boundingBox,
  }) async {
    final dangerLevel = PotholeDetection.calculateDangerLevel(boundingBox);
    final detection = PotholeDetection(
      id: _uuid.v4(),
      latitude: latitude,
      longitude: longitude,
      dangerLevel: dangerLevel,
      confidence: confidence,
      timestamp: DateTime.now(),
      boundingBox: boundingBox,
    );
    final saved = await savePothole(detection);
    return saved != null ? detection : null;
  }

  Future<void> updatePotholeStatus(String potholeId, String status) async {
    try {
      if (status == 'resolved') {
        await _api.resolvePothole(potholeId);
      } else {
        // For other status updates, use direct Firestore for now
        await _db.collection(_potholes).doc(potholeId).update({
          'status': status,
          'updated_at': FieldValue.serverTimestamp(),
          'resolved_by': _uid,
        });
      }
    } catch (e) {
      // Fallback to direct Firestore
      await _db.collection(_potholes).doc(potholeId).update({
        'status': status,
        'updated_at': FieldValue.serverTimestamp(),
        'resolved_by': _uid,
      });
    }
  }

  Future<List<Map<String, dynamic>>> getNearbyPotholes(
      double lat, double lng) async {
    try {
      final nearby = await _api.getNearby(lat, lng);
      return nearby.map((p) => p as Map<String, dynamic>).toList();
    } catch (e) {
      // Fallback to direct Firestore
      const double radiusDeg = 0.0009;
      final snap = await _db
          .collection(_potholes)
          .where('status', isEqualTo: 'active')
          .where('latitude', isGreaterThanOrEqualTo: lat - radiusDeg)
          .where('latitude', isLessThanOrEqualTo: lat + radiusDeg)
          .get();

      return snap.docs.map((d) => {'id': d.id, ...d.data()}).where((p) {
        final dlat = (p['latitude'] as double) - lat;
        final dlng = (p['longitude'] as double) - lng;
        final dist = sqrt(dlat * dlat + dlng * dlng) * 111000;
        return dist <= 100;
      }).toList();
    }
  }

  Future<bool> checkWarning(double lat, double lng) async {
    try {
      return await _api.checkWarning(lat, lng);
    } catch (e) {
      // Fallback to direct Firestore
      final nearby = await getNearbyPotholes(lat, lng);
      return nearby.isNotEmpty;
    }
  }

  Future<void> updateDistance(double distanceKm) async {
    try {
      await _api.updateDistance(distanceKm);
    } catch (e) {
      // Fallback to direct Firestore
      if (_uid == null) return;
      final statsRef = _db.collection(_adminStats).doc(_uid);
      final doc = await statsRef.get();

      if (!doc.exists) {
        await statsRef.set({
          'admin_id': _uid,
          'total_distance': distanceKm,
          'earnings': distanceKm * _earningsPerKm,
          'created_at': FieldValue.serverTimestamp(),
        });
      } else {
        final current = doc.data()!;
        final newDist =
            (current['total_distance'] as double? ?? 0) + distanceKm;
        await statsRef.update({
          'total_distance': newDist,
          'earnings': newDist * _earningsPerKm,
          'updated_at': FieldValue.serverTimestamp(),
        });
      }
    }
  }

  double calculateDistance(double lat1, double lng1, double lat2, double lng2) {
    const r = 6371.0;
    final dLat = _toRad(lat2 - lat1);
    final dLng = _toRad(lng2 - lng1);
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRad(lat1)) * cos(_toRad(lat2)) * sin(dLng / 2) * sin(dLng / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return r * c;
  }

  double _toRad(double deg) => deg * pi / 180;

  String _buildLocationId(String potholeId) {
    final suffix = potholeId.replaceAll('-', '').toUpperCase();
    final shortId =
        suffix.length > 8 ? suffix.substring(suffix.length - 8) : suffix;
    return 'LOC-$shortId';
  }

  String _buildLocationLabel(double latitude, double longitude) {
    return '${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)}';
  }

  Stream<DocumentSnapshot> getAdminStats(String adminId) {
    return _db.collection(_adminStats).doc(adminId).snapshots();
  }

  Stream<List<PotholeDetection>> potholeStream() {
    return _db
        .collection(_potholes)
        .orderBy('timestamp', descending: true)
        .limit(100)
        .snapshots()
        .map((snap) => snap.docs.map(PotholeDetection.fromFirestore).toList());
  }

  Stream<List<Map<String, dynamic>>> livePotholes({
    required String role,
    String? viewerId,
    int limit = 200,
  }) {
    return _db
        .collection(_potholes)
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) {
      return snap.docs
          .map(_serialisePotholeDocument)
          .where((pothole) {
            final status = (pothole['status'] ?? 'active').toString();
            if (status != 'active') {
              return false;
            }

            if (role == 'admin' &&
                viewerId != null &&
                viewerId.isNotEmpty &&
                pothole['detected_by'] != viewerId) {
              return false;
            }

            return true;
          })
          .toList();
    });
  }

  Stream<Map<String, Map<String, dynamic>>> adminUsersByIdStream() {
    return _db
        .collection(_users)
        .where('role', isEqualTo: 'admin')
        .snapshots()
        .map((snap) {
      final admins = <String, Map<String, dynamic>>{};
      for (final doc in snap.docs) {
        final data = Map<String, dynamic>.from(doc.data());
        final adminId = (data['user_id'] ?? doc.id).toString();
        if (adminId.isEmpty) {
          continue;
        }
        admins[adminId] = data;
      }
      return admins;
    });
  }

  Stream<Map<String, Map<String, dynamic>>> adminStatsByIdStream() {
    return _db.collection(_adminStats).snapshots().map((snap) {
      final statsById = <String, Map<String, dynamic>>{};
      for (final doc in snap.docs) {
        final data = Map<String, dynamic>.from(doc.data());
        final adminId = (data['admin_id'] ?? doc.id).toString();
        if (adminId.isEmpty) {
          continue;
        }
        statsById[adminId] = data;
      }
      return statsById;
    });
  }

  Future<List<PotholeDetection>> getRecentDetections({int limit = 50}) async {
    try {
      final snap = await _db
          .collection(_potholes)
          .orderBy('timestamp', descending: true)
          .limit(limit)
          .get();
      return snap.docs.map(PotholeDetection.fromFirestore).toList();
    } catch (_) {
      return [];
    }
  }

  Future<Map<String, int>> getStats() async {
    final all = await getRecentDetections(limit: 500);
    return {
      'total': all.length,
      'high': all.where((d) => d.dangerLevel == DangerLevel.high).length,
      'medium': all.where((d) => d.dangerLevel == DangerLevel.medium).length,
      'low': all.where((d) => d.dangerLevel == DangerLevel.low).length,
    };
  }

  Future<void> logEmail({
    required String potholeId,
    required String sentTo,
    required String status,
  }) async {
    await _db.collection(_emailLogs).add({
      'pothole_id': potholeId,
      'sent_to': sentTo,
      'sent_by': _uid,
      'status': status,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  Stream<QuerySnapshot> getAllUsers() {
    return _db.collection(_users).snapshots();
  }

  Map<String, dynamic> _serialisePotholeDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = Map<String, dynamic>.from(doc.data());
    final timestamp = data['timestamp'];

    if (timestamp is Timestamp) {
      data['timestamp'] = timestamp.toDate().toIso8601String();
    }

    final latitude = _asDouble(data['latitude']);
    final longitude = _asDouble(data['longitude']);

    data['id'] = doc.id;
    data['latitude'] = latitude;
    data['longitude'] = longitude;
    data['confidence'] = _asDouble(data['confidence']);
    data['area'] = _asDouble(data['area']);
    data['location_id'] = (data['location_id'] ?? _buildLocationId(doc.id))
        .toString();
    data['location'] = (data['location'] ??
            _buildLocationLabel(latitude, longitude))
        .toString();

    return data;
  }

  double _asDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }
    if (value is String) {
      return double.tryParse(value) ?? 0.0;
    }
    return 0.0;
  }
}
