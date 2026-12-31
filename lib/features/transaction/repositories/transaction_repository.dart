import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../shared/models/account_model.dart';
import '../../../shared/models/transaction_model.dart';
import '../../budget/models/budget_model.dart';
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

  Stream<BudgetPlan> watchBudgets() => _db
      .select(_db.budgets)
      .watch()
      .map(
        (rows) => BudgetPlan({
          for (final r in rows)
            r.name: BudgetSetting(
              name: r.name,
              group: BudgetGroup.values.asNameMap()[r.budgetGroup],
              limit: r.monthlyLimit,
            ),
        }),
      );

  Future<void> upsertBudget(BudgetSetting s) => _db
      .into(_db.budgets)
      .insertOnConflictUpdate(
        BudgetsCompanion.insert(
          name: s.name,
          budgetGroup: Value(s.group?.name),
          monthlyLimit: Value(s.limit),
        ),
      );

  Future<bool> isEmpty() async {
    final rows = await (_db.select(_db.transactionRecords)..limit(1)).get();
    return rows.isEmpty;
  }

  /// Insert baru, atau perbarui jika id sudah ada.
  Future<void> upsert(TransactionItem item) => _db.transaction(() async {
    final account = await _accountFor(item.wallet);
    await _db
        .into(_db.transactionRecords)
        .insertOnConflictUpdate(_toCompanion(item, account));
  });

  Future<void> upsertAll(List<TransactionItem> items) =>
      _db.transaction(() async {
        for (final item in items) {
          await upsert(item);
        }
      });

  // ── Akun ──
  Stream<List<Account>> watchAccounts() => _db
      .select(_db.accounts)
      .watch()
      .map((rows) => rows.map(_toAccount).toList());

  /// Tambah atau ubah akun. Ganti nama ikut memperbarui transaksinya.
  Future<void> upsertAccount(Account a) => _db.transaction(() async {
    await _db
        .into(_db.accounts)
        .insertOnConflictUpdate(
          AccountsCompanion.insert(
            id: a.id,
            name: a.name,
            kind: a.kind.name,
            color: a.color,
            currency: Value(a.currency.code),
            openingBalance: Value(a.openingBalance),
            openingRate: Value(a.openingRate),
            archived: Value(a.archived),
          ),
        );
    await (_db.update(_db.transactionRecords)
          ..where((t) => t.accountId.equals(a.id)))
        .write(TransactionRecordsCompanion(wallet: Value(a.name)));
  });

  /// Cari akun dari nama dompet; dibuat jika belum ada.
  Future<AccountRecord> _accountFor(String name) async {
    final query = _db.select(_db.accounts)..where((a) => a.name.equals(name));
    final found = await query.getSingleOrNull();
    if (found != null) return found;

    final kind = switch (name) {
      'GoPay' || 'DANA' || 'OVO' => AccountKind.ewallet,
      'Utama' || 'Tunai' => AccountKind.cash,
      _ => AccountKind.bank,
    };
    return _db
        .into(_db.accounts)
        .insertReturning(
          AccountsCompanion.insert(
            id: 'acc-${DateTime.now().microsecondsSinceEpoch}',
            name: name,
            kind: kind.name,
            color: 0xFF0175C2,
          ),
        );
  }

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
    accountId: r.accountId,
    toAccountId: r.toAccountId,
    toAmount: r.toAmount,
    party: r.party,
    baseAmount: r.baseAmount,
  );

  static Account _toAccount(AccountRecord r) => Account(
    id: r.id,
    name: r.name,
    kind: AccountKind.values.asNameMap()[r.kind] ?? AccountKind.bank,
    currency: Currency.fromCode(r.currency),
    openingBalance: r.openingBalance,
    openingRate: r.openingRate,
    color: r.color,
    archived: r.archived,
  );

  static TransactionRecordsCompanion _toCompanion(
    TransactionItem i,
    AccountRecord account,
  ) {
    final transfer = i.type == TransactionType.transfer;
    return TransactionRecordsCompanion.insert(
      id: i.id,
      title: i.title,
      category: i.category,
      receipt: Value(i.receipt),
      amount: i.amount,
      type: i.type.name,
      time: i.time,
      note: Value(i.note),
      wallet: Value(i.wallet),
      accountId: Value(account.id),
      toAccountId: Value(transfer ? i.toAccountId : null),
      toAmount: Value(transfer ? i.toAmount : null),
      party: Value(i.party),
      baseAmount: Value(
        account.currency == 'IDR'
            ? null
            : i.baseAmount ?? (i.amount / 100 * account.openingRate).round(),
      ),
    );
  }
}
