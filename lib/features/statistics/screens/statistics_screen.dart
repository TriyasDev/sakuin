import 'package:material_ui/material_ui.dart';

import '../models/statistics_data.dart';
import '../widgets/budget_progress_card.dart';
import '../widgets/expense_allocation_card.dart';
import '../widgets/financial_summary_card.dart';
import '../widgets/statistics_header.dart';
import '../widgets/trend_line_chart_card.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  // Data dummy statis. Nanti ganti dengan provider/repository.
  static const _data = StatisticsData.dummy;

  // Des 2026 paling atas, mundur 6 bulan.
  final _months = [for (var i = 0; i < 6; i++) DateTime(2026, 12 - i)];

  DateTime _month = DateTime(2026, 12);
  StatsPeriod _period = StatsPeriod.monthly;

  @override
  Widget build(BuildContext context) {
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
              const SizedBox(height: 16),
              const FinancialSummaryCard(data: _data),
              const SizedBox(height: 16),
              TrendLineChartCard(points: _data.trend),
              const SizedBox(height: 16),
              ExpenseAllocationCard(categories: _data.categories),
              const SizedBox(height: 16),
              const BudgetProgressCard(data: _data),
            ],
          ),
        ),
      ),
    );
  }
}
