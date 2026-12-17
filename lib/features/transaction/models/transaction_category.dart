import 'package:material_ui/material_ui.dart';

import '../../../shared/models/transaction_model.dart';

class TransactionCategory {
  final String id;
  final String label;
  final IconData icon;
  const TransactionCategory(this.id, this.label, this.icon);
}

const expenseCategories = [
  TransactionCategory('food', 'Makanan', Icons.restaurant_rounded),
  TransactionCategory('transport', 'Transport', Icons.directions_car_rounded),
  TransactionCategory('shopping', 'Belanja', Icons.shopping_bag_outlined),
  TransactionCategory('bills', 'Tagihan', Icons.receipt_long_outlined),
  TransactionCategory(
    'entertainment',
    'Hiburan',
    Icons.confirmation_number_outlined,
  ),
  TransactionCategory('health', 'Kesehatan', Icons.monitor_heart_outlined),
  TransactionCategory('topup', 'Top Up', Icons.account_balance_wallet_outlined),
  TransactionCategory('other_expense', 'Lainnya', Icons.more_horiz_rounded),
];

const incomeCategories = [
  TransactionCategory('salary', 'Gaji', Icons.work_outline_rounded),
  TransactionCategory('bonus', 'Bonus', Icons.stars_rounded),
  TransactionCategory('freelance', 'Freelance', Icons.laptop_mac_rounded),
  TransactionCategory('business', 'Usaha', Icons.storefront_outlined),
  TransactionCategory('investment', 'Investasi', Icons.trending_up_rounded),
  TransactionCategory('gift', 'Hadiah', Icons.card_giftcard_rounded),
  TransactionCategory('transfer', 'Transfer', Icons.swap_horiz_rounded),
  TransactionCategory('other_income', 'Lainnya', Icons.more_horiz_rounded),
];

List<TransactionCategory> categoriesFor(TransactionType type) =>
    type == TransactionType.income ? incomeCategories : expenseCategories;

/// Cari kategori berdasarkan label untuk tipe tertentu (null jika tidak ada).
TransactionCategory? findCategory(TransactionType type, String label) {
  for (final c in categoriesFor(type)) {
    if (c.label == label) return c;
  }
  return null;
}

/// Ikon untuk label kategori; database hanya menyimpan label-nya.
IconData iconForCategory(String label) {
  for (final c in [...expenseCategories, ...incomeCategories]) {
    if (c.label == label) return c.icon;
  }
  return Icons.category_outlined;
}
