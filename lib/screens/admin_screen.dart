import 'dart:async';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:geolocator/geolocator.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import 'detection_screen_stub.dart'
    if (dart.library.io) 'detection_screen.dart';
import 'map_screen.dart';
import 'table_screen.dart';
import 'earning_screen.dart';
import 'intro_screen.dart';
import 'admin_potholes_screen.dart';

class AdminHome extends StatefulWidget {
  const AdminHome({super.key});
  @override
  State<AdminHome> createState() => _AdminHomeState();
}

class _AdminHomeState extends State<AdminHome> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF050D1A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF071428),
        elevation: 0,
        title: const Row(children: [
          Icon(Icons.admin_panel_settings_rounded,
              color: Color(0xFFFFAA00), size: 22),
          SizedBox(width: 8),
          Text('Admin Dashboard',
              style: TextStyle(
                  color: Color(0xFFFFAA00),
                  fontSize: 16,
                  fontWeight: FontWeight.bold)),
        ]),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFFFAA00).withOpacity(0.1),
              border:
                  Border.all(color: const Color(0xFFFFAA00).withOpacity(0.3)),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text('ADMIN',
                style: TextStyle(
                    color: Color(0xFFFFAA00), fontSize: 10, letterSpacing: 1)),
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: Color(0xFF4A6699)),
            onPressed: () async {
              await AuthService().logout();
              if (mounted)
                Navigator.pushReplacement(
                    context, MaterialPageRoute(builder: (_) => IntroScreen()));
            },
          ),
        ],
      ),
      body: IndexedStack(
        index: _tab,
        children: [
          const DetectionScreen(showBackButton: false),
          MapScreen(),
          const AdminPotholesScreen(),
          TableScreen(),
          EarningsScreen()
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
          selectedItemColor: const Color(0xFFFFAA00),
          unselectedItemColor: const Color(0xFF4A6699),
          type: BottomNavigationBarType.fixed,
          selectedLabelStyle: const TextStyle(fontSize: 9, letterSpacing: 1),
          unselectedLabelStyle: const TextStyle(fontSize: 9),
          items: const [
            BottomNavigationBarItem(
                icon: Icon(Icons.videocam_rounded), label: 'SCAN'),
            BottomNavigationBarItem(
                icon: Icon(Icons.map_rounded), label: 'MAP'),
            BottomNavigationBarItem(
                icon: Icon(Icons.location_on_rounded), label: 'POTHOLES'),
            BottomNavigationBarItem(
                icon: Icon(Icons.table_chart_rounded), label: 'DATA'),
            BottomNavigationBarItem(
                icon: Icon(Icons.monetization_on_rounded), label: 'EARN'),
          ],
        ),
      ),
    );
  }
}

class _DetectionTab extends StatefulWidget {
  const _DetectionTab();
  @override
  State<_DetectionTab> createState() => _DetectionTabState();
}

class _DetectionTabState extends State<_DetectionTab>
    with TickerProviderStateMixin {
  CameraController? _camera;
  bool _cameraReady = false;
  bool _isDetecting = false;
  int _detected = 0;
  double _distance = 0.0;
  double _earnings = 0.0;
  Position? _lastPos;
  StreamSubscription<Position>? _posStream;
  late AnimationController _pulseCtrl;
  final _api = ApiService();
  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  @override
  void initState() {
    super.initState();
    _pulseCtrl =
        AnimationController(vsync: this, duration: const Duration(seconds: 2))
          ..repeat(reverse: true);
    _initCamera();
    _loadStats();
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _posStream?.cancel();
    _camera?.dispose();
    super.dispose();
  }

  Future<void> _initCamera() async {
    await Permission.camera.request();
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) return;
      _camera = CameraController(cameras.first, ResolutionPreset.medium,
          enableAudio: false);
      await _camera!.initialize();
      if (mounted) setState(() => _cameraReady = true);
    } catch (_) {}
  }

  Future<void> _loadStats() async {
    if (_uid == null) return;
    try {
      final data = await _api.getEarnings(_uid!);
      if (mounted) {
        setState(() {
          _distance = (data['total_distance'] ?? 0.0).toDouble();
          _earnings = (data['earnings'] ?? 0.0).toDouble();
        });
      }
    } catch (_) {
      // ignore and continue
    }
  }

  Future<void> _updateStats(double km) async {
    if (_uid == null || km <= 0) return;
    try {
      final data = await _api.updateDistance(km);
      if (mounted) {
        _distance = (data['total_distance'] ?? _distance).toDouble();
        _earnings = (data['earnings'] ?? _earnings).toDouble();
      }
    } catch (_) {
      // ignore - fallback is not necessary here
    }
  }

  void _toggleDetection() {
    _isDetecting ? _stop() : _start();
  }

  void _start() {
    setState(() => _isDetecting = true);
    _posStream = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high, distanceFilter: 5),
    ).listen((pos) {
      if (_lastPos != null) {
        final d = Geolocator.distanceBetween(_lastPos!.latitude,
                _lastPos!.longitude, pos.latitude, pos.longitude) /
            1000;
        setState(() {
          _distance += d;
          _earnings = _distance * 9;
        });
        _updateStats(d);
      }
      _lastPos = pos;
    });
  }

  void _stop() {
    _posStream?.cancel();
    setState(() => _isDetecting = false);
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Expanded(
        child: Stack(children: [
          _cameraReady && _camera != null
              ? CameraPreview(_camera!)
              : Container(
                  color: const Color(0xFF050D1A),
                  child: const Center(
                      child: CircularProgressIndicator(
                          color: Color(0xFFFFAA00), strokeWidth: 1.5))),
          Positioned.fill(child: CustomPaint(painter: _CornerPainter())),
          if (_isDetecting)
            AnimatedBuilder(
              animation: _pulseCtrl,
              builder: (_, __) => Positioned(
                top:
                    _pulseCtrl.value * MediaQuery.of(context).size.height * 0.5,
                left: 0,
                right: 0,
                child: Container(
                    height: 2, color: const Color(0xFFFFAA00).withOpacity(0.5)),
              ),
            ),
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: Row(children: [
              _chip('$_detected', 'DETECTED', const Color(0xFFFFAA00)),
              const SizedBox(width: 8),
              _chip('${_distance.toStringAsFixed(2)}km', 'DIST',
                  const Color(0xFF4A9EFF)),
              const SizedBox(width: 8),
              _chip('₹${_earnings.toStringAsFixed(0)}', 'EARN',
                  const Color(0xFF00FF88)),
            ]),
          ),
        ]),
      ),
      Container(
        padding: const EdgeInsets.all(16),
        color: const Color(0xFF071428),
        child: GestureDetector(
          onTap: _toggleDetection,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: _isDetecting
                  ? const Color(0xFF250A0A)
                  : const Color(0xFF1A0A00),
              border: Border.all(
                  color: _isDetecting
                      ? const Color(0xFFFF4444)
                      : const Color(0xFFFFAA00)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  _isDetecting
                      ? Icons.stop_circle_rounded
                      : Icons.play_circle_rounded,
                  color: _isDetecting
                      ? const Color(0xFFFF4444)
                      : const Color(0xFFFFAA00),
                  size: 22,
                ),
                const SizedBox(width: 10),
                Text(
                  _isDetecting ? 'STOP DETECTION' : 'START DETECTION',
                  style: TextStyle(
                    color: _isDetecting
                        ? const Color(0xFFFF4444)
                        : const Color(0xFFFFAA00),
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ]);
  }

  Widget _chip(String value, String label, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.6),
          border: Border.all(color: color.withOpacity(0.4)),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(children: [
          Text(value,
              style: TextStyle(
                  color: color, fontSize: 13, fontWeight: FontWeight.bold)),
          Text(label,
              style: const TextStyle(
                  color: Color(0xFF8899AA), fontSize: 8, letterSpacing: 1)),
        ]),
      ),
    );
  }
}

class _CornerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFFFFAA00).withOpacity(0.7)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const l = 20.0;
    canvas.drawLine(const Offset(20, 20), const Offset(20 + l, 20), p);
    canvas.drawLine(const Offset(20, 20), const Offset(20, 20 + l), p);
    canvas.drawLine(
        Offset(size.width - 20, 20), Offset(size.width - 20 - l, 20), p);
    canvas.drawLine(
        Offset(size.width - 20, 20), Offset(size.width - 20, 20 + l), p);
    canvas.drawLine(
        Offset(20, size.height - 20), Offset(20 + l, size.height - 20), p);
    canvas.drawLine(
        Offset(20, size.height - 20), Offset(20, size.height - 20 - l), p);
    canvas.drawLine(Offset(size.width - 20, size.height - 20),
        Offset(size.width - 20 - l, size.height - 20), p);
    canvas.drawLine(Offset(size.width - 20, size.height - 20),
        Offset(size.width - 20, size.height - 20 - l), p);
  }

  @override
  bool shouldRepaint(_) => false;
}
