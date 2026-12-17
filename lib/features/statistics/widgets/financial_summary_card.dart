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

    return StatsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Kondisi Finansial',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: positive.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${data.healthLabel} • ${data.healthScore}/100',
                  style: tt.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: positive,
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
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatRupiah(data.net, withSign: true, positive: data.net >= 0),
              maxLines: 1,
              style: tt.headlineMedium?.copyWith(
                fontSize: 30,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.8,
                color: cs.onSurface,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _FlowStat(
                  label: 'Pemasukan',
                  amount: formatRupiah(data.income),
                  dotColor: positive,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _FlowStat(
                  label: 'Pengeluaran',
                  amount: formatRupiah(data.expense),
                  dotColor: cs.error,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FlowStat extends StatelessWidget {
  final String label;
  final String amount;
  final Color dotColor;

  const _FlowStat({
    required this.label,
    required this.amount,
    required this.dotColor,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            StatsDot(color: dotColor),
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
          alignment: Alignment.centerLeft,
          child: Text(
            amount,
            maxLines: 1,
            style: tt.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
              color: cs.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}
