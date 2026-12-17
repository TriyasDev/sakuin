import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/models/transaction_model.dart';
import '../models/statistics_data.dart';
import 'stats_card.dart';

/// Card alokasi pengeluaran: donut chart flat + legenda kategori.
class ExpenseAllocationCard extends StatelessWidget {
  final List<CategoryShare> categories;

  const ExpenseAllocationCard({super.key, required this.categories});

  static const _alphas = [1.0, 0.7, 0.45, 0.25];

  static Color _segmentColor(ColorScheme cs, int index) =>
      cs.primary.withValues(alpha: _alphas[index % _alphas.length]);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final total = categories.fold<int>(0, (sum, c) => sum + c.amount);

    final donut = _Donut(categories: categories, total: total);
    final legend = _Legend(categories: categories, total: total);

    return StatsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Alokasi Pengeluaran',
            style: tt.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: cs.onSurface,
            ),
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, box) {
              if (box.maxWidth >= 300) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    donut,
                    const SizedBox(width: 16),
                    Expanded(child: legend),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(child: donut),
                  const SizedBox(height: 16),
                  legend,
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _Donut extends StatelessWidget {
  final List<CategoryShare> categories;
  final int total;

  const _Donut({required this.categories, required this.total});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return SizedBox(
      width: 124,
      height: 124,
      child: Stack(
        alignment: Alignment.center,
        children: [
          PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 46,
              startDegreeOffset: -90,
              borderData: FlBorderData(show: false),
              pieTouchData: PieTouchData(enabled: false),
              sections: [
                for (var i = 0; i < categories.length; i++)
                  PieChartSectionData(
                    value: categories[i].amount.toDouble(),
                    color: ExpenseAllocationCard._segmentColor(cs, i),
                    radius: 14,
                    showTitle: false,
                  ),
              ],
            ),
          ),
          SizedBox(
            width: 80,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Total',
                  style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    formatRupiahMillions(total),
                    maxLines: 1,
                    style: tt.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: cs.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final List<CategoryShare> categories;
  final int total;

  const _Legend({required this.categories, required this.total});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < categories.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          Row(
            children: [
              StatsDot(color: ExpenseAllocationCard._segmentColor(cs, i)),
              const SizedBox(width: 8),
              Icon(categories[i].icon, size: 15, color: cs.onSurfaceVariant),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  categories[i].name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: cs.onSurface,
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 29, top: 2),
            child: Text(
              '${(categories[i].amount * 100 / total).round()}% • '
              '${formatRupiahMillions(categories[i].amount)}',
              style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ),
        ],
      ],
    );
  }
}
