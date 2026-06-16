// widgets/bounding_box_painter.dart
// CustomPainter that draws detection boxes over the camera preview.

import 'package:flutter/material.dart';
import '../models/pothole_model.dart';
import '../services/tflite_service.dart';

class BoundingBoxPainter extends CustomPainter {
  final List<DetectionResult> detections;
  final Size cameraPreviewSize;

  BoundingBoxPainter({
    required this.detections,
    required this.cameraPreviewSize,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (detections.isEmpty) return;

    final scaleX = size.width / cameraPreviewSize.width;
    final scaleY = size.height / cameraPreviewSize.height;

    for (final det in detections) {
      final level = PotholeDetection.calculateDangerLevel(det.boundingBox);
      final color = _dangerColor(level);

      final rect = Rect.fromLTRB(
        det.boundingBox.x1 * scaleX,
        det.boundingBox.y1 * scaleY,
        det.boundingBox.x2 * scaleX,
        det.boundingBox.y2 * scaleY,
      );

      // ── Box stroke ──────────────────────────────────
      final boxPaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0;
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(4)),
        boxPaint,
      );

      // ── Corner accents ───────────────────────────────
      _drawCorners(canvas, rect, color);

      // ── Label badge ──────────────────────────────────
      _drawLabel(
        canvas,
        rect,
        color,
        level.label,
        det.confidence,
      );
    }
  }

  void _drawCorners(Canvas canvas, Rect rect, Color color) {
    const len = 16.0;
    const width = 4.0;
    final p = Paint()
      ..color = color
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;

    // Top-left
    canvas
      ..drawLine(rect.topLeft, rect.topLeft + const Offset(len, 0), p)
      ..drawLine(rect.topLeft, rect.topLeft + const Offset(0, len), p)
      // Top-right
      ..drawLine(rect.topRight, rect.topRight + const Offset(-len, 0), p)
      ..drawLine(rect.topRight, rect.topRight + const Offset(0, len), p)
      // Bottom-left
      ..drawLine(rect.bottomLeft, rect.bottomLeft + const Offset(len, 0), p)
      ..drawLine(rect.bottomLeft, rect.bottomLeft + const Offset(0, -len), p)
      // Bottom-right
      ..drawLine(rect.bottomRight, rect.bottomRight + const Offset(-len, 0), p)
      ..drawLine(rect.bottomRight, rect.bottomRight + const Offset(0, -len), p);
  }

  void _drawLabel(
    Canvas canvas,
    Rect rect,
    Color color,
    String level,
    double confidence,
  ) {
    final label = 'Pothole $level  ${(confidence * 100).toStringAsFixed(0)}%';

    final tp = TextPainter(
      text: TextSpan(
        text: label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    const pad = 5.0;
    final badgeRect = Rect.fromLTWH(
      rect.left,
      rect.top - tp.height - pad * 2,
      tp.width + pad * 2,
      tp.height + pad * 2,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(badgeRect, const Radius.circular(4)),
      Paint()..color = color.withValues(alpha: 0.85),
    );

    tp.paint(canvas, Offset(rect.left + pad, rect.top - tp.height - pad));
  }

  Color _dangerColor(DangerLevel level) {
    switch (level) {
      case DangerLevel.low:
        return const Color(0xFF4CAF50);
      case DangerLevel.medium:
        return const Color(0xFFFF9800);
      case DangerLevel.high:
        return const Color(0xFFF44336);
    }
  }

  @override
  bool shouldRepaint(BoundingBoxPainter old) => old.detections != detections;
}
