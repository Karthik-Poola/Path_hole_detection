import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'api_service.dart';
import 'demo_mode_service.dart';

class AuthService {
  final ApiService _api = ApiService();

  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  User? get currentUser => DemoModeService.isEnabled ? null : _auth.currentUser;
  String? get uid =>
      DemoModeService.isEnabled ? DemoModeService.currentUserId : _auth.currentUser?.uid;

  String _normalizeRole(String role) {
    switch (role) {
      case 'admin':
      case 'owner':
        return role;
      default:
        return 'user';
    }
  }

  Future<void> login(String email, String password) async {
    if (DemoModeService.isEnabled) {
      await DemoModeService.login(email, password);
      return;
    }

    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password.trim(),
    );
  }

  Future<void> register({
    required String name,
    required int age,
    required String email,
    required String phone,
    required String address,
    required String password,
    String role = 'user',
    String photoUrl = '',
  }) async {
    final normalizedRole = _normalizeRole(role);

    if (DemoModeService.isEnabled) {
      await DemoModeService.register(
        name: name,
        age: age,
        email: email,
        phone: phone,
        address: address,
        password: password,
        role: normalizedRole,
        photoUrl: photoUrl,
      );
      return;
    }

    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password.trim(),
    );
    await cred.user?.updateDisplayName(name);

    if (normalizedRole == 'user') {
      try {
        await _api.registerUser(
          name: name,
          age: age,
          email: email,
          phone: phone,
          address: address,
          password: password,
        );
      } catch (_) {
        // Keep registration resilient when the local API is unavailable.
      }
    }

    final batch = _db.batch();
    batch.set(
      _db.collection('users').doc(cred.user!.uid),
      {
        'user_id': cred.user!.uid,
        'name': name,
        'age': age,
        'email': email,
        'phone': phone,
        'address': address,
        'photo_url': photoUrl,
        'role': normalizedRole,
        'request_status': normalizedRole == 'user' ? 'none' : 'approved',
        'created_at': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );

    if (normalizedRole == 'admin') {
      batch.set(
        _db.collection('admin_stats').doc(cred.user!.uid),
        {
          'admin_id': cred.user!.uid,
          'total_distance': 0.0,
          'earnings': 0.0,
          'created_at': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    }

    await batch.commit();
  }

  Future<void> logout() {
    if (DemoModeService.isEnabled) {
      return DemoModeService.logout();
    }
    return _auth.signOut();
  }

  Future<String> getCurrentUserRole() async {
    if (DemoModeService.isEnabled) {
      return DemoModeService.getCurrentUserRole();
    }

    if (uid == null) {
      return 'user';
    }

    try {
      final profile = await _api.getProfile();
      return profile['role'] ?? 'user';
    } catch (_) {
      final doc = await _db.collection('users').doc(uid).get();
      return doc.exists ? (doc.data()?['role'] ?? 'user') : 'user';
    }
  }

  Future<Map<String, dynamic>?> getUserData() async {
    if (DemoModeService.isEnabled) {
      return DemoModeService.getUserData();
    }

    if (uid == null) {
      return null;
    }

    try {
      return await _api.getProfile();
    } catch (_) {
      final doc = await _db.collection('users').doc(uid).get();
      return doc.exists ? doc.data() : null;
    }
  }

  Future<void> submitAdminRequest() async {
    if (DemoModeService.isEnabled) {
      await DemoModeService.submitAdminRequest();
      return;
    }

    final data = await getUserData();
    if (data == null || uid == null) {
      return;
    }

    try {
      await _api.submitAdminRequest(
        name: data['name'],
        email: data['email'],
        phone: data['phone'],
        address: data['address'],
        photoUrl: data['photo_url'] ?? '',
      );
      await _db.collection('users').doc(uid).set({
        'request_status': 'pending',
        'updated_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {
      await _db.collection('admin_requests').doc(uid).set({
        ...data,
        'status': 'pending',
        'created_at': FieldValue.serverTimestamp(),
      });
      await _db.collection('users').doc(uid).update({
        'request_status': 'pending',
      });
    }
  }

  Future<void> approveAdmin(String userId) async {
    if (DemoModeService.isEnabled) {
      await DemoModeService.approveAdmin(userId);
      return;
    }

    try {
      await _api.approveAdmin(userId);
    } catch (_) {
      final batch = _db.batch();
      batch.update(_db.collection('admin_requests').doc(userId), {
        'status': 'approved',
      });
      batch.update(_db.collection('users').doc(userId), {
        'role': 'admin',
        'request_status': 'approved',
      });
      batch.set(_db.collection('admin_stats').doc(userId), {
        'admin_id': userId,
        'total_distance': 0.0,
        'earnings': 0.0,
        'created_at': FieldValue.serverTimestamp(),
      });
      await batch.commit();
    }
  }

  Future<List<dynamic>> getPendingRequests() async {
    if (DemoModeService.isEnabled) {
      return DemoModeService.getPendingRequests();
    }

    try {
      return await _api.getPendingRequests();
    } catch (_) {
      final snap = await _db
          .collection('admin_requests')
          .where('status', isEqualTo: 'pending')
          .get();
      return snap.docs.map((d) => d.data()).toList();
    }
  }

  Future<List<dynamic>> getAllUsers() async {
    if (DemoModeService.isEnabled) {
      return DemoModeService.getAllUsers();
    }

    try {
      return await _api.getAllUsers();
    } catch (_) {
      final snap = await _db.collection('users').get();
      return snap.docs.map((d) => d.data()).toList();
    }
  }

  Future<void> rejectAdmin(String userId) async {
    if (DemoModeService.isEnabled) {
      await DemoModeService.rejectAdmin(userId);
      return;
    }

    try {
      await _api.rejectAdmin(userId);
    } catch (_) {
      final batch = _db.batch();
      batch.update(_db.collection('admin_requests').doc(userId), {
        'status': 'rejected',
      });
      batch.set(_db.collection('users').doc(userId), {
        'request_status': 'rejected',
        'updated_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      await batch.commit();
    }
  }
}
