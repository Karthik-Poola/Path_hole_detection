import 'dart:async';

import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import 'map_screen.dart';
import 'table_screen.dart';
import 'intro_screen.dart';
import 'admin_locations_screen.dart';

class OwnerHome extends StatefulWidget {
  const OwnerHome({super.key});
  @override
  State<OwnerHome> createState() => _OwnerHomeState();
}

class _OwnerHomeState extends State<OwnerHome> {
  int _tab = 0;
  int _adminsVersion = 0;

  void _handleAdminApproved() {
    setState(() {
      _adminsVersion++;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF050D1A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF071428),
        elevation: 0,
        title: const Row(children: [
          Icon(Icons.shield_rounded, color: Color(0xFFFF4444), size: 22),
          SizedBox(width: 8),
          Text('Owner Dashboard',
              style: TextStyle(
                  color: Color(0xFFFF4444),
                  fontSize: 16,
                  fontWeight: FontWeight.bold)),
        ]),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFFF4444).withOpacity(0.1),
              border:
                  Border.all(color: const Color(0xFFFF4444).withOpacity(0.3)),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text('OWNER',
                style: TextStyle(
                    color: Color(0xFFFF4444), fontSize: 10, letterSpacing: 1)),
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: Color(0xFF4A6699)),
            onPressed: () async {
              await AuthService().logout();
              if (mounted)
                Navigator.pushReplacement(context,
                    MaterialPageRoute(builder: (_) => const IntroScreen()));
            },
          ),
        ],
      ),
      body: IndexedStack(
        index: _tab,
        children: [
          _RequestsTab(onAdminApproved: _handleAdminApproved),
          _AdminsTab(key: ValueKey(_adminsVersion)),
          _PothelesTab(key: ValueKey(_adminsVersion)),
          const MapScreen(),
          const AdminLocationsScreen(),
          const TableScreen(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Color(0xFF071428),
          border: Border(top: BorderSide(color: Color(0xFF1A3A6E), width: 0.5)),
        ),
        child: BottomNavigationBar(
          currentIndex: _tab,
          onTap: (i) => setState(() => _tab = i),
          backgroundColor: Colors.transparent,
          elevation: 0,
          selectedItemColor: const Color(0xFFFF4444),
          unselectedItemColor: const Color(0xFF4A6699),
          type: BottomNavigationBarType.fixed,
          selectedLabelStyle: const TextStyle(fontSize: 8, letterSpacing: 0.5),
          unselectedLabelStyle: const TextStyle(fontSize: 8),
          items: const [
            BottomNavigationBarItem(
                icon: Icon(Icons.pending_actions_rounded), label: 'REQUESTS'),
            BottomNavigationBarItem(
                icon: Icon(Icons.people_rounded), label: 'ADMINS'),
            BottomNavigationBarItem(
                icon: Icon(Icons.warning_rounded), label: 'POTHOLES'),
            BottomNavigationBarItem(
                icon: Icon(Icons.map_rounded), label: 'MAP'),
            BottomNavigationBarItem(
                icon: Icon(Icons.location_on_rounded), label: 'LOCATIONS'),
            BottomNavigationBarItem(
                icon: Icon(Icons.table_chart_rounded), label: 'DATA'),
          ],
        ),
      ),
    );
  }
}

// ── Admin Requests Tab ────────────────────────────────
class _RequestsTab extends StatefulWidget {
  const _RequestsTab({required this.onAdminApproved});

  final VoidCallback onAdminApproved;

  @override
  State<_RequestsTab> createState() => _RequestsTabState();
}

class _RequestsTabState extends State<_RequestsTab> {
  final _auth = AuthService();
  List<dynamic> _requests = [];
  bool _loading = true;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _loadRequests();
    _refreshTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      _loadRequests(silent: true);
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadRequests({bool silent = false}) async {
    if (!silent && mounted) {
      setState(() => _loading = true);
    }
    try {
      final requests = await _auth.getPendingRequests();
      if (!mounted) {
        return;
      }
      setState(() {
        _requests = requests;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) {
        return;
      }
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(
          child: CircularProgressIndicator(color: Color(0xFFFF4444)));
    }
    if (_requests.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle_rounded,
                color: Color(0xFF00FF88), size: 56),
            SizedBox(height: 12),
            Text('No Pending Requests',
                style: TextStyle(color: Color(0xFF8899AA), fontSize: 16)),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _loadRequests,
      color: const Color(0xFFFF4444),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _requests.length,
        itemBuilder: (_, i) {
          final data = _requests[i] as Map<String, dynamic>;
          return _RequestCard(
            data: data,
            auth: _auth,
            onAction: _loadRequests,
            onApproved: widget.onAdminApproved,
          );
        },
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final AuthService auth;
  final Future<void> Function() onAction;
  final VoidCallback onApproved;
  const _RequestCard(
      {required this.data,
      required this.auth,
      required this.onAction,
      required this.onApproved});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF071428),
        border: Border.all(color: const Color(0xFF1A3A6E)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: const Color(0xFF0A2550),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: const Color(0xFFFFAA00).withValues(alpha: 0.3)),
              ),
              child: const Icon(Icons.person_rounded,
                  color: Color(0xFFFFAA00), size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(data['name'] ?? '',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.bold)),
                  Text(data['email'] ?? '',
                      style: const TextStyle(
                          color: Color(0xFF8899AA), fontSize: 12)),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFFFAA00).withValues(alpha: 0.1),
                border: Border.all(
                    color: const Color(0xFFFFAA00).withValues(alpha: 0.4)),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text('PENDING',
                  style: TextStyle(
                      color: Color(0xFFFFAA00), fontSize: 9, letterSpacing: 1)),
            ),
          ]),
          const SizedBox(height: 12),
          _info(Icons.phone_outlined, data['phone'] ?? ''),
          const SizedBox(height: 4),
          _info(Icons.location_on_outlined, data['address'] ?? ''),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: GestureDetector(
                onTap: () async {
                  try {
                    await auth.rejectAdmin(data['user_id']);
                    await onAction();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('Request rejected'),
                        backgroundColor: Color(0xFFFF4444),
                      ));
                    }
                  } catch (error) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Could not reject request: $error'),
                          backgroundColor: const Color(0xFFFF4444),
                        ),
                      );
                    }
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    border: Border.all(
                        color: const Color(0xFFFF4444).withValues(alpha: 0.5)),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Center(
                      child: Text('REJECT',
                          style: TextStyle(
                              color: Color(0xFFFF4444),
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1))),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GestureDetector(
                onTap: () async {
                  try {
                    await auth.approveAdmin(data['user_id']);
                    await onAction();
                    onApproved();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('Admin approved!'),
                        backgroundColor: Color(0xFF00FF88),
                      ));
                    }
                  } catch (error) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Could not approve admin: $error'),
                          backgroundColor: const Color(0xFFFF4444),
                        ),
                      );
                    }
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00FF88).withValues(alpha: 0.1),
                    border: Border.all(
                        color: const Color(0xFF00FF88).withValues(alpha: 0.5)),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Center(
                      child: Text('APPROVE',
                          style: TextStyle(
                              color: Color(0xFF00FF88),
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1))),
                ),
              ),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _info(IconData icon, String text) {
    return Row(children: [
      Icon(icon, color: const Color(0xFF4A6699), size: 14),
      const SizedBox(width: 6),
      Expanded(
          child: Text(text,
              style: const TextStyle(color: Color(0xFF8899AA), fontSize: 12))),
    ]);
  }
}

// ── Admins Monitoring Tab ─────────────────────────────
class _AdminsTab extends StatefulWidget {
  const _AdminsTab({super.key});

  @override
  State<_AdminsTab> createState() => _AdminsTabState();
}

class _AdminsTabState extends State<_AdminsTab> {
  final _api = ApiService();
  List<dynamic> _admins = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadAdmins();
  }

  Future<void> _loadAdmins() async {
    try {
      final admins = await _api.getAdmins();
      if (!mounted) {
        return;
      }
      setState(() {
        _admins = admins;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) {
        return;
      }
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(
          child: CircularProgressIndicator(color: Color(0xFFFF4444)));
    }
    if (_admins.isEmpty) {
      return const Center(
        child:
            Text('No admins yet', style: TextStyle(color: Color(0xFF8899AA))),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadAdmins,
      color: const Color(0xFFFF4444),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _admins.length,
        itemBuilder: (_, i) {
          final d = _admins[i] as Map<String, dynamic>;
          return _AdminCard(data: d);
        },
      ),
    );
  }
}

class _AdminCard extends StatefulWidget {
  final Map<String, dynamic> data;
  const _AdminCard({required this.data});

  @override
  State<_AdminCard> createState() => _AdminCardState();
}

class _AdminCardState extends State<_AdminCard> {
  final api = ApiService();

  Future<void> _showPaymentDialog(BuildContext context, double balance) async {
    final TextEditingController amountController = TextEditingController();

    await showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF071428),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Pay Admin',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Available Balance: ₹${balance.toStringAsFixed(0)}',
                style: const TextStyle(color: Color(0xFF00FF88), fontSize: 14),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: amountController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Enter amount',
                  hintStyle: const TextStyle(color: Color(0xFF4A6699)),
                  enabledBorder: OutlineInputBorder(
                    borderSide: const BorderSide(color: Color(0xFF1A3A6E)),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: const BorderSide(color: Color(0xFF4A9EFF)),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('CANCEL',
                  style: TextStyle(color: Color(0xFF4A6699))),
            ),
            TextButton(
              onPressed: () async {
                final amount = double.tryParse(amountController.text);
                if (amount == null || amount <= 0) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Please enter a valid amount'),
                        backgroundColor: Color(0xFFFF4444),
                      ),
                    );
                  }
                  return;
                }
                if (amount > balance) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Amount exceeds available balance'),
                        backgroundColor: Color(0xFFFF4444),
                      ),
                    );
                  }
                  return;
                }
                try {
                  await api.payAdmin(widget.data['user_id'], amount);
                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                            'Payment of ₹${amount.toStringAsFixed(0)} processed'),
                        backgroundColor: const Color(0xFF00FF88),
                      ),
                    );
                    setState(() {});
                  }
                } catch (error) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Payment failed: $error'),
                        backgroundColor: const Color(0xFFFF4444),
                      ),
                    );
                  }
                }
              },
              child: const Text('PAY',
                  style: TextStyle(
                      color: Color(0xFF00FF88), fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: api.getAdminStats(widget.data['user_id'] ?? ''),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF071428),
              border: Border.all(color: const Color(0xFF1A3A6E)),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Center(
                child: CircularProgressIndicator(
              color: Color(0xFFFF4444),
            )),
          );
        }

        final stats = snapshot.data ?? {};
        final dist = (stats['total_distance'] ?? 0.0).toDouble();
        final earn = (stats['earnings'] ?? 0.0).toDouble();
        final paid = (stats['paid'] ?? 0.0).toDouble();
        final balance = earn - paid;

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF071428),
            border: Border.all(color: const Color(0xFF1A3A6E)),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Admin Header
              Row(children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0A2550),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: const Color(0xFF4A9EFF).withValues(alpha: 0.3)),
                  ),
                  child: const Icon(Icons.admin_panel_settings_rounded,
                      color: Color(0xFF4A9EFF), size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.data['name'] ?? '',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.bold)),
                      Text(widget.data['email'] ?? '',
                          style: const TextStyle(
                              color: Color(0xFF8899AA), fontSize: 11)),
                    ],
                  ),
                ),
              ]),
              const SizedBox(height: 12),

              // Travel Stats Row
              Row(children: [
                _stat('${dist.toStringAsFixed(2)} km', 'Distance',
                    const Color(0xFF4A9EFF)),
                const SizedBox(width: 10),
                _stat('₹${earn.toStringAsFixed(0)}', 'Total Earnings',
                    const Color(0xFF00FF88)),
              ]),
              const SizedBox(height: 10),

              // Payment Stats Row
              Row(children: [
                _stat('₹${paid.toStringAsFixed(0)}', 'Amount Paid',
                    const Color(0xFFFFAA00)),
                const SizedBox(width: 10),
                _stat(
                    '₹${balance.toStringAsFixed(0)}',
                    'Pending Balance',
                    balance > 0
                        ? const Color(0xFFFF6B6B)
                        : const Color(0xFF00FF88)),
              ]),
              const SizedBox(height: 12),

              // Payment Button
              if (balance > 0)
                GestureDetector(
                  onTap: () => _showPaymentDialog(context, balance),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF00FF88).withValues(alpha: 0.1),
                      border: Border.all(
                          color:
                              const Color(0xFF00FF88).withValues(alpha: 0.5)),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Center(
                      child: Text('PAY NOW',
                          style: TextStyle(
                              color: Color(0xFF00FF88),
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1)),
                    ),
                  ),
                )
              else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00FF88).withValues(alpha: 0.08),
                    border: Border.all(
                        color: const Color(0xFF00FF88).withValues(alpha: 0.3)),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Center(
                    child: Text('FULLY PAID',
                        style: TextStyle(
                            color: Color(0xFF00FF88),
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1)),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _stat(String value, String label, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          border: Border.all(color: color.withValues(alpha: 0.3)),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(children: [
          Text(value,
              style: TextStyle(
                  color: color, fontSize: 14, fontWeight: FontWeight.bold)),
          Text(label,
              style: const TextStyle(color: Color(0xFF8899AA), fontSize: 9)),
        ]),
      ),
    );
  }
}

// ── All Potholes Tab ──────────────────────────────────
class _PothelesTab extends StatefulWidget {
  const _PothelesTab({super.key});

  @override
  State<_PothelesTab> createState() => _PothelesTabState();
}

class _PothelesTabState extends State<_PothelesTab> {
  final _api = ApiService();
  List<Map<String, dynamic>> _potholes = [];
  Map<String, Map<String, dynamic>> _adminsById = {};
  bool _loading = true;
  String _filterStatus = 'ALL'; // ALL, active, resolved
  final List<String> _statusFilters = const ['ALL', 'ACTIVE', 'RESOLVED'];

  @override
  void initState() {
    super.initState();
    _loadPotholesData();
  }

  Future<void> _loadPotholesData() async {
    try {
      // Load all potholes
      final potholes = await _api.getPotholes();

      // Load all admins
      final admins = await _api.getAdmins();
      final adminsById = <String, Map<String, dynamic>>{};
      for (final admin in admins) {
        final adminMap = Map<String, dynamic>.from(admin as Map);
        adminsById[adminMap['user_id'] ?? ''] = adminMap;
      }

      if (!mounted) return;

      setState(() {
        _potholes = List<Map<String, dynamic>>.from(potholes);
        _adminsById = adminsById;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  List<Map<String, dynamic>> get _filtered {
    if (_filterStatus == 'ALL') {
      return _potholes;
    }
    return _potholes
        .where((p) =>
            (p['status'] ?? 'active').toString().toLowerCase() ==
            _filterStatus.toLowerCase())
        .toList();
  }

  Color _dangerColor(String? level) {
    switch (level) {
      case 'HIGH':
        return const Color(0xFFFF6B6B);
      case 'MEDIUM':
        return const Color(0xFFFFB347);
      default:
        return const Color(0xFF5CE1A8);
    }
  }

  Color _statusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'resolved':
        return const Color(0xFF00FF88);
      default:
        return const Color(0xFFFF6B6B);
    }
  }

  String _formatDate(dynamic timestamp) {
    if (timestamp is String && timestamp.isNotEmpty) {
      try {
        final dt = DateTime.parse(timestamp);
        return '${dt.day} ${[
          'Jan',
          'Feb',
          'Mar',
          'Apr',
          'May',
          'Jun',
          'Jul',
          'Aug',
          'Sep',
          'Oct',
          'Nov',
          'Dec'
        ][dt.month - 1]}, ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
      } catch (_) {}
    }
    return '--';
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(
          child: CircularProgressIndicator(color: Color(0xFFFF4444)));
    }

    return Column(
      children: [
        // Header with filters
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('All Pothole Reports',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text('Total: ${_filtered.length} reports',
                  style:
                      const TextStyle(color: Color(0xFF8899AA), fontSize: 12)),
              const SizedBox(height: 12),
              Row(
                children: _statusFilters.map((filter) {
                  final isSelected = filter == _filterStatus;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _filterStatus = filter),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color(0xFFFF4444).withValues(alpha: 0.15)
                              : Colors.transparent,
                          border: Border(
                            bottom: BorderSide(
                              color: isSelected
                                  ? const Color(0xFFFF4444)
                                  : Colors.transparent,
                              width: 2,
                            ),
                          ),
                        ),
                        child: Center(
                          child: Text(filter,
                              style: TextStyle(
                                  color: isSelected
                                      ? const Color(0xFFFF4444)
                                      : const Color(0xFF8899AA),
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1)),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),

        // Potholes list
        Expanded(
          child: _filtered.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.check_circle_rounded,
                          color: const Color(0xFF00FF88).withValues(alpha: 0.3),
                          size: 48),
                      const SizedBox(height: 12),
                      const Text('No potholes in this filter',
                          style: TextStyle(
                              color: Color(0xFF8899AA), fontSize: 14)),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadPotholesData,
                  color: const Color(0xFFFF4444),
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                    itemCount: _filtered.length,
                    itemBuilder: (_, i) {
                      final pothole = _filtered[i];
                      final adminId = pothole['detected_by'] ?? '';
                      final admin = _adminsById[adminId];
                      return _PotholeCard(
                        pothole: pothole,
                        admin: admin,
                        index: i,
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}

class _PotholeCard extends StatelessWidget {
  final Map<String, dynamic> pothole;
  final Map<String, dynamic>? admin;
  final int index;

  const _PotholeCard({
    required this.pothole,
    required this.admin,
    required this.index,
  });

  Color _dangerColor(String? level) {
    switch (level) {
      case 'HIGH':
        return const Color(0xFFFF6B6B);
      case 'MEDIUM':
        return const Color(0xFFFFB347);
      default:
        return const Color(0xFF5CE1A8);
    }
  }

  Color _statusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'resolved':
        return const Color(0xFF00FF88);
      default:
        return const Color(0xFFFF6B6B);
    }
  }

  Color _confidenceColor(double? confidence) {
    if (confidence == null) return const Color(0xFF8899AA);
    if (confidence >= 0.90) return const Color(0xFF00FF88); // HIGH - Green
    if (confidence >= 0.70) return const Color(0xFFFFB347); // MEDIUM - Orange
    return const Color(0xFFFF6B6B); // LOW - Red
  }

  String _getConfidenceLabel(double? confidence) {
    if (confidence == null) return 'N/A';
    if (confidence >= 0.90) return 'H';
    if (confidence >= 0.70) return 'M';
    return 'L';
  }

  String _formatDate(dynamic timestamp) {
    if (timestamp is String && timestamp.isNotEmpty) {
      try {
        final dt = DateTime.parse(timestamp);
        return '${dt.day} ${[
          'Jan',
          'Feb',
          'Mar',
          'Apr',
          'May',
          'Jun',
          'Jul',
          'Aug',
          'Sep',
          'Oct',
          'Nov',
          'Dec'
        ][dt.month - 1]}, ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
      } catch (_) {}
    }
    return '--';
  }

  @override
  Widget build(BuildContext context) {
    final color = _dangerColor(pothole['danger_level']);
    final statusColor = _statusColor(pothole['status']);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF0A1520),
        border: Border.all(color: color.withValues(alpha: 0.4)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: Danger level, Status, Time
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.warning_rounded, color: color, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${pothole['danger_level']} Risk',
                        style: TextStyle(
                            color: color,
                            fontSize: 13,
                            fontWeight: FontWeight.bold)),
                    Text(_formatDate(pothole['timestamp']),
                        style: const TextStyle(
                            color: Color(0xFF6C8099), fontSize: 11)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                    (pothole['status'] ?? 'active').toString().toUpperCase(),
                    style: TextStyle(
                        color: statusColor,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5)),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Admin info
          if (admin != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: const Color(0xFF4A9EFF).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.admin_panel_settings_rounded,
                        color: Color(0xFF4A9EFF), size: 14),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(admin!['name'] ?? 'Unknown',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold)),
                        Text(admin!['email'] ?? '',
                            style: const TextStyle(
                                color: Color(0xFF6C8099), fontSize: 10),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          // Confidence Level Badge
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: _confidenceColor(pothole['confidence'])
                        .withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.assessment_rounded,
                      color: _confidenceColor(pothole['confidence']), size: 14),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          'Confidence: ${((pothole['confidence'] as num?) ?? 0).toStringAsFixed(0)}%',
                          style: TextStyle(
                              color: _confidenceColor(pothole['confidence']),
                              fontSize: 12,
                              fontWeight: FontWeight.bold)),
                      Text(
                          _getConfidenceLabel(pothole['confidence']) == 'H'
                              ? 'HIGH - High accuracy'
                              : _getConfidenceLabel(pothole['confidence']) ==
                                      'M'
                                  ? 'MEDIUM - Moderate accuracy'
                                  : 'LOW - Needs verification',
                          style: const TextStyle(
                              color: Color(0xFF6C8099), fontSize: 10)),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  decoration: BoxDecoration(
                    color: _confidenceColor(pothole['confidence'])
                        .withValues(alpha: 0.2),
                    border: Border.all(
                      color: _confidenceColor(pothole['confidence']),
                    ),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    _getConfidenceLabel(pothole['confidence']),
                    style: TextStyle(
                        color: _confidenceColor(pothole['confidence']),
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5),
                  ),
                ),
              ],
            ),
          ),

          // Location
          _infoRow(Icons.location_on_rounded,
              '${pothole['latitude']?.toStringAsFixed(4) ?? 'N/A'}, ${pothole['longitude']?.toStringAsFixed(4) ?? 'N/A'}'),
          const SizedBox(height: 6),

          // Area
          if (pothole['area'] != null)
            _infoRow(Icons.square_foot_rounded,
                'Area: ${(pothole['area'] as num?)?.toStringAsFixed(2) ?? 'N/A'} sq.m'),
          const SizedBox(height: 6),

          // Location ID
          _infoRow(Icons.tag_rounded, pothole['location_id'] ?? 'No ID'),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF6C8099), size: 14),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text,
              style: const TextStyle(color: Color(0xFF8899AA), fontSize: 11),
              maxLines: 2,
              overflow: TextOverflow.ellipsis),
        ),
      ],
    );
  }
}
