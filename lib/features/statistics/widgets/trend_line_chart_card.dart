import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/models/transaction_model.dart';
import '../models/statistics_data.dart';
import 'stats_card.dart';

/// Card tren pemasukan vs pengeluaran (line chart fl_chart).
class TrendLineChartCard extends StatelessWidget {
  final List<TrendPoint> points;

  const TrendLineChartCard({super.key, required this.points});

  /// Jarak garis grid yang bulat (1, 2, 5 x 10^n) untuk nilai berapa pun.
  static double _step(int max) {
    if (max <= 0) return 25000;
    final raw = max / 4;
    final magnitude = math
        .pow(10, (math.log(raw) / math.ln10).floor())
        .toDouble();
    for (final n in [1, 2, 5]) {
      if (raw <= n * magnitude) return n * magnitude;
    }
    return 10 * magnitude;
  }

  LineChartBarData _bar(List<int> values, Color color) => LineChartBarData(
    spots: [
      for (var i = 0; i < values.length; i++)
        FlSpot(i.toDouble(), values[i].toDouble()),
    ],
    isCurved: true,
    curveSmoothness: 0.2,
    preventCurveOverShooting: true,
    barWidth: 2,
    color: color,
  );

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final positive = statsPositiveColor(context);
    final axis = tt.labelSmall?.copyWith(color: cs.onSurfaceVariant);

    final max = points.fold<int>(
      0,
      (m, p) => math.max(m, math.max(p.income, p.expense)),
    );
    final step = _step(max);
    final maxY = math.max(1, (max / step).ceil()) * step;
    final last = points.last;

    Widget legend(String label, Color color) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        StatsDot(color: color),
        const SizedBox(width: 6),
        Text(label, style: axis),
      ],
    );

    return StatsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Tren Pemasukan vs Pengeluaran',
            style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 16,
            children: [
              legend('Pemasukan', cs.primary),
              legend('Pengeluaran', cs.error),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 190,
            child: LineChart(
              LineChartData(
                minX: 0,
                maxX: (points.length - 1).toDouble(),
                minY: 0,
                maxY: maxY,
                lineTouchData: const LineTouchData(enabled: false),
                borderData: FlBorderData(show: false),
                gridData: FlGridData(
                  drawVerticalLine: false,
                  horizontalInterval: step,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: cs.outlineVariant.withValues(alpha: 0.6),
                    strokeWidth: 1,
                  ),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(),
                  rightTitles: const AxisTitles(),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 52,
                      interval: step,
                      getTitlesWidget: (value, meta) => Text(
                        formatRupiahCompact(value.toInt()).substring(3),
                        style: axis,
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      interval: 1,
                      getTitlesWidget: (value, meta) {
                        final i = value.toInt();
                        if (i < 0 || i >= points.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(points[i].label, style: axis),
                        );
                      },
                    ),
                  ),
                ),
                lineBarsData: [
                  _bar([for (final p in points) p.income], cs.primary),
                  _bar([for (final p in points) p.expense], cs.error),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: Text('Selisih ${last.label}', style: axis)),
              Text(
                formatRupiah(
                  last.difference,
                  withSign: true,
                  positive: last.difference >= 0,
                ),
                style: tt.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: last.difference >= 0 ? positive : cs.error,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
