import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/pothole_model.dart';
import '../services/firestore_service.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String _filter = 'ALL';
  final List<String> _filters = ['ALL', 'HIGH', 'MEDIUM', 'LOW'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF050D1A),
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(),
            _buildFilterBar(),
            Expanded(child: _buildList()),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: const BoxDecoration(
        color: Color(0xFF071428),
        border:
            Border(bottom: BorderSide(color: Color(0xFF1A3A6E), width: 0.5)),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: const Icon(Icons.arrow_back_ios_new_rounded,
                color: Color(0xFF4A9EFF), size: 20),
          ),
          const SizedBox(width: 12),
          const Text('THREAT LOG',
              style: TextStyle(
                  color: Color(0xFF4A9EFF),
                  fontSize: 13,
                  letterSpacing: 3,
                  fontWeight: FontWeight.bold)),
          const Spacer(),
          StreamBuilder<List<PotholeDetection>>(
            stream: FirestoreService().potholeStream(),
            builder: (_, snap) => Text(
              '${snap.data?.length ?? 0} RECORDS',
              style: const TextStyle(
                  color: Color(0xFF4A6699), fontSize: 10, letterSpacing: 1),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: const Color(0xFF071428),
      child: Row(
        children: _filters.map((f) {
          final selected = _filter == f;
          final color = f == 'HIGH'
              ? const Color(0xFFFF4444)
              : f == 'MEDIUM'
                  ? const Color(0xFFFFAA00)
                  : f == 'LOW'
                      ? const Color(0xFF00FF88)
                      : const Color(0xFF4A9EFF);
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _filter = f),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 3),
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(
                  color: selected
                      ? color.withValues(alpha: 0.15)
                      : Colors.transparent,
                  border: Border.all(
                      color: selected ? color : const Color(0xFF1A3A6E)),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Center(
                  child: Text(f,
                      style: TextStyle(
                          color: selected ? color : const Color(0xFF4A6699),
                          fontSize: 9,
                          letterSpacing: 1,
                          fontWeight:
                              selected ? FontWeight.bold : FontWeight.normal)),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildList() {
    return StreamBuilder<List<PotholeDetection>>(
      stream: FirestoreService().potholeStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(
                color: Color(0xFF4A9EFF), strokeWidth: 1.5),
          );
        }
        var items = snapshot.data ?? [];
        if (_filter != 'ALL') {
          items = items.where((d) => d.dangerLevel.label == _filter).toList();
        }
        if (items.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.search_off_rounded,
                    color: Color(0xFF1A3A6E), size: 48),
                const SizedBox(height: 12),
                Text('NO $_filter THREATS DETECTED',
                    style: const TextStyle(
                        color: Color(0xFF4A6699),
                        fontSize: 11,
                        letterSpacing: 2)),
              ],
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: items.length,
          itemBuilder: (_, i) => _ThreatCard(detection: items[i]),
        );
      },
    );
  }
}

class _ThreatCard extends StatelessWidget {
  final PotholeDetection detection;
  const _ThreatCard({required this.detection});

  @override
  Widget build(BuildContext context) {
    final isHigh = detection.dangerLevel == DangerLevel.high;
    final isMed = detection.dangerLevel == DangerLevel.medium;
    final color = isHigh
        ? const Color(0xFFFF4444)
        : isMed
            ? const Color(0xFFFFAA00)
            : const Color(0xFF00FF88);
    final fmt = DateFormat('dd-MM-yyyy  HH:mm');

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF071428),
        border: Border(left: BorderSide(color: color, width: 2)),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                border: Border.all(color: color.withOpacity(0.3)),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(_icon(detection.dangerLevel), color: color, size: 18),
                  const SizedBox(height: 2),
                  Text(detection.dangerLevel.label.substring(0, 3),
                      style: TextStyle(
                          color: color,
                          fontSize: 7,
                          letterSpacing: 1,
                          fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('SECTOR ${detection.dangerLevel.label}',
                          style: TextStyle(
                              color: color,
                              fontSize: 10,
                              letterSpacing: 1,
                              fontWeight: FontWeight.bold)),
                      const Spacer(),
                      Text(
                          'CONF: ${(detection.confidence * 100).toStringAsFixed(0)}%',
                          style: const TextStyle(
                              color: Color(0xFF4A6699),
                              fontSize: 9,
                              letterSpacing: 1)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.location_on_rounded,
                          color: Color(0xFF4A6699), size: 11),
                      const SizedBox(width: 3),
                      Text(
                          '${detection.latitude.toStringAsFixed(5)}, ${detection.longitude.toStringAsFixed(5)}',
                          style: const TextStyle(
                              color: Color(0xFF4A9EFF),
                              fontSize: 10,
                              letterSpacing: 0.5)),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      const Icon(Icons.access_time_rounded,
                          color: Color(0xFF4A6699), size: 11),
                      const SizedBox(width: 3),
                      Text(fmt.format(detection.timestamp),
                          style: const TextStyle(
                              color: Color(0xFF4A6699),
                              fontSize: 9,
                              letterSpacing: 0.5)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _icon(DangerLevel l) {
    switch (l) {
      case DangerLevel.high:
        return Icons.warning_rounded;
      case DangerLevel.medium:
        return Icons.report_problem_rounded;
      case DangerLevel.low:
        return Icons.check_circle_rounded;
    }
  }
}
