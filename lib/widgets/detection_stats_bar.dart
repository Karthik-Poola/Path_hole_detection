// widgets/detection_stats_bar.dart
// Bottom HUD that shows live detection metrics during scanning.

import 'package:flutter/material.dart';
import '../models/pothole_model.dart';

class DetectionStatsBar extends StatelessWidget {
  final int totalDetected;
  final DangerLevel? lastDanger;
  final double? lastConfidence;
  final bool isDetecting;

  const DetectionStatsBar({
    super.key,
    required this.totalDetected,
    this.lastDanger,
    this.lastConfidence,
    required this.isDetecting,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _statTile('DETECTED', '$totalDetected', Colors.white),
          _divider(),
          _statTile(
            'LAST DANGER',
            lastDanger?.label ?? '—',
            lastDanger == null ? Colors.white38 : _dangerColor(lastDanger!),
          ),
          _divider(),
          _statTile(
            'CONFIDENCE',
            lastConfidence != null
                ? '${(lastConfidence! * 100).toStringAsFixed(0)}%'
                : '—',
            Colors.white,
          ),
          _divider(),
          _statusDot(isDetecting),
        ],
      ),
    );
  }

  Widget _statTile(String label, String value, Color valueColor) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label,
            style: const TextStyle(
                color: Colors.white54, fontSize: 9, letterSpacing: 1)),
        const SizedBox(height: 2),
        Text(value,
            style: TextStyle(
                color: valueColor, fontSize: 14, fontWeight: FontWeight.w700)),
      ],
    );
  }

  Widget _divider() => Container(
        width: 1,
        height: 28,
        color: Colors.white12,
      );

  Widget _statusDot(bool active) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('STATUS',
            style: TextStyle(
                color: Colors.white54, fontSize: 9, letterSpacing: 1)),
        const SizedBox(height: 4),
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: active ? const Color(0xFF4CAF50) : Colors.red,
            shape: BoxShape.circle,
            boxShadow: active
                ? [
                    BoxShadow(
                        color: const Color(0xFF4CAF50).withValues(alpha: 0.6),
                        blurRadius: 6,
                        spreadRadius: 1)
                  ]
                : [],
          ),
        ),
      ],
    );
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
}
