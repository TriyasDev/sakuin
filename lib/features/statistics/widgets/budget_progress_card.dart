import 'package:material_ui/material_ui.dart';

import '../../../shared/models/transaction_model.dart';
import '../models/statistics_data.dart';
import 'stats_card.dart';

/// Card "Anggaran Bulanan" dengan progress bar flat.
class BudgetProgressCard extends StatelessWidget {
  final StatisticsData data;

  const BudgetProgressCard({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final over = data.budgetUsed > data.budgetLimit;

    return StatsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Anggaran Bulanan',
            style: tt.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: cs.onSurface,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'Sisa ${formatRupiah(data.budgetRemaining)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: over ? cs.error : cs.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${data.budgetPercent}% terpakai',
                style: tt.labelMedium?.copyWith(color: cs.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: data.budgetRatio,
              minHeight: 10,
              backgroundColor: cs.primary.withValues(alpha: 0.12),
              valueColor: AlwaysStoppedAnimation<Color>(
                over ? cs.error : cs.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
