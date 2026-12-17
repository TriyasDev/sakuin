import 'package:material_ui/material_ui.dart';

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

class StatisticsData {
  final int healthScore;
  final String healthLabel;
  final int income;
  final int expense;
  final List<TrendPoint> trend;
  final List<CategoryShare> categories;
  final int budgetLimit;
  final int budgetUsed;

  const StatisticsData({
    required this.healthScore,
    required this.healthLabel,
    required this.income,
    required this.expense,
    required this.trend,
    required this.categories,
    required this.budgetLimit,
    required this.budgetUsed,
  });

  int get net => income - expense;

  int get budgetRemaining =>
      (budgetLimit - budgetUsed).clamp(0, budgetLimit);

  double get budgetRatio =>
      budgetLimit <= 0 ? 0.0 : (budgetUsed / budgetLimit).clamp(0.0, 1.0);

  int get budgetPercent => (budgetRatio * 100).round();

  /// Data dummy statis untuk preview. Ganti dengan data repository nanti.
  static const dummy = StatisticsData(
    healthScore: 86,
    healthLabel: 'Sehat',
    income: 15400000,
    expense: 9850000,
    trend: [
      TrendPoint('Jul', income: 12800000, expense: 9100000),
      TrendPoint('Agu', income: 13500000, expense: 9600000),
      TrendPoint('Sep', income: 13100000, expense: 9300000),
      TrendPoint('Okt', income: 14200000, expense: 9900000),
      TrendPoint('Nov', income: 14800000, expense: 10200000),
      TrendPoint('Des', income: 15400000, expense: 9850000),
    ],
    categories: [
      CategoryShare(
        name: 'Makanan',
        icon: Icons.restaurant_outlined,
        amount: 3250000,
      ),
      CategoryShare(
        name: 'Belanja & Hiburan',
        icon: Icons.shopping_bag_outlined,
        amount: 2750000,
      ),
      CategoryShare(
        name: 'Tagihan & Cicilan',
        icon: Icons.receipt_long_outlined,
        amount: 2350000,
      ),
      CategoryShare(
        name: 'Investasi & Tabungan',
        icon: Icons.savings_outlined,
        amount: 1500000,
      ),
    ],
    budgetLimit: 9800000,
    budgetUsed: 7650000,
  );
}
