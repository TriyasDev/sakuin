import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../shared/models/transaction_model.dart';
import '../models/transaction_category.dart';

/// Satu-satunya pintu ke database untuk transaksi.
class TransactionRepository {
  final AppDatabase _db;

  TransactionRepository(this._db);

  /// Stream otomatis memancarkan daftar baru setiap tabel berubah.
  Stream<List<TransactionItem>> watchAll() {
    final query = _db.select(_db.transactionRecords)
      ..orderBy([(t) => OrderingTerm.desc(t.time)]);
    return query.watch().map((rows) => rows.map(_toItem).toList());
  }

  Future<bool> isEmpty() async {
    final rows = await (_db.select(_db.transactionRecords)..limit(1)).get();
    return rows.isEmpty;
  }

  /// Insert baru, atau perbarui jika id sudah ada.
  Future<void> upsert(TransactionItem item) => _db
      .into(_db.transactionRecords)
      .insertOnConflictUpdate(_toCompanion(item));

  Future<void> upsertAll(List<TransactionItem> items) => _db.batch(
    (b) => b.insertAllOnConflictUpdate(
      _db.transactionRecords,
      items.map(_toCompanion).toList(),
    ),
  );

  Future<void> delete(String id) =>
      (_db.delete(_db.transactionRecords)..where((t) => t.id.equals(id))).go();

  Future<Set<String>> receiptNames() async {
    final rows = await _db.select(_db.transactionRecords).get();
    return rows.map((r) => r.receipt).nonNulls.toSet();
  }

  static TransactionItem _toItem(TransactionRecord r) => TransactionItem(
    id: r.id,
    title: r.title,
    note: r.note,
    category: r.category,
    wallet: r.wallet,
    receipt: r.receipt,
    icon: iconForCategory(r.category),
    amount: r.amount,
    type: TransactionType.values.asNameMap()[r.type] ?? TransactionType.expense,
    time: r.time,
  );

  static TransactionRecordsCompanion _toCompanion(TransactionItem i) =>
      TransactionRecordsCompanion.insert(
        id: i.id,
        title: i.title,
        category: i.category,
        receipt: Value(i.receipt),
        amount: i.amount,
        type: i.type.name,
        time: i.time,
        note: Value(i.note),
        wallet: Value(i.wallet),
      );
}
