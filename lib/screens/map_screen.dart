import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../services/api_service.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> with TickerProviderStateMixin {
  final _mapCtrl = MapController();
  final _api = ApiService();
  final List<String> _filters = const ['ALL', 'HIGH', 'MEDIUM', 'LOW'];

  List<Map<String, dynamic>> _potholes = [];
  LatLng _myPos = const LatLng(17.3850, 78.4867);
  bool _warning = false;
  bool _loading = true;
  String _filter = 'ALL';
  StreamSubscription<Position>? _posStream;
  late final AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _init();
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _posStream?.cancel();
    super.dispose();
  }

  Future<void> _init() async {
    await _getLocation();
    await _loadPotholes();
  }

  Future<void> _loadPotholes() async {
    try {
      final holes = await _api.getPotholes();
      if (!mounted) {
        return;
      }

      // Use API data if available, otherwise add default sample potholes
      List<Map<String, dynamic>> potholes = holes.cast<Map<String, dynamic>>();
      if (potholes.isEmpty) {
        potholes = _getDefaultPotholes();
      }

      setState(() {
        _potholes = potholes;
        _loading = false;
      });
      _checkWarning();
    } catch (_) {
      if (mounted) {
        // Load default potholes on error
        setState(() {
          _potholes = _getDefaultPotholes();
          _loading = false;
        });
      }
    }
  }

  List<Map<String, dynamic>> _getDefaultPotholes() {
    return [
      // ── Admin 1 (John) ──────────────────────────────────
      // HIGH Confidence (0.90-1.0)
      {
        'latitude': 17.3850,
        'longitude': 78.4867,
        'danger_level': 'HIGH',
        'status': 'active',
        'area': 3.5,
        'confidence': 0.95,
        'detected_by': 'demo_admin_1',
        'confidence_label': 'H',
        'timestamp': '2026-04-15T14:30:00',
        'location_id': 'LOC-HYD-001'
      },
      {
        'latitude': 17.3880,
        'longitude': 78.4890,
        'danger_level': 'HIGH',
        'status': 'active',
        'area': 4.2,
        'confidence': 0.92,
        'detected_by': 'demo_admin_1',
        'confidence_label': 'H',
        'timestamp': '2026-04-15T12:20:00',
        'location_id': 'LOC-HYD-003'
      },
      // MEDIUM Confidence (0.70-0.89)
      {
        'latitude': 17.3875,
        'longitude': 78.4920,
        'danger_level': 'LOW',
        'status': 'active',
        'area': 1.5,
        'confidence': 0.76,
        'detected_by': 'demo_admin_1',
        'confidence_label': 'M',
        'timestamp': '2026-04-15T09:45:00',
        'location_id': 'LOC-HYD-007'
      },

      // ── Admin 2 (Sarah) ────────────────────────────────
      // HIGH Confidence (0.90-1.0)
      {
        'latitude': 17.3865,
        'longitude': 78.4850,
        'danger_level': 'MEDIUM',
        'status': 'active',
        'area': 2.1,
        'confidence': 0.93,
        'detected_by': 'demo_admin_2',
        'confidence_label': 'H',
        'timestamp': '2026-04-15T13:45:00',
        'location_id': 'LOC-HYD-002'
      },
      // MEDIUM Confidence (0.70-0.89)
      {
        'latitude': 17.3920,
        'longitude': 78.4900,
        'danger_level': 'MEDIUM',
        'status': 'active',
        'area': 2.8,
        'confidence': 0.81,
        'detected_by': 'demo_admin_2',
        'confidence_label': 'M',
        'timestamp': '2026-04-15T11:00:00',
        'location_id': 'LOC-HYD-005'
      },
      // LOW Confidence (< 0.70)
      {
        'latitude': 17.3895,
        'longitude': 78.4865,
        'danger_level': 'LOW',
        'status': 'active',
        'area': 0.8,
        'confidence': 0.62,
        'detected_by': 'demo_admin_2',
        'confidence_label': 'L',
        'timestamp': '2026-04-14T16:20:00',
        'location_id': 'LOC-HYD-008'
      },

      // ── Admin 3 (Mike) ─────────────────────────────────
      // HIGH Confidence (0.90-1.0)
      {
        'latitude': 17.3810,
        'longitude': 78.4830,
        'danger_level': 'HIGH',
        'status': 'active',
        'area': 5.1,
        'confidence': 0.91,
        'detected_by': 'demo_admin_3',
        'confidence_label': 'H',
        'timestamp': '2026-04-15T15:30:00',
        'location_id': 'LOC-HYD-006'
      },
      // MEDIUM Confidence (0.70-0.89)
      {
        'latitude': 17.3830,
        'longitude': 78.4880,
        'danger_level': 'LOW',
        'status': 'resolved',
        'area': 1.2,
        'confidence': 0.74,
        'detected_by': 'demo_admin_3',
        'confidence_label': 'M',
        'timestamp': '2026-04-14T10:15:00',
        'location_id': 'LOC-HYD-004'
      },
      // LOW Confidence (< 0.70)
      {
        'latitude': 17.3805,
        'longitude': 78.4815,
        'danger_level': 'LOW',
        'status': 'active',
        'area': 0.9,
        'confidence': 0.58,
        'detected_by': 'demo_admin_3',
        'confidence_label': 'L',
        'timestamp': '2026-04-15T08:00:00',
        'location_id': 'LOC-HYD-009'
      },
    ];
  }

  Future<void> _getLocation() async {
    try {
      final pos = await Geolocator.getCurrentPosition();
      if (mounted) {
        setState(() => _myPos = LatLng(pos.latitude, pos.longitude));
      }
      _posStream = Geolocator.getPositionStream().listen((p) {
        if (!mounted) {
          return;
        }
        setState(() => _myPos = LatLng(p.latitude, p.longitude));
        _checkWarning();
      });
    } catch (_) {}
  }

  void _checkWarning() {
    for (final pothole in _potholes) {
      final dLat = (pothole['latitude'] as double? ?? 0) - _myPos.latitude;
      final dLng = (pothole['longitude'] as double? ?? 0) - _myPos.longitude;
      final distanceMeters = sqrt(dLat * dLat + dLng * dLng) * 111000;
      if (distanceMeters <= 100) {
        if (!_warning) {
          setState(() => _warning = true);
          _showWarning();
        }
        return;
      }
    }
    if (mounted) {
      setState(() => _warning = false);
    }
  }

  void _showWarning() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF0C1726),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFFFF785A)),
        ),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded,
                color: Color(0xFFFF785A), size: 24),
            SizedBox(width: 8),
            Text(
              'Pothole Ahead',
              style: TextStyle(color: Colors.white, fontSize: 18),
            ),
          ],
        ),
        content: const Text(
          'You are within 100 meters of a detected pothole. Please slow down and drive carefully.',
          style: TextStyle(color: Color(0xFFA6B6C8), fontSize: 14, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Dismiss',
              style: TextStyle(color: Color(0xFF53B7FF)),
            ),
          ),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> get _filtered {
    if (_filter == 'ALL') {
      return _potholes;
    }
    return _potholes.where((p) => p['danger_level'] == _filter).toList();
  }

  Color _color(String? level) {
    switch (level) {
      case 'HIGH':
        return const Color(0xFFFF785A);
      case 'MEDIUM':
        return const Color(0xFFFFB347);
      default:
        return const Color(0xFF5CE1A8);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 350),
            opacity: _loading ? 0.55 : 1,
            child: FlutterMap(
              mapController: _mapCtrl,
              options: MapOptions(
                initialCenter: _myPos,
                initialZoom: 15,
                onMapReady: () => _mapCtrl.move(_myPos, 15),
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png',
                  subdomains: const ['a', 'b', 'c', 'd'],
                  userAgentPackageName: 'com.example.pothole_app',
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _myPos,
                      width: 42,
                      height: 42,
                      child: AnimatedBuilder(
                        animation: _pulseCtrl,
                        builder: (_, __) => Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFF53B7FF)
                                .withOpacity(0.22 + (0.18 * _pulseCtrl.value)),
                            border: Border.all(
                              color: const Color(0xFF53B7FF),
                              width: 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF53B7FF)
                                    .withOpacity(0.28 * _pulseCtrl.value),
                                blurRadius: 20,
                                spreadRadius: 3,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.navigation_rounded,
                            color: Color(0xFF53B7FF),
                            size: 18,
                          ),
                        ),
                      ),
                    ),
                    ..._filtered.map((pothole) {
                      final color = _color(pothole['danger_level']);
                      return Marker(
                        point: LatLng(
                          pothole['latitude'] ?? 0,
                          pothole['longitude'] ?? 0,
                        ),
                        width: 44,
                        height: 44,
                        child: GestureDetector(
                          onTap: () => _showDetail(pothole, color),
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: color.withOpacity(0.16),
                              border: Border.all(color: color, width: 2),
                            ),
                            child: Icon(
                              Icons.warning_rounded,
                              color: color,
                              size: 20,
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
                const RichAttributionWidget(
                  attributions: [TextSourceAttribution('OpenStreetMap')],
                ),
              ],
            ),
          ),
        ),
        Positioned(
          top: 14,
          left: 16,
          right: 16,
          child: _buildTopOverlay(),
        ),
        Positioned(
          right: 16,
          bottom: 150,
          child: Column(
            children: [
              _mapBtn(
                Icons.my_location_rounded,
                const Color(0xFF53B7FF),
                () => _mapCtrl.move(_myPos, 16),
              ),
              const SizedBox(height: 10),
              _mapBtn(
                Icons.add_rounded,
                const Color(0xFFFFB347),
                () => _mapCtrl.move(
                  _mapCtrl.camera.center,
                  _mapCtrl.camera.zoom + 1,
                ),
              ),
              const SizedBox(height: 10),
              _mapBtn(
                Icons.remove_rounded,
                const Color(0xFFA6B6C8),
                () => _mapCtrl.move(
                  _mapCtrl.camera.center,
                  _mapCtrl.camera.zoom - 1,
                ),
              ),
            ],
          ),
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: 18,
          child: _buildBottomSheet(),
        ),
        if (_loading)
          const Center(
            child: CircularProgressIndicator(
              color: Color(0xFF53B7FF),
              strokeWidth: 2,
            ),
          ),
      ],
    );
  }

  Widget _buildTopOverlay() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF091321).withOpacity(0.92),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withOpacity(0.08)),
          ),
          child: Column(
            children: [
              Row(
                children: const [
                  Expanded(
                    child: Text(
                      'Road radar',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  _MiniBadge(
                    label: 'Live',
                    accent: Color(0xFF5CE1A8),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Filter by danger level and inspect mapped detections in real time.',
                  style: TextStyle(
                    color: Color(0xFFA6B6C8),
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: _filters.map((filter) {
                  final selected = _filter == filter;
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
                                ? color.withOpacity(0.16)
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
                                color:
                                    selected ? color : const Color(0xFF6C8099),
                                fontSize: 10,
                                letterSpacing: 1.2,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        AnimatedSlide(
          duration: const Duration(milliseconds: 280),
          offset: _warning ? Offset.zero : const Offset(0, -0.25),
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 220),
            opacity: _warning ? 1 : 0,
            child: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFF785A).withOpacity(0.95),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.warning_amber_rounded,
                        color: Colors.white, size: 20),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Pothole ahead. Slow down and stay alert.',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomSheet() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF091321).withOpacity(0.94),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Detection summary',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '${_filtered.length} visible',
                style: const TextStyle(
                  color: Color(0xFFA6B6C8),
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _stat(
                  '${_potholes.length}',
                  'total',
                  const Color(0xFF53B7FF),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _stat(
                  '${_potholes.where((p) => p['danger_level'] == 'HIGH').length}',
                  'high',
                  const Color(0xFFFF785A),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _stat(
                  '${_potholes.where((p) => p['danger_level'] == 'MEDIUM').length}',
                  'medium',
                  const Color(0xFFFFB347),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _stat(
                  '${_potholes.where((p) => p['danger_level'] == 'LOW').length}',
                  'low',
                  const Color(0xFF5CE1A8),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stat(String value, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF0C1726),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              color: Color(0xFF6C8099),
              fontSize: 10,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _mapBtn(IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: const Color(0xFF091321).withOpacity(0.95),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.4)),
        ),
        child: Icon(icon, color: color, size: 22),
      ),
    );
  }

  void _showDetail(Map<String, dynamic> pothole, Color color) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFF0C1726),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: color),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: color.withOpacity(0.4)),
                  ),
                  child: Text(
                    '${pothole['danger_level']} RISK',
                    style: TextStyle(
                      color: color,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  'Conf ${((pothole['confidence'] ?? 0) * 100).toStringAsFixed(0)}%',
                  style: const TextStyle(
                    color: Color(0xFF53B7FF),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _row(
              Icons.location_on_rounded,
              '${(pothole['latitude'] ?? 0).toStringAsFixed(6)}, ${(pothole['longitude'] ?? 0).toStringAsFixed(6)}',
            ),
            const SizedBox(height: 8),
            _row(
              Icons.straighten_rounded,
              'Area ${(pothole['area'] ?? 0).toStringAsFixed(0)} px^2',
            ),
            const SizedBox(height: 18),
            GestureDetector(
              onTap: () {
                Navigator.pop(context);
                _mapCtrl.move(
                  LatLng(pothole['latitude'] ?? 0, pothole['longitude'] ?? 0),
                  18,
                );
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Center(
                  child: Text(
                    'ZOOM TO LOCATION',
                    style: TextStyle(
                      color: Color(0xFF08111C),
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.8,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF6C8099), size: 16),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }
}

class _MiniBadge extends StatelessWidget {
  const _MiniBadge({required this.label, required this.accent});

  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: accent.withOpacity(0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: accent,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
