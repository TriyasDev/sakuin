import '../../../shared/models/transaction_model.dart';

enum BudgetGroup {
  pokok('Kebutuhan Pokok'),
  sekunder('Kebutuhan Sekunder');

  final String label;
  const BudgetGroup(this.label);

  /// Nama baris di database untuk batas kelompok.
  String get key => '@$name';
}

const _defaultPrimary = {'Makanan', 'Transport', 'Tagihan', 'Kesehatan'};

class BudgetSetting {
  final String name; // label kategori atau BudgetGroup.key
  final BudgetGroup? group;
  final int limit; // rupiah per bulan, 0 = belum diatur

  const BudgetSetting({required this.name, this.group, this.limit = 0});
}

class BudgetPlan {
  final Map<String, BudgetSetting> settings;
  const BudgetPlan([this.settings = const {}]);

  BudgetGroup groupOf(String category) =>
      settings[category]?.group ??
      (_defaultPrimary.contains(category)
          ? BudgetGroup.pokok
          : BudgetGroup.sekunder);

  int limitOf(String category) => settings[category]?.limit ?? 0;

  /// Batas kelompok; jika kosong, dijumlahkan dari batas kategorinya.
  int groupLimit(BudgetGroup group) {
    final own = settings[group.key]?.limit ?? 0;
    if (own > 0) return own;
    var sum = 0;
    for (final s in settings.values) {
      if (!s.name.startsWith('@') && groupOf(s.name) == group) sum += s.limit;
    }
    return sum;
  }

  int get totalLimit =>
      BudgetGroup.values.fold(0, (sum, g) => sum + groupLimit(g));

  /// Pengeluaran bulan berjalan yang cocok dengan [test].
  int _spent(List<TransactionItem> items, bool Function(String) test) {
    final now = DateTime.now();
    var sum = 0;
    for (final t in items) {
      if (t.type == TransactionType.expense &&
          t.time.year == now.year &&
          t.time.month == now.month &&
          test(t.category)) {
        sum += t.idrAmount;
      }
    }
    return sum;
  }

  int categorySpent(List<TransactionItem> items, String category) =>
      _spent(items, (c) => c == category);

  int groupSpent(List<TransactionItem> items, BudgetGroup group) =>
      _spent(items, (c) => groupOf(c) == group);

  /// Hanya kelompok yang sudah punya batas.
  int totalSpent(List<TransactionItem> items) =>
      _spent(items, (c) => groupLimit(groupOf(c)) > 0);
}
