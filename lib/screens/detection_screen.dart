import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/pothole_model.dart';
import '../services/tflite_service.dart';
import '../services/location_service.dart';
import '../services/firestore_service.dart';
import '../widgets/bounding_box_painter.dart';

class DetectionScreen extends StatefulWidget {
  const DetectionScreen({
    super.key,
    this.showBackButton = true,
  });

  final bool showBackButton;

  @override
  State<DetectionScreen> createState() => _DetectionScreenState();
}

class _DetectionScreenState extends State<DetectionScreen>
    with WidgetsBindingObserver, TickerProviderStateMixin {
  final TFLiteService    _tflite   = TFLiteService();
  final LocationService  _location = LocationService();
  final FirestoreService _db       = FirestoreService();

  CameraController? _camera;
  bool _cameraReady  = false;
  bool _cameraPermissionGranted = false;
  bool _locationReady = false;
  bool _modelReady = false;
  bool _isProcessing = false;
  bool _isSavingDetection = false;
  bool _isDetecting  = false;
  bool _isFrameStreamActive = false;
  int  _frameCounter = 0;
  static const int _frameSkip = 5;
  static const Duration _minInferenceGap = Duration(milliseconds: 450);
  static const Duration _reportCooldown = Duration(seconds: 3);

  List<DetectionResult> _detections = [];
  int          _totalDetected  = 0;
  DangerLevel? _lastDanger;
  double?      _lastConfidence;
  String _startupStatus = 'Preparing scanner...';
  String? _startupError;
  DateTime? _lastInferenceAt;
  DateTime? _lastReportAt;

  late AnimationController _scanCtrl;
  late AnimationController _pulseCtrl;
  StreamSubscription<Position>? _locationSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    _scanCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 2))..repeat();
    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800))
      ..repeat(reverse: true);
    _initialise();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_isFrameStreamActive) {
      _camera?.stopImageStream();
    }
    _camera?.dispose();
    _tflite.dispose();
    _locationSub?.cancel();
    _scanCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final camera = _camera;
    if (camera == null || !camera.value.isInitialized) {
      return;
    }

    if (state == AppLifecycleState.inactive) {
      camera.dispose();
      _camera = null;
      if (mounted) {
        setState(() {
          _cameraReady = false;
          _isFrameStreamActive = false;
        });
      }
      return;
    }

    if (state == AppLifecycleState.resumed && _cameraPermissionGranted) {
      _initCamera();
    }
  }

  Future<void> _initialise() async {
    if (mounted) {
      setState(() {
        _startupError = null;
        _startupStatus = 'Requesting camera permission...';
      });
    }

    _cameraPermissionGranted = await _ensureCameraPermission();
    if (!_cameraPermissionGranted) {
      _failStartup('Camera permission is required to start live scanning.');
      return;
    }

    if (mounted) {
      setState(() => _startupStatus = 'Opening camera preview...');
    }
    await _initCamera();

    if (_cameraReady) {
      if (mounted) {
        setState(() {
          _startupStatus = 'Camera ready. Loading detector...';
        });
      }
      _warmUpServices();
    }
  }

  Future<bool> _ensureCameraPermission() async {
    var cameraStatus = await Permission.camera.status;
    if (cameraStatus.isGranted) {
      return true;
    }

    cameraStatus = await Permission.camera.request();
    return cameraStatus.isGranted;
  }

  Future<void> _warmUpServices() async {
    await _initialiseModel();
    await _initialiseLocation();
  }

  Future<void> _initialiseModel() async {
    if (mounted) {
      setState(() => _startupStatus = 'Loading pothole detector...');
    }

    try {
      await _tflite.initialise().timeout(const Duration(seconds: 12));
      if (!mounted) {
        return;
      }
      setState(() => _modelReady = true);
    } catch (error) {
      _reportStartupIssue(
        'Detector model failed to load: $error',
        keepCameraReady: true,
      );
    }
  }

  Future<void> _initialiseLocation() async {
    if (mounted) {
      setState(() => _startupStatus = 'Connecting location services...');
    }

    try {
      _locationReady = await _location.requestPermissions();
      if (_locationReady) {
        _locationSub?.cancel();
        _locationSub = _location.positionStream().listen(
          (_) {
            if (mounted) {
              setState(() {});
            }
          },
          onError: (_) {},
        );
        await _location.getCurrentLocation();
      }
      if (!mounted) {
        return;
      }
      setState(() {
        if (_modelReady) {
          _startupStatus = _locationReady
              ? 'Scanner ready'
              : 'Scanner ready. Location unavailable.';
        } else if (_startupError == null) {
          _startupStatus = 'Camera ready. Detector unavailable.';
        }
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _locationReady = false;
        if (_modelReady) {
          _startupStatus = 'Scanner ready. Location unavailable.';
        }
      });
    }
  }

  Future<void> _initCamera() async {
    final cameraPermission = await Permission.camera.status;
    if (!cameraPermission.isGranted) {
      _reportStartupIssue('Camera permission is required to open the preview.');
      return;
    }

    try {
      _camera?.dispose();
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        _reportStartupIssue('No camera was found on this device.');
        return;
      }
      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      _camera = CameraController(
        back,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );
      await _camera!.initialize().timeout(const Duration(seconds: 12));
      await _configureCameraForPreview();
      if (mounted) {
        setState(() {
          _cameraReady = true;
          _startupError = null;
        });
      }
    } catch (e) {
      _reportStartupIssue('Camera failed to open: $e');
    }
  }

  Future<void> _toggleDetection() async {
    if (_isDetecting) {
      await _stopDetection();
      return;
    }
    await _startDetection();
  }

  Future<void> _startDetection() async {
    if (!_tflite.isReady || _camera == null || !_cameraReady) return;
    setState(() => _isDetecting = true);
    await _startFrameStream();
  }

  Future<void> _stopDetection() async {
    await _stopFrameStream();
    if (!mounted) {
      return;
    }
    setState(() {
      _isDetecting = false;
      _detections = [];
    });
  }

  Future<void> _startFrameStream() async {
    final camera = _camera;
    if (camera == null || _isFrameStreamActive) {
      return;
    }
    await camera.startImageStream(_onFrame);
    if (mounted) {
      setState(() => _isFrameStreamActive = true);
    } else {
      _isFrameStreamActive = true;
    }
  }

  Future<void> _stopFrameStream() async {
    final camera = _camera;
    if (camera == null || !_isFrameStreamActive) {
      return;
    }
    await camera.stopImageStream();
    if (mounted) {
      setState(() => _isFrameStreamActive = false);
    } else {
      _isFrameStreamActive = false;
    }
  }

  Future<void> _configureCameraForPreview() async {
    final camera = _camera;
    if (camera == null) {
      return;
    }

    try {
      await camera.setFlashMode(FlashMode.off);
    } catch (_) {}

    try {
      await camera.setFocusMode(FocusMode.auto);
      await camera.setFocusPoint(const Offset(0.5, 0.5));
    } catch (_) {}

    try {
      await camera.setExposureMode(ExposureMode.auto);
      await camera.setExposurePoint(const Offset(0.5, 0.5));
    } catch (_) {}
  }

  Future<void> _onFrame(CameraImage frame) async {
    _frameCounter++;
    if (_frameCounter % _frameSkip != 0) return;
    if (_isProcessing) return;
    final now = DateTime.now();
    if (_lastInferenceAt != null &&
        now.difference(_lastInferenceAt!) < _minInferenceGap) {
      return;
    }
    _isProcessing = true;
    _lastInferenceAt = now;
    try {
      await _stopFrameStream();
      final results = await _tflite.detectPotholes(frame);
      if (mounted &&
          (results.isNotEmpty || _detections.isNotEmpty)) {
        setState(() => _detections = results);
      }

      if (results.isEmpty) {
        return;
      }

      final best = results.reduce(
        (current, next) =>
            current.confidence >= next.confidence ? current : next,
      );

      if (best.confidence >= 0.35) {
        await _handleDetection(best);
      }
    } finally {
      _isProcessing = false;
      if (_isDetecting && _camera != null && _cameraReady) {
        await _startFrameStream();
      }
    }
  }

  Future<void> _handleDetection(DetectionResult det) async {
    final now = DateTime.now();
    if (_isSavingDetection) {
      return;
    }
    if (_lastReportAt != null &&
        now.difference(_lastReportAt!) < _reportCooldown) {
      return;
    }

    _isSavingDetection = true;
    try {
      final pos = _location.lastPosition;
      final saved = await _db.createAndSave(
        latitude: pos?.latitude ?? 0.0,
        longitude: pos?.longitude ?? 0.0,
        confidence: det.confidence,
        boundingBox: det.boundingBox,
      );

      if (saved != null) {
        _lastReportAt = now;
        if (mounted) {
          setState(() {
            _totalDetected++;
            _lastDanger = saved.dangerLevel;
            _lastConfidence = saved.confidence;
          });
        }
      }
    } finally {
      _isSavingDetection = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            _buildCamera(),
            _buildBoxes(),
            _buildCornerOverlay(),
            _buildScanLine(),
            _buildTopHUD(),
            _buildBottomHUD(),
          ],
        ),
      ),
    );
  }

  Widget _buildCamera() {
    if (!_cameraReady || _camera == null) {
      return Container(
        color: const Color(0xFF050D1A),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(
                  color: Color(0xFF4A9EFF), strokeWidth: 1.5),
              const SizedBox(height: 16),
              Text(
                _startupStatus.toUpperCase(),
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Color(0xFF4A9EFF),
                    fontSize: 11,
                    letterSpacing: 2),
              ),
              const SizedBox(height: 8),
              if (_startupError != null) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Text(
                    _startupError!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFFFF8A80),
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              GestureDetector(
                onTap: _initialise,
                child: Container(
                  margin: const EdgeInsets.only(top: 16),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 10),
                  decoration: BoxDecoration(
                    border: Border.all(color: const Color(0xFF4A9EFF)),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text('RETRY',
                      style: TextStyle(
                          color: Color(0xFF4A9EFF),
                          fontSize: 11,
                          letterSpacing: 2)),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return CameraPreview(_camera!);
  }

  Widget _buildBoxes() {
    if (_detections.isEmpty || _camera == null) return const SizedBox();
    return CustomPaint(
      painter: BoundingBoxPainter(
        detections: _detections,
        cameraPreviewSize: Size(
          _camera!.value.previewSize!.height,
          _camera!.value.previewSize!.width,
        ),
      ),
    );
  }

  Widget _buildCornerOverlay() {
    return Positioned.fill(
      child: CustomPaint(painter: _CornerPainter()),
    );
  }

  Widget _buildScanLine() {
    if (!_isDetecting) return const SizedBox();
    return AnimatedBuilder(
      animation: _scanCtrl,
      builder: (_, __) {
        final h = MediaQuery.of(context).size.height;
        return Positioned(
          top: _scanCtrl.value * h,
          left: 0,
          right: 0,
          child: Container(
            height: 2,
            color: const Color(0xFF4A9EFF).withOpacity(0.4),
          ),
        );
      },
    );
  }

  Widget _buildTopHUD() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        color: Colors.black.withOpacity(0.7),
        child: Row(
          children: [
            if (widget.showBackButton) ...[
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: const Icon(Icons.arrow_back_ios_new_rounded,
                    color: Color(0xFF4A9EFF), size: 20),
              ),
              const SizedBox(width: 12),
            ],
            const Text('THREAT SCANNER',
                style: TextStyle(
                    color: Color(0xFF4A9EFF),
                    fontSize: 13,
                    letterSpacing: 3,
                    fontWeight: FontWeight.bold)),
            const Spacer(),
            if (_isDetecting)
              AnimatedBuilder(
                animation: _pulseCtrl,
                builder: (_, __) => Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFFFF4444)
                            .withOpacity(_pulseCtrl.value),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Text('REC',
                        style: TextStyle(
                            color: Color(0xFFFF4444),
                            fontSize: 10,
                            letterSpacing: 2)),
                  ],
                ),
              ),
            const SizedBox(width: 12),
            Icon(
              Icons.gps_fixed_rounded,
              color: _location.lastPosition != null
                  ? const Color(0xFF00FF88)
                  : _locationReady
                      ? const Color(0xFFFFAA00)
                      : const Color(0xFFFF4444),
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomHUD() {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        color: Colors.black.withOpacity(0.8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildStatsRow(),
            const SizedBox(height: 12),
            _buildGpsRow(),
            const SizedBox(height: 12),
            _buildToggleButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsRow() {
    return Row(
      children: [
        _hudStat('DETECTED', '$_totalDetected', const Color(0xFF4A9EFF)),
        _divider(),
        _hudStat(
            'LAST RISK',
            _lastDanger?.label ?? '---',
            _lastDanger == null
                ? const Color(0xFF4A6699)
                : _lastDanger! == DangerLevel.high
                    ? const Color(0xFFFF4444)
                    : _lastDanger! == DangerLevel.medium
                        ? const Color(0xFFFFAA00)
                        : const Color(0xFF00FF88)),
        _divider(),
        _hudStat(
            'CONFIDENCE',
            _lastConfidence != null
                ? '${(_lastConfidence! * 100).toStringAsFixed(0)}%'
                : '---',
            const Color(0xFF4A9EFF)),
        _divider(),
        _hudStat(
            'STATUS',
            _isDetecting ? 'ACTIVE' : 'IDLE',
            _isDetecting
                ? const Color(0xFF00FF88)
                : const Color(0xFF4A6699)),
      ],
    );
  }

  Widget _hudStat(String label, String value, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(label,
              style: const TextStyle(
                  color: Color(0xFF4A6699),
                  fontSize: 8,
                  letterSpacing: 1)),
          const SizedBox(height: 2),
          Text(value,
              style: TextStyle(
                  color: color,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1)),
        ],
      ),
    );
  }

  Widget _divider() =>
      Container(width: 0.5, height: 24, color: const Color(0xFF1A3A6E));

  Widget _buildGpsRow() {
    final lat = _location.latitude.toStringAsFixed(5);
    final lng = _location.longitude.toStringAsFixed(5);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.location_on_rounded,
            color: Color(0xFF4A6699), size: 12),
        const SizedBox(width: 4),
        Text('LAT: $lat  •  LNG: $lng',
            style: const TextStyle(
                color: Color(0xFF4A6699),
                fontSize: 9,
                letterSpacing: 1)),
      ],
    );
  }

  Widget _buildToggleButton() {
    final isActive = _isDetecting;
    final canScan = _cameraReady && _modelReady && _startupError == null;
    final label = isActive
        ? 'TERMINATE SCAN'
        : canScan
            ? 'DEPLOY SCANNER'
            : _startupError != null
                ? 'RETRY SETUP'
                : _cameraReady
                    ? 'LOADING DETECTOR'
                    : 'STARTING CAMERA';
    return GestureDetector(
      onTap: isActive
          ? _toggleDetection
          : canScan
              ? _toggleDetection
              : _initialise,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: isActive
              ? const Color(0xFF250A0A)
              : canScan
                  ? const Color(0xFF0A2550)
                  : const Color(0xFF091321),
          border: Border.all(
              color: isActive
                  ? const Color(0xFFFF4444)
                  : canScan
                      ? const Color(0xFF4A9EFF)
                      : const Color(0xFF4A6699)),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isActive
                  ? Icons.stop_circle_rounded
                  : canScan
                      ? Icons.play_circle_rounded
                      : Icons.sync_rounded,
              color: isActive
                  ? const Color(0xFFFF4444)
                  : canScan
                      ? const Color(0xFF4A9EFF)
                      : const Color(0xFF4A6699),
              size: 20,
            ),
            const SizedBox(width: 10),
            Text(
              label,
              style: TextStyle(
                  color: isActive
                      ? const Color(0xFFFF4444)
                      : canScan
                          ? const Color(0xFF4A9EFF)
                          : const Color(0xFF4A6699),
                  fontSize: 13,
                  letterSpacing: 4,
                  fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  void _failStartup(String message) {
    _reportStartupIssue(message);
  }

  void _reportStartupIssue(String message, {bool keepCameraReady = false}) {
    if (!mounted) {
      return;
    }
    setState(() {
      _cameraReady = keepCameraReady ? _cameraReady : false;
      _modelReady = keepCameraReady ? _modelReady : false;
      _startupError = message;
      _startupStatus = keepCameraReady
          ? 'Camera ready. Scanner setup needs attention.'
          : 'Scanner setup needs attention.';
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xFFFF4444),
      ),
    );
  }
}

class _CornerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF4A9EFF).withOpacity(0.6)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const len = 24.0;
    final corners = [
      [Offset(24, 24), Offset(24 + len, 24), Offset(24, 24 + len)],
      [
        Offset(size.width - 24, 24),
        Offset(size.width - 24 - len, 24),
        Offset(size.width - 24, 24 + len)
      ],
      [
        Offset(24, size.height - 24),
        Offset(24 + len, size.height - 24),
        Offset(24, size.height - 24 - len)
      ],
      [
        Offset(size.width - 24, size.height - 24),
        Offset(size.width - 24 - len, size.height - 24),
        Offset(size.width - 24, size.height - 24 - len)
      ],
    ];
    for (final c in corners) {
      canvas.drawLine(c[0], c[1], paint);
      canvas.drawLine(c[0], c[2], paint);
    }
  }

  @override
  bool shouldRepaint(_) => false;
}
