import 'package:material_ui/material_ui.dart';

import '../../../shared/models/transaction_model.dart';
import 'transaction_category.dart';

/// Saran transaksi dari riwayat: judul + kategori yang sama dihitung sebagai
/// satu saran; nominal diambil dari pemakaian terakhir.
class TransactionSuggestion {
  final TransactionType type;
  final String label;
  final String category;
  final String wallet;
  final int amount;
  final int uses;
  final DateTime lastUsed;

  const TransactionSuggestion({
    required this.type,
    required this.label,
    required this.category,
    required this.wallet,
    required this.amount,
    required this.uses,
    required this.lastUsed,
  });

  IconData get icon => iconForCategory(category);

  /// [items] harus terurut dari terbaru ke terlama.
  /// [query] kosong = saran umum (paling sering dipakai).
  static List<TransactionSuggestion> rank(
    List<TransactionItem> items,
    TransactionType type, {
    String query = '',
    int limit = 5,
  }) {
    final q = query.trim().toLowerCase();
    final groups = <String, _Group>{};

    for (final item in items) {
      if (item.type != type) continue;
      final title = item.title.trim();
      if (title.isEmpty) continue;
      if (q.isNotEmpty && !title.toLowerCase().contains(q)) continue;

      final key = '${item.category}|${title.toLowerCase()}';
      final group = groups[key];
      if (group == null) {
        groups[key] = _Group(item);
      } else {
        group.uses++;
      }
    }

    final sorted = groups.values.toList()
      ..sort((a, b) {
        if (q.isNotEmpty) {
          final ap = a.item.title.toLowerCase().startsWith(q);
          final bp = b.item.title.toLowerCase().startsWith(q);
          if (ap != bp) return ap ? -1 : 1;
        }
        final byUses = b.uses.compareTo(a.uses);
        if (byUses != 0) return byUses;
        return b.item.time.compareTo(a.item.time);
      });

    return [
      for (final g in sorted.take(limit))
        TransactionSuggestion(
          type: type,
          label: g.item.title.trim(),
          category: g.item.category,
          wallet: g.item.wallet,
          amount: g.item.amount,
          uses: g.uses,
          lastUsed: g.item.time,
        ),
    ];
  }
}

class _Group {
  final TransactionItem item;
  int uses = 1;
  _Group(this.item);
}
