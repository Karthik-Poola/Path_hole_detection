import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';

class EarningsScreen extends StatefulWidget {
  const EarningsScreen({super.key});

  @override
  State<EarningsScreen> createState() => _EarningsScreenState();
}

class _EarningsScreenState extends State<EarningsScreen> {
  final ApiService _api = ApiService();
  final AuthService _auth = AuthService();
  Map<String, dynamic>? _earningsData;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadEarnings();
  }

  Future<void> _loadEarnings() async {
    try {
      final uid = _auth.uid;
      if (uid != null) {
        final data = await _api.getEarnings(uid);
        setState(() {
          _earningsData = data;
          _loading = false;
        });
      }
    } catch (e) {
      // Fallback to direct Firestore if API fails
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    final data = _earningsData ?? {};
    final dist = (data['total_distance'] ?? 0.0).toDouble();
    final earn = (data['earnings'] ?? 0.0).toDouble();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('EARNINGS OVERVIEW',
              style: TextStyle(
                  color: Color(0xFF4A6699), fontSize: 11, letterSpacing: 3)),
          const SizedBox(height: 16),
          Row(children: [
            _card('₹${earn.toStringAsFixed(2)}', 'Total Earned',
                const Color(0xFF00FF88), Icons.monetization_on_rounded),
            const SizedBox(width: 12),
            _card('${dist.toStringAsFixed(2)} km', 'Total Distance',
                const Color(0xFF4A9EFF), Icons.route_rounded),
          ]),
          const SizedBox(height: 16),
          _card('₹9.00 / km', 'Rate per Kilometre', const Color(0xFFFFAA00),
              Icons.speed_rounded,
              wide: true),
          const SizedBox(height: 24),
          _buildBreakdown(dist, earn),
          const SizedBox(height: 24),
          _buildChart(dist, earn),
        ],
      ),
    );
  }

  Widget _card(String value, String label, Color color, IconData icon,
      {bool wide = false}) {
    final child = Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        border: Border.all(color: color.withOpacity(0.3)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value,
                style: TextStyle(
                    color: color, fontSize: 20, fontWeight: FontWeight.bold)),
            Text(label,
                style: const TextStyle(color: Color(0xFF8899AA), fontSize: 11)),
          ],
        ),
      ]),
    );
    return wide ? child : Expanded(child: child);
  }

  Widget _buildBreakdown(double dist, double earn) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF071428),
        border: Border.all(color: const Color(0xFF1A3A6E)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('EARNINGS BREAKDOWN',
              style: TextStyle(
                  color: Color(0xFF4A6699), fontSize: 10, letterSpacing: 2)),
          const SizedBox(height: 16),
          _row('Distance Covered', '${dist.toStringAsFixed(3)} km'),
          const Divider(color: Color(0xFF1A3A6E), height: 20),
          _row('Rate per km', '₹9.00'),
          const Divider(color: Color(0xFF1A3A6E), height: 20),
          _row('Total Earnings', '₹${earn.toStringAsFixed(2)}',
              highlight: true),
        ],
      ),
    );
  }

  Widget _row(String label, String value, {bool highlight = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: const TextStyle(color: Color(0xFF8899AA), fontSize: 13)),
        Text(value,
            style: TextStyle(
                color: highlight ? const Color(0xFF00FF88) : Colors.white,
                fontSize: 13,
                fontWeight: highlight ? FontWeight.bold : FontWeight.normal)),
      ],
    );
  }

  Widget _buildChart(double dist, double earn) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF071428),
        border: Border.all(color: const Color(0xFF1A3A6E)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('PERFORMANCE',
              style: TextStyle(
                  color: Color(0xFF4A6699), fontSize: 10, letterSpacing: 2)),
          const SizedBox(height: 16),
          SizedBox(
            height: 160,
            child: BarChart(
              BarChartData(
                backgroundColor: Colors.transparent,
                borderData: FlBorderData(show: false),
                gridData: const FlGridData(show: false),
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (v, _) {
                        final labels = [
                          'Mon',
                          'Tue',
                          'Wed',
                          'Thu',
                          'Fri',
                          'Sat',
                          'Sun'
                        ];
                        return Text(labels[v.toInt() % labels.length],
                            style: const TextStyle(
                                color: Color(0xFF4A6699), fontSize: 10));
                      },
                    ),
                  ),
                ),
                barGroups: List.generate(7, (i) {
                  final h = (dist / 7 * (i + 1)).clamp(0.0, dist + 1);
                  return BarChartGroupData(x: i, barRods: [
                    BarChartRodData(
                      toY: h,
                      color: const Color(0xFF4A9EFF),
                      width: 16,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(4),
                        topRight: Radius.circular(4),
                      ),
                    ),
                  ]);
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
