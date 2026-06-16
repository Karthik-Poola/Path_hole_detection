// models/pothole_model.dart
// Data model for a detected pothole

import 'package:cloud_firestore/cloud_firestore.dart';

enum DangerLevel { low, medium, high }

extension DangerLevelExtension on DangerLevel {
  String get label {
    switch (this) {
      case DangerLevel.low:
        return 'LOW';
      case DangerLevel.medium:
        return 'MEDIUM';
      case DangerLevel.high:
        return 'HIGH';
    }
  }

  // Colour hex strings used across the UI
  String get colorHex {
    switch (this) {
      case DangerLevel.low:
        return '#4CAF50'; // green
      case DangerLevel.medium:
        return '#FF9800'; // orange
      case DangerLevel.high:
        return '#F44336'; // red
    }
  }
}

class BoundingBox {
  final double x1, y1, x2, y2;

  const BoundingBox({
    required this.x1,
    required this.y1,
    required this.x2,
    required this.y2,
  });

  double get width => x2 - x1;
  double get height => y2 - y1;
  double get area => width * height;

  Map<String, dynamic> toMap() => {
        'x1': x1,
        'y1': y1,
        'x2': x2,
        'y2': y2,
        'width': width,
        'height': height,
        'area': area,
      };
}

class PotholeDetection {
  final String id;
  final double latitude;
  final double longitude;
  final DangerLevel dangerLevel;
  final double confidence;
  final DateTime timestamp;
  final BoundingBox boundingBox;

  PotholeDetection({
    required this.id,
    required this.latitude,
    required this.longitude,
    required this.dangerLevel,
    required this.confidence,
    required this.timestamp,
    required this.boundingBox,
  });

  // ── Danger level from bounding-box area ──────────────
  static DangerLevel calculateDangerLevel(BoundingBox box) {
    final area = box.area;
    if (area < 5000) return DangerLevel.low;
    if (area < 15000) return DangerLevel.medium;
    return DangerLevel.high;
  }

  // ── Firestore serialisation ───────────────────────────
  Map<String, dynamic> toFirestore() => {
        'latitude': latitude,
        'longitude': longitude,
        'danger_level': dangerLevel.label,
        'confidence': confidence,
        'timestamp': Timestamp.fromDate(timestamp),
        'bounding_box': boundingBox.toMap(),
      };

  factory PotholeDetection.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final d = doc.data()!;
    final ts = d['timestamp'] as Timestamp;
    final bb = d['bounding_box'] as Map<String, dynamic>;

    DangerLevel level;
    switch ((d['danger_level'] as String).toUpperCase()) {
      case 'HIGH':
        level = DangerLevel.high;
        break;
      case 'MEDIUM':
        level = DangerLevel.medium;
        break;
      default:
        level = DangerLevel.low;
    }

    return PotholeDetection(
      id: doc.id,
      latitude: (d['latitude'] as num).toDouble(),
      longitude: (d['longitude'] as num).toDouble(),
      dangerLevel: level,
      confidence: (d['confidence'] as num).toDouble(),
      timestamp: ts.toDate(),
      boundingBox: BoundingBox(
        x1: (bb['x1'] as num).toDouble(),
        y1: (bb['y1'] as num).toDouble(),
        x2: (bb['x2'] as num).toDouble(),
        y2: (bb['y2'] as num).toDouble(),
      ),
    );
  }
}
