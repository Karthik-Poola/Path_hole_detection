import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/demo_mode_service.dart';
import 'admin_screen.dart';
import 'intro_screen.dart';
import 'map_screen.dart';
import 'owner_screen.dart';
import 'table_screen.dart';

class UserHome extends StatefulWidget {
  const UserHome({super.key});

  @override
  State<UserHome> createState() => _UserHomeState();
}

class _UserHomeState extends State<UserHome> {
  int _tab = 0;
  bool _requestSent = false;
  bool _redirecting = false;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _userDocSub;
  VoidCallback? _demoRoleListener;

  @override
  void initState() {
    super.initState();
    _loadStatus();
    _watchRoleChanges();
  }

  @override
  void dispose() {
    _userDocSub?.cancel();
    if (_demoRoleListener != null) {
      DemoModeService.roleNotifier.removeListener(_demoRoleListener!);
    }
    super.dispose();
  }

  Future<void> _loadStatus() async {
    final data = await AuthService().getUserData();
    await _applyUserState(data);
  }

  void _watchRoleChanges() {
    final auth = AuthService();

    if (DemoModeService.isEnabled) {
      _demoRoleListener = () {
        _loadStatus();
      };
      DemoModeService.roleNotifier.addListener(_demoRoleListener!);
      return;
    }

    final uid = auth.uid;
    if (uid == null) {
      return;
    }

    _userDocSub = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .snapshots()
        .listen((snapshot) async {
      await _applyUserState(snapshot.data());
    });
  }

  Future<void> _applyUserState(Map<String, dynamic>? data) async {
    if (!mounted || _redirecting) {
      return;
    }

    final role = (data?['role'] ?? 'user').toString();
    if (role == 'admin') {
      _redirectTo(const AdminHome());
      return;
    }
    if (role == 'owner') {
      _redirectTo(const OwnerHome());
      return;
    }

    final requestSent = await _resolvePendingRequestState(data);
    if (!mounted || _redirecting) {
      return;
    }

    setState(() {
      _requestSent = requestSent;
    });
  }

  Future<bool> _resolvePendingRequestState(Map<String, dynamic>? data) async {
    if ((data?['request_status'] ?? 'none') != 'pending') {
      return false;
    }

    if (DemoModeService.isEnabled) {
      return true;
    }

    final uid = AuthService().uid;
    if (uid == null) {
      return false;
    }

    final requestDoc = await FirebaseFirestore.instance
        .collection('admin_requests')
        .doc(uid)
        .get();
    final status = requestDoc.data()?['status'];
    final hasPendingRequest = requestDoc.exists && status == 'pending';

    if (!hasPendingRequest) {
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'request_status': 'none',
      }, SetOptions(merge: true));
    }

    return hasPendingRequest;
  }

  void _redirectTo(Widget screen) {
    if (_redirecting || !mounted) {
      return;
    }

    _redirecting = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => screen),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF06101D),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0C1827), Color(0xFF06101D)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 350),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) {
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0.03, 0),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    );
                  },
                  child: KeyedSubtree(
                    key: ValueKey(_tab),
                    child: _tab == 0 ? const MapScreen() : const TableScreen(),
                  ),
                ),
              ),
              _buildBottomBar(),
            ],
          ),
        ),
      ),
      floatingActionButton: AnimatedSlide(
        duration: const Duration(milliseconds: 280),
        offset: _tab == 0 ? Offset.zero : const Offset(0, 0.1),
        child: FloatingActionButton.extended(
          onPressed: _requestSent ? null : _sendRequest,
          backgroundColor:
              _requestSent ? const Color(0xFF20344B) : const Color(0xFFFFB347),
          foregroundColor:
              _requestSent ? const Color(0xFF8EA4BB) : const Color(0xFF08111C),
          icon: Icon(
            _requestSent ? Icons.hourglass_top_rounded : Icons.shield_rounded,
            size: 20,
          ),
          label: Text(
            _requestSent ? 'Review Pending' : 'Request Admin Access',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.04),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withOpacity(0.08)),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF53B7FF), Color(0xFF1D6FB8)],
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.radar_rounded,
                    color: Color(0xFF08111C),
                    size: 26,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pothole Guard',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Live road intelligence dashboard',
                        style: TextStyle(
                          color: Color(0xFFA6B6C8),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF53B7FF).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: const Color(0xFF53B7FF).withValues(alpha: 0.25),
                    ),
                  ),
                  child: const Text(
                    'USER',
                    style: TextStyle(
                      color: Color(0xFF53B7FF),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.logout_rounded,
                    color: Color(0xFFA6B6C8),
                  ),
                  onPressed: () async {
                    await AuthService().logout();
                    if (!mounted) {
                      return;
                    }
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (_) => const IntroScreen()),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Expanded(
                  child: _HeaderStat(
                    value: 'Live',
                    label: 'tracking status',
                    accent: Color(0xFF5CE1A8),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _HeaderStat(
                    value: _requestSent ? 'Pending' : 'Optional',
                    label: 'admin upgrade',
                    accent: _requestSent
                        ? const Color(0xFFFFB347)
                        : const Color(0xFF53B7FF),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xFF0C1726),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFF223953)),
        ),
        child: Row(
          children: [
            Expanded(
              child: _NavTab(
                selected: _tab == 0,
                icon: Icons.map_rounded,
                label: 'Map',
                accent: const Color(0xFF53B7FF),
                onTap: () => setState(() => _tab = 0),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _NavTab(
                selected: _tab == 1,
                icon: Icons.table_rows_rounded,
                label: 'Reports',
                accent: const Color(0xFFFFB347),
                onTap: () => setState(() => _tab = 1),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _sendRequest() async {
    await AuthService().submitAdminRequest();
    setState(() => _requestSent = true);
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
            'Admin request submitted. We will keep it visible in your dashboard.'),
        backgroundColor: Color(0xFF5CE1A8),
      ),
    );
  }
}

class _NavTab extends StatelessWidget {
  const _NavTab({
    required this.selected,
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
  });

  final bool selected;
  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: selected ? accent.withValues(alpha: 0.14) : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color:
                selected ? accent.withValues(alpha: 0.35) : Colors.transparent,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: selected ? accent : const Color(0xFF6C8099),
              size: 18,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : const Color(0xFF6C8099),
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderStat extends StatelessWidget {
  const _HeaderStat({
    required this.value,
    required this.label,
    required this.accent,
  });

  final String value;
  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF091321),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              color: accent,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFFA6B6C8),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
