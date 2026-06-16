import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/api_service.dart';
import '../models/pothole_model.dart';

class AdminPotholesScreen extends StatefulWidget {
  const AdminPotholesScreen({super.key});

  @override
  State<AdminPotholesScreen> createState() => _AdminPotholesScreenState();
}

class _AdminPotholesScreenState extends State<AdminPotholesScreen> {
  final _api = ApiService();
  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  List<dynamic> _allPotholes = [];
  Map<String, dynamic> _adminsMap = {};
  bool _isLoading = true;
  String _filterStatus = 'all'; // all, active, resolved

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      // Load all admins
      final adminsSnapshot = await _firestore.collection('admins').get();
      final admins = <String, dynamic>{};
      for (var doc in adminsSnapshot.docs) {
        admins[doc.id] = doc.data();
      }

      // Load all potholes
      final potholes = await _api.getPotholes();

      if (!mounted) return;

      setState(() {
        _allPotholes = potholes;
        _adminsMap = admins;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading potholes: $e')),
        );
      }
    }
  }

  Map<String, List<Map<String, dynamic>>> _getPotheolesByAdmin() {
    final groupedByAdmin = <String, List<Map<String, dynamic>>>{};

    for (var pothole in _allPotholes) {
      final p = pothole as Map<String, dynamic>;
      final detectedBy = p['detected_by'] ?? 'unknown';
      final status = p['status'] ?? 'active';

      // Apply filter
      if (_filterStatus != 'all' && status != _filterStatus) {
        continue;
      }

      if (!groupedByAdmin.containsKey(detectedBy)) {
        groupedByAdmin[detectedBy] = [];
      }
      groupedByAdmin[detectedBy]!.add(p);
    }

    return groupedByAdmin;
  }

  String _getAdminName(String adminId) {
    if (_adminsMap.containsKey(adminId)) {
      return _adminsMap[adminId]['name'] ?? 'Unknown Admin';
    }
    return 'Unknown Admin';
  }

  String _getAdminEmail(String adminId) {
    if (_adminsMap.containsKey(adminId)) {
      return _adminsMap[adminId]['email'] ?? 'No email';
    }
    return 'No email';
  }

  Color _getDangerLevelColor(String? dangerLabel) {
    switch (dangerLabel?.toUpperCase()) {
      case 'H':
      case 'HIGH':
        return const Color(0xFFFF4444); // Red for high
      case 'M':
      case 'MEDIUM':
        return const Color(0xFFFFB347); // Orange for medium
      case 'L':
      case 'LOW':
        return const Color(0xFF00FF88); // Green for low
      default:
        return const Color(0xFF8899AA); // Gray for unknown
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF050D1A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF071428),
        elevation: 0,
        title: const Row(
          children: [
            Icon(Icons.location_on_rounded, color: Color(0xFFFFAA00), size: 20),
            SizedBox(width: 8),
            Text(
              'Detected Potholes',
              style: TextStyle(
                color: Color(0xFFFFAA00),
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        actions: [
          PopupMenuButton(
            color: const Color(0xFF071428),
            onSelected: (value) {
              setState(() => _filterStatus = value);
            },
            itemBuilder: (BuildContext context) => [
              PopupMenuItem(
                value: 'all',
                child: Row(
                  children: [
                    Icon(Icons.check_circle_outline,
                        color: const Color(0xFF8899AA), size: 18),
                    const SizedBox(width: 8),
                    const Text('All',
                        style: TextStyle(color: Color(0xFF8899AA))),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'active',
                child: Row(
                  children: [
                    Icon(Icons.brightness_1,
                        color: const Color(0xFFFF4444), size: 12),
                    const SizedBox(width: 8),
                    const Text('Active',
                        style: TextStyle(color: Color(0xFF8899AA))),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'resolved',
                child: Row(
                  children: [
                    Icon(Icons.check_circle,
                        color: const Color(0xFF00FF88), size: 18),
                    const SizedBox(width: 8),
                    const Text('Resolved',
                        style: TextStyle(color: Color(0xFF8899AA))),
                  ],
                ),
              ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: Color(0xFF4A6699)),
            onPressed: _loadData,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: Color(0xFFFFAA00),
              ),
            )
          : _buildPotholesList(),
    );
  }

  Widget _buildPotholesList() {
    final groupedPotholes = _getPotheolesByAdmin();

    if (groupedPotholes.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.location_off_rounded,
                size: 64, color: const Color(0xFF4A6699)),
            const SizedBox(height: 16),
            const Text(
              'No potholes detected',
              style: TextStyle(
                color: Color(0xFF8899AA),
                fontSize: 16,
              ),
            ),
            if (_filterStatus != 'all')
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'with status: $_filterStatus',
                  style: const TextStyle(
                    color: Color(0xFF6C8099),
                    fontSize: 12,
                  ),
                ),
              ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      color: const Color(0xFFFFAA00),
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: groupedPotholes.keys.length,
        itemBuilder: (context, index) {
          final adminId = groupedPotholes.keys.elementAt(index);
          final potholes = groupedPotholes[adminId]!;

          return _AdminPotholesCard(
            adminId: adminId,
            adminName: _getAdminName(adminId),
            adminEmail: _getAdminEmail(adminId),
            potholes: potholes,
            getDangerLevelColor: _getDangerLevelColor,
          );
        },
      ),
    );
  }
}

class _AdminPotholesCard extends StatefulWidget {
  final String adminId;
  final String adminName;
  final String adminEmail;
  final List<Map<String, dynamic>> potholes;
  final Color Function(String?) getDangerLevelColor;

  const _AdminPotholesCard({
    required this.adminId,
    required this.adminName,
    required this.adminEmail,
    required this.potholes,
    required this.getDangerLevelColor,
  });

  @override
  State<_AdminPotholesCard> createState() => _AdminPotholesCardState();
}

class _AdminPotholesCardState extends State<_AdminPotholesCard> {
  bool _isExpanded = false;

  String _formatDateTime(dynamic timestamp) {
    if (timestamp is Timestamp) {
      return _formatDate(timestamp.toDate());
    } else if (timestamp is String) {
      try {
        return _formatDate(DateTime.parse(timestamp));
      } catch (e) {
        return timestamp;
      }
    }
    return 'Unknown date';
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final dateOnly = DateTime(date.year, date.month, date.day);

    if (dateOnly == today) {
      return 'Today ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } else if (dateOnly == yesterday) {
      return 'Yesterday ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } else {
      return '${date.month}/${date.day}/${date.year}';
    }
  }

  int _getActiveCount() {
    return widget.potholes
        .where((p) => (p['status'] ?? 'active') == 'active')
        .length;
  }

  int _getResolvedCount() {
    return widget.potholes
        .where((p) => (p['status'] ?? 'active') == 'resolved')
        .length;
  }

  @override
  Widget build(BuildContext context) {
    final activeCount = _getActiveCount();
    final resolvedCount = _getResolvedCount();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF071428),
        border: Border.all(color: const Color(0xFF1A3A6E)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          // Admin Header
          GestureDetector(
            onTap: () => setState(() => _isExpanded = !_isExpanded),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF0A2550),
                borderRadius: _isExpanded
                    ? const BorderRadius.only(
                        topLeft: Radius.circular(12),
                        topRight: Radius.circular(12),
                      )
                    : BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: const Color(0xFF4A9EFF).withOpacity(0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.admin_panel_settings_rounded,
                      color: Color(0xFF4A9EFF),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.adminName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          widget.adminEmail,
                          style: const TextStyle(
                            color: Color(0xFF8899AA),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${widget.potholes.length}',
                        style: const TextStyle(
                          color: Color(0xFFFFAA00),
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Text(
                        'detected',
                        style: TextStyle(
                          color: Color(0xFF8899AA),
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    _isExpanded
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    color: const Color(0xFF4A9EFF),
                    size: 22,
                  ),
                ],
              ),
            ),
          ),

          // Summary when collapsed
          if (!_isExpanded)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: _SummaryChip(
                      label: 'Active',
                      count: activeCount,
                      color: const Color(0xFFFF4444),
                      icon: Icons.brightness_1,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _SummaryChip(
                      label: 'Resolved',
                      count: resolvedCount,
                      color: const Color(0xFF00FF88),
                      icon: Icons.check_circle_outline,
                    ),
                  ),
                ],
              ),
            ),

          // Expanded Details
          if (_isExpanded) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: _SummaryChip(
                      label: 'Active',
                      count: activeCount,
                      color: const Color(0xFFFF4444),
                      icon: Icons.brightness_1,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _SummaryChip(
                      label: 'Resolved',
                      count: resolvedCount,
                      color: const Color(0xFF00FF88),
                      icon: Icons.check_circle_outline,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Divider(
                color: const Color(0xFF1A3A6E).withOpacity(0.5),
                height: 1,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Detected Potholes',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: widget.potholes.length,
                    itemBuilder: (context, index) {
                      final pothole =
                          widget.potholes[index] as Map<String, dynamic>;
                      return _PotholeItem(
                        pothole: pothole,
                        index: index,
                        getDangerLevelColor: widget.getDangerLevelColor,
                        formatDateTime: _formatDateTime,
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PotholeItem extends StatelessWidget {
  final Map<String, dynamic> pothole;
  final int index;
  final Color Function(String?) getDangerLevelColor;
  final String Function(dynamic) formatDateTime;

  const _PotholeItem({
    required this.pothole,
    required this.index,
    required this.getDangerLevelColor,
    required this.formatDateTime,
  });

  @override
  Widget build(BuildContext context) {
    final dangerLabel = pothole['confidence_label'] ?? 'L';
    final confidence = pothole['confidence'] ?? 0.0;
    final status = pothole['status'] ?? 'active';
    final timestamp = pothole['timestamp'];
    final latitude = pothole['latitude'] ?? 0.0;
    final longitude = pothole['longitude'] ?? 0.0;
    final locationId = pothole['location_id'] ?? 'Unknown Location';

    final dangerColor = getDangerLevelColor(dangerLabel);
    final statusColor = status == 'resolved'
        ? const Color(0xFF00FF88)
        : const Color(0xFFFF4444);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF0A1520),
        border: Border.all(
          color: const Color(0xFF1A3A6E).withOpacity(0.5),
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Location and Status Row
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      locationId,
                      style: const TextStyle(
                        color: Color(0xFF4A9EFF),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '${latitude.toStringAsFixed(4)}, ${longitude.toStringAsFixed(4)}',
                      style: const TextStyle(
                        color: Color(0xFF6C8099),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              // Status Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.15),
                  border: Border.all(color: statusColor),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  status.toUpperCase(),
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Danger Level and Confidence Row
          Row(
            children: [
              // Danger Level Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: dangerColor.withOpacity(0.15),
                  border: Border.all(color: dangerColor),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Level: ${dangerLabel.toUpperCase()}',
                  style: TextStyle(
                    color: dangerColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Confidence
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF4A9EFF).withOpacity(0.15),
                  border: Border.all(color: const Color(0xFF4A9EFF)),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Conf: ${(confidence * 100).toStringAsFixed(1)}%',
                  style: const TextStyle(
                    color: Color(0xFF4A9EFF),
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Spacer(),
              // Time
              Text(
                formatDateTime(timestamp),
                style: const TextStyle(
                  color: Color(0xFF8899AA),
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  final IconData icon;

  const _SummaryChip({
    required this.label,
    required this.count,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 6),
          Text(
            '$count',
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}
