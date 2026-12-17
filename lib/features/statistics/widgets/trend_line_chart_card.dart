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

  static const _step = 5000000; // 5 jt per garis grid

  LineChartBarData _bar(List<int> values, Color color, Color dotBorder) {
    final lastX = (values.length - 1).toDouble();
    return LineChartBarData(
      spots: [
        for (var i = 0; i < values.length; i++)
          FlSpot(i.toDouble(), values[i] / 1000000),
      ],
      isCurved: true,
      curveSmoothness: 0.2,
      preventCurveOverShooting: true,
      barWidth: 2,
      color: color,
      dotData: FlDotData(
        show: true,
        checkToShowDot: (spot, _) => spot.x == lastX,
        getDotPainter: (spot, percent, bar, index) => FlDotCirclePainter(
          radius: 4,
          color: color,
          strokeWidth: 2,
          strokeColor: dotBorder,
        ),
      ),
      belowBarData: BarAreaData(show: false),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final positive = statsPositiveColor(context);

    final maxValue = points.fold<int>(
      0,
      (m, p) => math.max(m, math.max(p.income, p.expense)),
    );
    final maxY = ((maxValue ~/ _step) + 1) * 5.0;
    final last = points.last;
    final axisStyle = tt.labelSmall?.copyWith(color: cs.onSurfaceVariant);

    return StatsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Tren Pemasukan vs Pengeluaran',
            style: tt.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: cs.onSurface,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              StatsDot(color: cs.primary),
              const SizedBox(width: 6),
              Text(
                'Pemasukan',
                style: tt.labelMedium?.copyWith(color: cs.onSurfaceVariant),
              ),
              const SizedBox(width: 16),
              StatsDot(color: cs.error),
              const SizedBox(width: 6),
              Text(
                'Pengeluaran',
                style: tt.labelMedium?.copyWith(color: cs.onSurfaceVariant),
              ),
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
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 5,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: cs.outlineVariant.withValues(alpha: 0.6),
                    strokeWidth: 1,
                  ),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 38,
                      interval: 5,
                      getTitlesWidget: (value, meta) =>
                          Text('${value.toInt()} jt', style: axisStyle),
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
                          child: Text(points[i].label, style: axisStyle),
                        );
                      },
                    ),
                  ),
                ),
                lineBarsData: [
                  _bar([for (final p in points) p.income], cs.primary, cs.surface),
                  _bar([for (final p in points) p.expense], cs.error, cs.surface),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Selisih ${last.label}',
                  style: tt.labelMedium?.copyWith(color: cs.onSurfaceVariant),
                ),
              ),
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
