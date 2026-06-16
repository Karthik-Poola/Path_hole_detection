import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/api_service.dart';

class AdminLocationsScreen extends StatefulWidget {
  const AdminLocationsScreen({super.key});

  @override
  State<AdminLocationsScreen> createState() => _AdminLocationsScreenState();
}

class _AdminLocationsScreenState extends State<AdminLocationsScreen> {
  final _api = ApiService();
  final _firestore = FirebaseFirestore.instance;
  List<dynamic> _potholes = [];

  @override
  void initState() {
    super.initState();
    _loadPotholes();
  }

  Future<void> _loadPotholes() async {
    try {
      final potholes = await _api.getPotholes();
      if (!mounted) return;
      setState(() {
        _potholes = potholes;
      });
    } catch (e) {
      print('Error loading potholes: $e');
    }
  }

  List<Map<String, dynamic>> _getAdminPotholes(String adminId) {
    return _potholes
        .where((p) => (p as Map<String, dynamic>)['detected_by'] == adminId)
        .cast<Map<String, dynamic>>()
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0C1726),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F2438),
        title: const Text('Admin Coverage Areas',
            style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold)),
        elevation: 0,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestore.collection('admins').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFFFF4444)),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Error: ${snapshot.error}',
                  style: const TextStyle(color: Color(0xFF8899AA))),
            );
          }

          final admins = snapshot.data?.docs ?? [];

          if (admins.isEmpty) {
            return const Center(
              child: Text('No admins found',
                  style: TextStyle(color: Color(0xFF8899AA))),
            );
          }

          return RefreshIndicator(
            onRefresh: _loadPotholes,
            color: const Color(0xFFFF4444),
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: admins.length,
              itemBuilder: (context, index) {
                final admin = admins[index].data() as Map<String, dynamic>;
                final adminId = admins[index].id;
                final adminPotholes = _getAdminPotholes(adminId);
                return _AdminLocationCard(
                  admin: admin,
                  adminId: adminId,
                  potholes: adminPotholes,
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _AdminLocationCard extends StatefulWidget {
  final Map<String, dynamic> admin;
  final String adminId;
  final List<Map<String, dynamic>> potholes;

  const _AdminLocationCard({
    required this.admin,
    required this.adminId,
    required this.potholes,
  });

  @override
  State<_AdminLocationCard> createState() => _AdminLocationCardState();
}

class _AdminLocationCardState extends State<_AdminLocationCard> {
  bool _expanded = false;

  String _getConfidenceColor(String label) {
    switch (label.toUpperCase()) {
      case 'H':
        return '0xFF00FF88';
      case 'M':
        return '0xFFFFB347';
      case 'L':
        return '0xFFFF6B6B';
      default:
        return '0xFF8899AA';
    }
  }

  @override
  Widget build(BuildContext context) {
    final adminId = widget.admin['user_id'] ?? '';
    final adminName = widget.admin['name'] ?? 'Unknown Admin';
    final adminEmail = widget.admin['email'] ?? 'No email';
    final adminPhone = widget.admin['phone'] ?? 'No phone';
    final totalPotholes = widget.potholes.length;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF071428),
        border: Border.all(color: const Color(0xFF1A3A6E)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          // Admin Header
          GestureDetector(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF0A2550),
                borderRadius: _expanded
                    ? const BorderRadius.only(
                        topLeft: Radius.circular(16),
                        topRight: Radius.circular(16))
                    : BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: const Color(0xFF4A9EFF).withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.admin_panel_settings_rounded,
                      color: const Color(0xFF4A9EFF),
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(adminName,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold)),
                        Text(adminEmail,
                            style: const TextStyle(
                                color: Color(0xFF8899AA), fontSize: 12)),
                        const SizedBox(height: 4),
                        Text(adminPhone,
                            style: const TextStyle(
                                color: Color(0xFF6C8099), fontSize: 11)),
                      ],
                    ),
                  ),
                  Icon(
                    _expanded
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    color: const Color(0xFF4A9EFF),
                    size: 24,
                  ),
                ],
              ),
            ),
          ),

          // Summary when collapsed
          if (!_expanded)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Icon(Icons.location_on_rounded,
                      color: const Color(0xFF4A9EFF), size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '$totalPotholes potholes detected',
                      style: const TextStyle(
                          color: Color(0xFF8899AA), fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),

          // Expanded Details
          if (_expanded)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Detected Potholes Section
                  const Text('Detected Potholes',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  if (widget.potholes.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0A1520),
                        border: Border.all(
                            color:
                                const Color(0xFF1A3A6E).withValues(alpha: 0.5)),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text('No potholes detected',
                          style: TextStyle(
                              color: Color(0xFF6C8099), fontSize: 12)),
                    )
                  else
                    ...widget.potholes.map((pothole) {
                      final confidence =
                          (pothole['confidence'] as num).toDouble();
                      final confidenceLabel =
                          pothole['confidence_label'] ?? 'L';
                      final area = (pothole['area'] as num).toDouble();
                      final status = pothole['status'] ?? 'active';
                      final location = pothole['location_id'] ?? 'Unknown';
                      final color = _getConfidenceColor(confidenceLabel);

                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0A1520),
                          border: Border.all(
                              color: const Color(0xFF1A3A6E)
                                  .withValues(alpha: 0.5)),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(location,
                                      style: const TextStyle(
                                          color: Color(0xFF4A9EFF),
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold)),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Color(int.parse(color))
                                        .withValues(alpha: 0.2),
                                    border: Border.all(
                                        color: Color(int.parse(color))
                                            .withValues(alpha: 0.5)),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(confidenceLabel,
                                      style: TextStyle(
                                          color: Color(int.parse(color)),
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold)),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Icon(Icons.warning_rounded,
                                    color: pothole['danger_level'] == 'HIGH'
                                        ? const Color(0xFFFF6B6B)
                                        : pothole['danger_level'] == 'MEDIUM'
                                            ? const Color(0xFFFFB347)
                                            : const Color(0xFF00FF88),
                                    size: 14),
                                const SizedBox(width: 4),
                                Text(pothole['danger_level'] ?? 'UNKNOWN',
                                    style: TextStyle(
                                        color: pothole['danger_level'] == 'HIGH'
                                            ? const Color(0xFFFF6B6B)
                                            : pothole['danger_level'] ==
                                                    'MEDIUM'
                                                ? const Color(0xFFFFB347)
                                                : const Color(0xFF00FF88),
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold)),
                                const SizedBox(width: 12),
                                Icon(Icons.check_circle_rounded,
                                    color: status == 'resolved'
                                        ? const Color(0xFF00FF88)
                                        : const Color(0xFFFF6B6B),
                                    size: 14),
                                const SizedBox(width: 4),
                                Text(status.toUpperCase(),
                                    style: TextStyle(
                                        color: status == 'resolved'
                                            ? const Color(0xFF00FF88)
                                            : const Color(0xFFFF6B6B),
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold)),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Text('Area: ${area.toStringAsFixed(2)} m²',
                                    style: const TextStyle(
                                        color: Color(0xFF8899AA),
                                        fontSize: 10)),
                                const Spacer(),
                                Text(
                                    'Confidence: ${(confidence * 100).toStringAsFixed(0)}%',
                                    style: const TextStyle(
                                        color: Color(0xFF8899AA),
                                        fontSize: 10)),
                              ],
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
