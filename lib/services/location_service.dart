// services/location_service.dart
// Wraps geolocator for easy GPS access with permission handling.

import 'package:geolocator/geolocator.dart';

class LocationService {
  Position? _lastPosition;

  Position? get lastPosition => _lastPosition;

  // ── Permission + initialisation ──────────────────────
  Future<bool> requestPermissions() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return false;

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return false;
    }
    if (permission == LocationPermission.deniedForever) return false;
    return true;
  }

  // ── Single shot fetch ────────────────────────────────
  Future<Position?> getCurrentLocation() async {
    try {
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 5),
      );
      _lastPosition = pos;
      return pos;
    } catch (_) {
      return _lastPosition; // return last known if fetch fails
    }
  }

  // ── Continuous stream (used while detection is active) ─
  Stream<Position> positionStream() {
    return Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 2, // update every 2 m
      ),
    ).map((pos) {
      _lastPosition = pos;
      return pos;
    });
  }

  // ── Convenience getters ──────────────────────────────
  double get latitude  => _lastPosition?.latitude  ?? 0.0;
  double get longitude => _lastPosition?.longitude ?? 0.0;
}
