import 'package:material_ui/material_ui.dart';

import '../../../shared/models/transaction_model.dart';
import '../../budget/models/budget_model.dart';
import '../../budget/screens/budget_screen.dart';
import '../../transaction/providers/transaction_scope.dart';
import '../models/statistics_data.dart';
import '../widgets/budget_progress_card.dart';
import '../widgets/expense_allocation_card.dart';
import '../widgets/financial_summary_card.dart';
import '../widgets/statistics_header.dart';
import '../widgets/stats_card.dart';
import '../widgets/trend_line_chart_card.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  // 12 bulan terakhir, terbaru di atas.
  final _months = [
    for (var i = 0; i < 12; i++)
      DateTime(DateTime.now().year, DateTime.now().month - i),
  ];
  late DateTime _month = _months.first;
  StatsPeriod _period = StatsPeriod.monthly;

  void _openBudget() =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const BudgetScreen()));

  @override
  Widget build(BuildContext context) {
    final tx = TransactionScope.of(context);
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final data = StatisticsData.from(tx.items, tx.budget, _month, _period);
    final bottomPadding = MediaQuery.paddingOf(context).bottom + 112;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: EdgeInsets.fromLTRB(16, 16, 16, bottomPadding),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              StatisticsHeader(
                month: _month,
                availableMonths: _months,
                onMonthChanged: (m) => setState(() => _month = m),
                period: _period,
                onPeriodChanged: (p) => setState(() => _period = p),
              ),
              const SizedBox(height: 8),
              Text(
                data.rangeLabel,
                textAlign: TextAlign.center,
                style: tt.labelMedium?.copyWith(color: cs.onSurfaceVariant),
              ),
              const SizedBox(height: 12),
              FinancialSummaryCard(data: data),
              const SizedBox(height: 16),
              TrendLineChartCard(points: data.trend),
              const SizedBox(height: 16),
              if (data.categories.isEmpty)
                const StatsCard(
                  child: Text('Belum ada pengeluaran pada periode ini.'),
                )
              else ...[
                ExpenseAllocationCard(categories: data.categories),
                const SizedBox(height: 16),
                _GroupCard(groups: data.groups),
              ],
              // Anggaran bersifat bulanan.
              if (_period == StatsPeriod.monthly) ...[
                const SizedBox(height: 16),
                if (data.budgetLimit == 0)
                  StatsCard(
                    child: TextButton(
                      onPressed: _openBudget,
                      child: const Text('Atur anggaran bulanan'),
                    ),
                  )
                else
                  GestureDetector(
                    onTap: _openBudget,
                    child: BudgetProgressCard(data: data),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Porsi pengeluaran Pokok dibanding Sekunder.
class _GroupCard extends StatelessWidget {
  final Map<BudgetGroup, int> groups;
  const _GroupCard({required this.groups});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final total = groups.values.fold<int>(0, (sum, v) => sum + v);

    return StatsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pokok dan Sekunder',
            style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          for (final group in BudgetGroup.values) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: Text(group.label, style: tt.bodySmall)),
                Text(
                  '${total == 0 ? 0 : (groups[group]! * 100 / total).round()}% • '
                  '${formatRupiah(groups[group]!)}',
                  style: tt.labelMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: total == 0 ? 0 : groups[group]! / total,
                minHeight: 8,
                color: cs.primary,
                backgroundColor: cs.surfaceContainerLow,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
