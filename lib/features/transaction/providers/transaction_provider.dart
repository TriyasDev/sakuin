import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../shared/models/transaction_model.dart';
import '../models/transaction_category.dart';
import '../models/transaction_suggestion.dart';
import '../repositories/transaction_repository.dart';

/// Sumber data transaksi untuk semua halaman (CRUD + saran).
/// Perubahan langsung diterapkan ke daftar lokal (UI instan), lalu disimpan
/// ke database; stream database menyinkronkan ulang hasilnya.
class TransactionProvider extends ChangeNotifier {
  final TransactionRepository _repo;
  StreamSubscription<List<TransactionItem>>? _sub;
  List<TransactionItem> _items = const [];
  bool _loaded = false;

  TransactionProvider(this._repo) {
    _sub = _repo.watchAll().listen((list) {
      _items = list;
      _loaded = true;
      notifyListeners();
    });
  }

  /// Terurut dari terbaru ke terlama.
  List<TransactionItem> get items => _items;
  bool get isLoaded => _loaded;

  // ── Create ──
  Future<TransactionItem> create({
    required TransactionType type,
    required int amount,
    required String title,
    required String category,
    String? receipt,
    String note = '',
    String wallet = 'Utama',
    DateTime? time,
  }) async {
    final item = TransactionItem(
      id: _newId(),
      title: title,
      note: note,
      category: category,
      receipt: receipt,
      wallet: wallet,
      icon: iconForCategory(category),
      amount: amount,
      type: type,
      time: time ?? DateTime.now(),
    );
    _putLocal(item);
    await _repo.upsert(item);
    return item;
  }

  // ── Update ──
  Future<void> update(TransactionItem item) {
    _putLocal(item);
    return _repo.upsert(item);
  }

  /// Dipakai juga untuk "Urungkan" setelah hapus.
  Future<void> restore(TransactionItem item) => update(item);

  Future<TransactionItem> duplicate(TransactionItem item) async {
    final copy = item.copyWith(id: _newId(), time: DateTime.now());
    await update(copy);
    return copy;
  }

  // ── Delete ──
  Future<void> remove(String id) {
    _items = _items.where((e) => e.id != id).toList();
    notifyListeners();
    return _repo.delete(id);
  }

  // ── Saran (quick add & autocomplete) ──
  List<TransactionSuggestion> suggestionsFor(
    TransactionType type, {
    String query = '',
    int limit = 5,
  }) => TransactionSuggestion.rank(_items, type, query: query, limit: limit);

  String _newId() => 'tx-${DateTime.now().microsecondsSinceEpoch}';

  void _putLocal(TransactionItem item) {
    _items = [..._items.where((e) => e.id != item.id), item]
      ..sort((a, b) => b.time.compareTo(a.time));
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
