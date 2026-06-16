import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../services/api_service.dart';
import '../services/auth_service.dart';

class TableScreen extends StatefulWidget {
  const TableScreen({super.key});

  @override
  State<TableScreen> createState() => _TableScreenState();
}

class _TableScreenState extends State<TableScreen> {
  final _api = ApiService();
  final _auth = AuthService();
  final List<String> _filters = const ['ALL', 'HIGH', 'MEDIUM', 'LOW'];

  String _filter = 'ALL';
  String _role = 'user';
  String? _viewerId;
  List<Map<String, dynamic>> _potholes = [];
  final Map<String, Map<String, dynamic>> _adminsById = {};
  final Map<String, Map<String, dynamic>> _adminStatsById = {};
  bool _loading = true;

  bool get _canNotifyRto => _role == 'owner' || _role == 'admin';

  @override
  void initState() {
    super.initState();
    _refreshTableData();
  }

  Future<void> _refreshTableData() async {
    final userData = await _auth.getUserData();
    final role = (userData?['role'] ?? 'user').toString();
    final viewerId = (userData?['user_id'] ?? _auth.uid)?.toString();

    try {
      final potholesFuture = _api.getPotholes();
      final nextAdminsById = <String, Map<String, dynamic>>{};
      final nextAdminStatsById = <String, Map<String, dynamic>>{};

      if (role == 'owner') {
        final admins = await _api.getAdmins();
        for (final entry in admins) {
          final admin = Map<String, dynamic>.from(entry as Map);
          final adminId = (admin['user_id'] ?? '').toString();
          if (adminId.isEmpty) {
            continue;
          }
          nextAdminsById[adminId] = admin;
        }
      } else if (role == 'admin' && viewerId != null) {
        nextAdminsById[viewerId] = {
          ...?userData,
          'user_id': viewerId,
        };
      }

      final statEntries = await Future.wait(
        nextAdminsById.keys.map((adminId) async {
          try {
            final stats = await _api.getAdminStats(adminId);
            return MapEntry(adminId, stats);
          } catch (_) {
            return MapEntry(adminId, <String, dynamic>{});
          }
        }),
      );

      for (final entry in statEntries) {
        nextAdminStatsById[entry.key] = entry.value;
      }

      final potholes = await potholesFuture;
      if (!mounted) {
        return;
      }
      setState(() {
        _role = role;
        _viewerId = viewerId;
        _potholes = potholes.cast<Map<String, dynamic>>();
        _adminsById
          ..clear()
          ..addAll(nextAdminsById);
        _adminStatsById
          ..clear()
          ..addAll(nextAdminStatsById);
        _loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _role = role;
          _viewerId = viewerId;
          _loading = false;
        });
      }
    }
  }

  Color _dangerColor(String? level) {
    switch (level) {
      case 'HIGH':
        return const Color(0xFFFF785A);
      case 'MEDIUM':
        return const Color(0xFFFFB347);
      default:
        return const Color(0xFF5CE1A8);
    }
  }

  List<Map<String, dynamic>> get _filtered {
    final scoped = _role == 'admin' && _viewerId != null
        ? _potholes.where((p) => p['detected_by'] == _viewerId).toList()
        : _potholes;
    if (_filter == 'ALL') {
      return scoped;
    }
    return scoped.where((p) => p['danger_level'] == _filter).toList();
  }

  Map<String, dynamic> _statsFor(String? adminId) {
    if (adminId == null) {
      return const <String, dynamic>{};
    }
    return _adminStatsById[adminId] ?? const <String, dynamic>{};
  }

  double _statValue(Map<String, dynamic> stats, String key) {
    final value = stats[key];
    if (value is num) {
      return value.toDouble();
    }
    return 0.0;
  }

  double get _visibleDistance {
    if (_role == 'owner') {
      return _adminStatsById.values.fold(
        0.0,
        (sum, stats) => sum + _statValue(stats, 'total_distance'),
      );
    }
    return _statValue(_statsFor(_viewerId), 'total_distance');
  }

  double get _visibleEarnings {
    if (_role == 'owner') {
      return _adminStatsById.values.fold(
        0.0,
        (sum, stats) => sum + _statValue(stats, 'earnings'),
      );
    }
    return _statValue(_statsFor(_viewerId), 'earnings');
  }

  List<_AdminSectionData> get _ownerSections {
    if (_role != 'owner') {
      return const <_AdminSectionData>[];
    }

    final grouped = <String, List<Map<String, dynamic>>>{};
    for (final pothole in _filtered) {
      final adminId = (pothole['detected_by'] ?? 'unassigned').toString();
      grouped.putIfAbsent(adminId, () => []).add(pothole);
    }

    final adminIds = <String>{
      ..._adminsById.keys,
      ...grouped.keys,
    }.where((id) => id.isNotEmpty).toList()
      ..sort((left, right) {
        final leftName =
            (_adminsById[left]?['name'] ?? left).toString().toLowerCase();
        final rightName =
            (_adminsById[right]?['name'] ?? right).toString().toLowerCase();
        return leftName.compareTo(rightName);
      });

    return adminIds.map((adminId) {
      final potholes = List<Map<String, dynamic>>.from(grouped[adminId] ?? []);
      potholes.sort((left, right) => _timestampValue(right['timestamp'])
          .compareTo(_timestampValue(left['timestamp'])));

      final admin =
          _adminsById[adminId] ?? <String, dynamic>{'user_id': adminId};
      final stats = _statsFor(adminId);
      return _AdminSectionData(
        adminId: adminId,
        name: (admin['name'] ?? 'Admin').toString(),
        email: (admin['email'] ?? '').toString(),
        potholes: potholes,
        distanceKm: _statValue(stats, 'total_distance'),
        earnings: _statValue(stats, 'earnings'),
      );
    }).toList();
  }

  String _locationIdFor(Map<String, dynamic> pothole) {
    final explicit = pothole['location_id'];
    if (explicit is String && explicit.trim().isNotEmpty) {
      return explicit;
    }
    final id =
        (pothole['id'] ?? '').toString().replaceAll('-', '').toUpperCase();
    if (id.isEmpty) {
      return 'LOC-UNKNOWN';
    }
    final shortId = id.length > 8 ? id.substring(id.length - 8) : id;
    return 'LOC-$shortId';
  }

  String _locationLabelFor(Map<String, dynamic> pothole) {
    final explicit = pothole['location'];
    if (explicit is String && explicit.trim().isNotEmpty) {
      return explicit;
    }
    return '${(pothole['latitude'] ?? 0).toStringAsFixed(5)}, ${(pothole['longitude'] ?? 0).toStringAsFixed(5)}';
  }

  String _timeLabel(dynamic timestamp) {
    if (timestamp is String && timestamp.isNotEmpty) {
      try {
        return DateFormat('dd MMM, HH:mm').format(DateTime.parse(timestamp));
      } catch (_) {
        return timestamp;
      }
    }
    if (timestamp is Map && timestamp['_seconds'] != null) {
      final seconds = (timestamp['_seconds'] as num).toInt();
      return DateFormat('dd MMM, HH:mm')
          .format(DateTime.fromMillisecondsSinceEpoch(seconds * 1000));
    }
    return '--';
  }

  int _timestampValue(dynamic timestamp) {
    if (timestamp is String && timestamp.isNotEmpty) {
      return DateTime.tryParse(timestamp)?.millisecondsSinceEpoch ?? 0;
    }
    if (timestamp is Map && timestamp['_seconds'] != null) {
      final seconds = (timestamp['_seconds'] as num).toInt();
      return seconds * 1000;
    }
    return 0;
  }

  Future<void> _sendToRto(Map<String, dynamic> pothole) async {
    final potholeId = (pothole['id'] ?? '').toString();
    if (potholeId.isEmpty) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This pothole report is missing its ID.'),
          backgroundColor: Color(0xFFFF4444),
        ),
      );
      return;
    }

    final emailCtrl = TextEditingController(text: 'rto@transport.gov.in');
    final email = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: const Color(0xFF0C1726),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: const BorderSide(color: Color(0xFF223953)),
          ),
          title: const Text(
            'Send Report to RTO',
            style: TextStyle(color: Colors.white),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Enter the RTO email that should receive this pothole report.',
                style: TextStyle(
                  color: Color(0xFFA6B6C8),
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'rto@transport.gov.in',
                  hintStyle: const TextStyle(color: Color(0xFF6C8099)),
                  filled: true,
                  fillColor: const Color(0xFF091321),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFF223953)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFF223953)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFF53B7FF)),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text(
                'Cancel',
                style: TextStyle(color: Color(0xFF8899AA)),
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF53B7FF),
                foregroundColor: const Color(0xFF06101D),
              ),
              onPressed: () =>
                  Navigator.pop(dialogContext, emailCtrl.text.trim()),
              child: const Text(
                'Send',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        );
      },
    );
    emailCtrl.dispose();

    if (email == null || email.isEmpty) {
      return;
    }

    final isValidEmail = email.contains('@') && email.contains('.');
    if (!isValidEmail) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a valid RTO email address.'),
          backgroundColor: Color(0xFFFF4444),
        ),
      );
      return;
    }

    try {
      await _api.sendEmailToRTO(
        potholeId: potholeId,
        rtoEmail: email,
      );
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Report sent to $email'),
          backgroundColor: const Color(0xFF5CE1A8),
        ),
      );
    } catch (e) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to send report: $e'),
          backgroundColor: const Color(0xFFFF4444),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildSummaryHeader(),
        Expanded(
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(
                    color: Color(0xFF53B7FF),
                    strokeWidth: 2,
                  ),
                )
              : _buildPotholesList(),
        ),
      ],
    );
  }

  Widget _buildSummaryHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.04),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withOpacity(0.08)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Field reports',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _role == 'owner'
                  ? 'Review active potholes grouped by admin with distance-based payout totals.'
                  : 'Review your detections, confidence, and distance-based earnings.',
              style: const TextStyle(
                color: Color(0xFFA6B6C8),
                fontSize: 13,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: _filters.map((filter) {
                final selected = filter == _filter;
                final color = filter == 'HIGH'
                    ? const Color(0xFFFF785A)
                    : filter == 'MEDIUM'
                        ? const Color(0xFFFFB347)
                        : filter == 'LOW'
                            ? const Color(0xFF5CE1A8)
                            : const Color(0xFF53B7FF);
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: GestureDetector(
                      onTap: () => setState(() => _filter = filter),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: selected
                              ? color.withValues(alpha: 0.14)
                              : const Color(0xFF0D1725),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: selected ? color : const Color(0xFF223953),
                          ),
                        ),
                        child: Center(
                          child: Text(
                            filter,
                            style: TextStyle(
                              color: selected ? color : const Color(0xFF6C8099),
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _MetricPill(
                    label: 'Reports',
                    value: '${_filtered.length}',
                    accent: const Color(0xFF53B7FF),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MetricPill(
                    label: 'Distance',
                    value: '${_visibleDistance.toStringAsFixed(2)} km',
                    accent: const Color(0xFFFFB347),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MetricPill(
                    label: 'Earnings',
                    value: 'Rs ${_visibleEarnings.toStringAsFixed(0)}',
                    accent: const Color(0xFF5CE1A8),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPotholesList() {
    if (_role == 'owner' && _ownerSections.isNotEmpty) {
      return RefreshIndicator(
        onRefresh: _refreshTableData,
        color: const Color(0xFF53B7FF),
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
          itemCount: _ownerSections.length,
          itemBuilder: (_, index) {
            final section = _ownerSections[index];
            return _buildAdminSection(section);
          },
        ),
      );
    }

    if (_filtered.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inbox_rounded, color: Color(0xFF223953), size: 58),
            SizedBox(height: 12),
            Text(
              'No potholes match this filter yet.',
              style: TextStyle(color: Color(0xFFA6B6C8), fontSize: 14),
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _refreshTableData,
      color: const Color(0xFF53B7FF),
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
        itemCount: _filtered.length,
        itemBuilder: (_, index) {
          return _buildPotholeCard(_filtered[index], index: index);
        },
      ),
    );
  }

  Widget _buildAdminSection(_AdminSectionData section) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0C1726),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFF223953)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFF53B7FF).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.admin_panel_settings_rounded,
                  color: Color(0xFF53B7FF),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      section.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      section.email.isEmpty ? section.adminId : section.email,
                      style: const TextStyle(
                        color: Color(0xFFA6B6C8),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              _StatusChip(
                status: section.potholes.isEmpty
                    ? 'idle'
                    : '${section.potholes.length} reports',
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _MetricPill(
                  label: 'Distance',
                  value: '${section.distanceKm.toStringAsFixed(2)} km',
                  accent: const Color(0xFFFFB347),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricPill(
                  label: 'Earnings',
                  value: 'Rs ${section.earnings.toStringAsFixed(0)}',
                  accent: const Color(0xFF5CE1A8),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricPill(
                  label: 'Reports',
                  value: '${section.potholes.length}',
                  accent: const Color(0xFF53B7FF),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (section.potholes.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Text(
                'No potholes match the selected filter for this admin.',
                style: TextStyle(
                  color: Color(0xFFA6B6C8),
                  fontSize: 12,
                ),
              ),
            )
          else
            ...List.generate(section.potholes.length, (index) {
              return _buildPotholeCard(
                section.potholes[index],
                compact: true,
                index: index,
              );
            }),
        ],
      ),
    );
  }

  Widget _buildPotholeCard(
    Map<String, dynamic> pothole, {
    required int index,
    bool compact = false,
  }) {
    final color = _dangerColor(pothole['danger_level']);
    final time = _timeLabel(pothole['timestamp']);
    final locationId = _locationIdFor(pothole);
    final locationLabel = _locationLabelFor(pothole);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 280 + (index * 70)),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 16 * (1 - value)),
          child: child,
        ),
      ),
      child: Container(
        margin: EdgeInsets.only(bottom: compact ? 10 : 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF0F1B2C),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: color.withValues(alpha: 0.5)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.warning_rounded,
                    color: color,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${pothole['danger_level']} risk report',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        time,
                        style: const TextStyle(
                          color: Color(0xFFA6B6C8),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                _StatusChip(status: pothole['status'] ?? 'active'),
              ],
            ),
            const SizedBox(height: 14),
            _InfoRow(
              icon: Icons.pin_drop_rounded,
              label: 'Location ID: $locationId',
              valueColor: color,
            ),
            const SizedBox(height: 8),
            _InfoRow(
              icon: Icons.location_on_rounded,
              label: locationLabel,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _MetricPill(
                    label: 'Confidence',
                    value:
                        '${((pothole['confidence'] ?? 0) * 100).toStringAsFixed(0)}%',
                    accent: const Color(0xFF53B7FF),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MetricPill(
                    label: 'Severity',
                    value: '${pothole['danger_level']}',
                    accent: color,
                  ),
                ),
              ],
            ),
            if (_canNotifyRto) ...[
              const SizedBox(height: 14),
              GestureDetector(
                onTap: () => _sendToRto(pothole),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: color.withOpacity(0.45)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.mail_outline_rounded,
                        color: color,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'SEND TO RTO',
                        style: TextStyle(
                          color: color,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AdminSectionData {
  const _AdminSectionData({
    required this.adminId,
    required this.name,
    required this.email,
    required this.potholes,
    required this.distanceKm,
    required this.earnings,
  });

  final String adminId;
  final String name;
  final String email;
  final List<Map<String, dynamic>> potholes;
  final double distanceKm;
  final double earnings;
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final resolved = status == 'resolved';
    final color = resolved ? const Color(0xFF5CE1A8) : const Color(0xFFFFB347);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.1,
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    this.valueColor = const Color(0xFFA6B6C8),
  });

  final IconData icon;
  final String label;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF6C8099), size: 16),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: valueColor,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }
}

class _MetricPill extends StatelessWidget {
  const _MetricPill({
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF091321),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF6C8099),
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: accent,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
