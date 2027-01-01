import 'package:material_ui/material_ui.dart';

import '../../../shared/models/transaction_model.dart';
import '../models/statistics_data.dart';
import 'stats_card.dart';

/// Card "Kondisi Finansial": skor, arus kas bersih, pemasukan & pengeluaran.
class FinancialSummaryCard extends StatelessWidget {
  final StatisticsData data;

  const FinancialSummaryCard({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final positive = statsPositiveColor(context);
    final empty = data.income == 0 && data.expense == 0;
    final badge = empty
        ? cs.onSurfaceVariant
        : data.healthScore >= 50
        ? positive
        : cs.error;

    Widget flow(String label, int amount, Color color) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StatsDot(color: color),
              const SizedBox(width: 6),
              Text(
                label,
                style: tt.labelMedium?.copyWith(color: cs.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              formatRupiah(amount),
              style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    return StatsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Kondisi Finansial',
                  style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: badge.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  empty
                      ? data.healthLabel
                      : '${data.healthLabel} • ${data.healthScore}/100',
                  style: tt.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: badge,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Arus Kas Bersih',
            style: tt.labelMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              formatRupiah(data.net, withSign: true, positive: data.net >= 0),
              style: tt.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              flow('Pemasukan', data.income, positive),
              const SizedBox(width: 12),
              flow('Pengeluaran', data.expense, cs.error),
            ],
          ),
        ],
      ),
    );
  }
}
