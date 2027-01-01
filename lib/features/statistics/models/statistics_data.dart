import 'package:material_ui/material_ui.dart';

import '../../../shared/models/transaction_model.dart';
import '../../budget/models/budget_model.dart';
import '../../transaction/models/transaction_category.dart';

enum StatsPeriod { weekly, monthly, yearly }

class TrendPoint {
  final String label;
  final int income;
  final int expense;

  const TrendPoint(this.label, {required this.income, required this.expense});

  int get difference => income - expense;
}

class CategoryShare {
  final String name;
  final IconData icon;
  final int amount;

  const CategoryShare({
    required this.name,
    required this.icon,
    required this.amount,
  });
}

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

/// Semua angka dalam rupiah. Transfer tidak dihitung.
class StatisticsData {
  final String rangeLabel;
  final int healthScore;
  final String healthLabel;
  final int income;
  final int expense;
  final List<TrendPoint> trend;
  final List<CategoryShare> categories;
  final Map<BudgetGroup, int> groups;
  final int budgetLimit;
  final int budgetUsed;

  const StatisticsData({
    required this.rangeLabel,
    required this.healthScore,
    required this.healthLabel,
    required this.income,
    required this.expense,
    required this.trend,
    required this.categories,
    required this.groups,
    required this.budgetLimit,
    required this.budgetUsed,
  });

  int get net => income - expense;
  int get budgetRemaining => (budgetLimit - budgetUsed).clamp(0, budgetLimit);
  double get budgetRatio =>
      budgetLimit <= 0 ? 0.0 : (budgetUsed / budgetLimit).clamp(0.0, 1.0);
  int get budgetPercent => (budgetRatio * 100).round();

  factory StatisticsData.from(
    List<TransactionItem> items,
    BudgetPlan plan,
    DateTime month,
    StatsPeriod period,
  ) {
    final now = DateTime.now();
    final endOfMonth = DateTime(month.year, month.month + 1, 0);
    final anchor = endOfMonth.isAfter(now) ? now : endOfMonth;

    // Rentang ke-[back] ke belakang (0 = yang dipilih).
    (DateTime, DateTime, String) range(int back) {
      switch (period) {
        case StatsPeriod.weekly:
          final start = DateTime(
            anchor.year,
            anchor.month,
            anchor.day - (anchor.weekday - 1) - 7 * back,
          );
          final end = DateTime(start.year, start.month, start.day + 7);
          return (start, end, '${start.day}/${start.month}');
        case StatsPeriod.monthly:
          final start = DateTime(month.year, month.month - back);
          final end = DateTime(start.year, start.month + 1);
          return (start, end, _months[start.month - 1]);
        case StatsPeriod.yearly:
          final start = DateTime(month.year - back);
          return (start, DateTime(start.year + 1), '${start.year}');
      }
    }

    List<TransactionItem> within(DateTime start, DateTime end) => [
      for (final t in items)
        if (!t.time.isBefore(start) && t.time.isBefore(end)) t,
    ];

    int total(List<TransactionItem> list, TransactionType type) => list
        .where((t) => t.type == type)
        .fold(0, (sum, t) => sum + t.idrAmount);

    final count = period == StatsPeriod.yearly ? 4 : 6;
    final trend = [
      for (var back = count - 1; back >= 0; back--)
        () {
          final (start, end, label) = range(back);
          final list = within(start, end);
          return TrendPoint(
            label,
            income: total(list, TransactionType.income),
            expense: total(list, TransactionType.expense),
          );
        }(),
    ];

    final (start, end, _) = range(0);
    final current = within(start, end);
    final income = total(current, TransactionType.income);
    final expense = total(current, TransactionType.expense);

    final byCategory = <String, int>{};
    final groups = {for (final g in BudgetGroup.values) g: 0};
    var used = 0;
    for (final t in current) {
      if (t.type != TransactionType.expense) continue;
      byCategory[t.category] = (byCategory[t.category] ?? 0) + t.idrAmount;
      final group = plan.groupOf(t.category);
      groups[group] = groups[group]! + t.idrAmount;
      if (plan.groupLimit(group) > 0) used += t.idrAmount;
    }

    final sorted = byCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final categories = [
      for (final e in sorted.take(3))
        CategoryShare(
          name: e.key,
          icon: iconForCategory(e.key),
          amount: e.value,
        ),
      if (sorted.length > 3)
        CategoryShare(
          name: 'Kategori lain',
          icon: Icons.more_horiz_rounded,
          amount: sorted.skip(3).fold(0, (sum, e) => sum + e.value),
        ),
    ];

    // Skor sederhana: 50 = impas, naik sesuai porsi pemasukan yang tersisa.
    final score = income == 0
        ? 0
        : (50 + (income - expense) * 100 / income).round().clamp(0, 100);
    final label = income == 0 && expense == 0
        ? 'Belum ada data'
        : score >= 70
        ? 'Sehat'
        : score >= 50
        ? 'Cukup'
        : 'Boros';

    final last = DateTime(end.year, end.month, end.day - 1);
    String date(DateTime d) => '${d.day} ${_months[d.month - 1]}';

    return StatisticsData(
      rangeLabel: '${date(start)} - ${date(last)} ${last.year}',
      healthScore: score,
      healthLabel: label,
      income: income,
      expense: expense,
      trend: trend,
      categories: categories,
      groups: groups,
      budgetLimit: plan.totalLimit,
      budgetUsed: used,
    );
  }
}
