import 'package:material_ui/material_ui.dart';

enum TransactionType { income, expense, transfer }

class TransactionItem {
  final String id;
  final String title;
  final String note;
  final String category;
  final String wallet;
  final String? receipt;
  final IconData icon;
  final int amount;
  final TransactionType type;
  final DateTime time;
  final String? accountId;
  final String? toAccountId;
  final int? toAmount;
  final String party;
  final int? baseAmount;

  /// Nilai rupiah, dipakai untuk total lintas mata uang.
  int get idrAmount => baseAmount ?? amount;

  const TransactionItem({
    required this.id,
    required this.title,
    this.note = '',
    required this.category,
    this.wallet = 'Utama',
    this.receipt,
    required this.icon,
    required this.amount,
    required this.type,
    required this.time,
    this.accountId,
    this.toAccountId,
    this.toAmount,
    this.party = '',
    this.baseAmount,
  });

  TransactionItem copyWith({
    String? id,
    String? title,
    String? note,
    String? category,
    String? wallet,
    String? receipt,
    IconData? icon,
    int? amount,
    TransactionType? type,
    DateTime? time,
    String? accountId,
    String? toAccountId,
    int? toAmount,
    String? party,
    int? baseAmount,
  }) {
    return TransactionItem(
      id: id ?? this.id,
      title: title ?? this.title,
      note: note ?? this.note,
      category: category ?? this.category,
      wallet: wallet ?? this.wallet,
      receipt: receipt ?? this.receipt,
      icon: icon ?? this.icon,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      time: time ?? this.time,
      accountId: accountId ?? this.accountId,
      toAccountId: toAccountId ?? this.toAccountId,
      toAmount: toAmount ?? this.toAmount,
      party: party ?? this.party,
      baseAmount: baseAmount ?? this.baseAmount,
    );
  }
}

class FinanceSummary {
  final String periodLabel;
  final int totalBalance;
  final int totalIncome;
  final int totalExpense;
  final int budgetLimit;
  final int budgetUsed;

  const FinanceSummary({
    required this.periodLabel,
    required this.totalBalance,
    required this.totalIncome,
    required this.totalExpense,
    required this.budgetLimit,
    required this.budgetUsed,
  });

  int get budgetRemaining => (budgetLimit - budgetUsed).clamp(0, budgetLimit);
  double get budgetRatio =>
      budgetLimit <= 0 ? 0.0 : (budgetUsed / budgetLimit).clamp(0.0, 1.0);
  int get usedPercent => (budgetRatio * 100).round();
}

String formatRupiah(int value, {bool withSign = false, bool positive = true}) {
  final absValue = value.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < absValue.length; i++) {
    final remainingDigits = absValue.length - i;
    if (i > 0 && remainingDigits % 3 == 0) buffer.write('.');
    buffer.write(absValue[i]);
  }
  final prefix = withSign
      ? (positive ? '+Rp ' : '-Rp ')
      : (value < 0 ? '-Rp ' : 'Rp ');
  return '$prefix$buffer';
}

String formatRupiahCompact(int value) {
  final abs = value.abs();
  if (abs >= 1000000) {
    final millions = (abs / 1000000).toStringAsFixed(
      abs % 1000000 == 0 ? 0 : 1,
    );
    return 'Rp ${millions.replaceAll('.', ',')} jt';
  }
  if (abs >= 1000) {
    return 'Rp ${(abs / 1000).round()} rb';
  }
  return 'Rp $abs';
}

String formatRupiahMillions(int value) {
  final m = (value / 1000000)
      .toStringAsFixed(2)
      .replaceAll(RegExp(r'0+$'), '')
      .replaceAll(RegExp(r'\.$'), '');
  return 'Rp ${m.replaceAll('.', ',')} jt';
}
