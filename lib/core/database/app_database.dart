import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

class TransactionRecords extends Table {
  TextColumn get id => text()();
  TextColumn get title => text().withLength(min: 1, max: 100)();
  TextColumn get note => text().withDefault(const Constant(''))();
  TextColumn get category => text()();
  TextColumn get wallet => text().withDefault(const Constant('Utama'))();
  IntColumn get amount => integer()();
  TextColumn get type => text()();
  TextColumn get receipt => text().nullable()();
  DateTimeColumn get time => dateTime()();
  TextColumn get accountId => text().nullable()();
  TextColumn get toAccountId => text().nullable()(); // tujuan transfer
  IntColumn get toAmount => integer().nullable()(); // diterima akun tujuan
  TextColumn get party => text().withDefault(const Constant(''))(); // dari/ke
  IntColumn get baseAmount => integer().nullable()(); // nilai rupiah

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('AccountRecord')
class Accounts extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 40).unique()();
  TextColumn get kind => text()();
  TextColumn get currency => text().withDefault(const Constant('IDR'))();
  IntColumn get openingBalance => integer().withDefault(const Constant(0))();
  RealColumn get openingRate => real().withDefault(const Constant(1))();
  IntColumn get color => integer()();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('BudgetRecord')
class Budgets extends Table {
  TextColumn get name => text()();
  TextColumn get budgetGroup => text().nullable()();
  IntColumn get monthlyLimit => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {name};
}

@DriftDatabase(tables: [TransactionRecords, Accounts, Budgets])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'sakuin'));

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _ensureMainAccount();
    },
    onUpgrade: (m, from, to) => transaction(() async {
      if (from < 2) {
        await m.addColumn(transactionRecords, transactionRecords.receipt);
      }
      if (from < 3) {
        await m.createTable(accounts);
        await m.addColumn(transactionRecords, transactionRecords.accountId);
        await m.addColumn(transactionRecords, transactionRecords.toAccountId);
        await m.addColumn(transactionRecords, transactionRecords.toAmount);
        await m.addColumn(transactionRecords, transactionRecords.party);
        await m.addColumn(transactionRecords, transactionRecords.baseAmount);

        // Buat akun dari nama dompet lama, lalu hubungkan transaksinya.
        await customStatement('''
          INSERT INTO accounts (id, name, kind, color)
          SELECT 'acc-' || lower(hex(randomblob(8))), wallet,
            CASE
              WHEN wallet IN ('GoPay', 'DANA', 'OVO') THEN 'ewallet'
              WHEN wallet IN ('Utama', 'Tunai') THEN 'cash'
              ELSE 'bank'
            END,
            4278285762
          FROM transaction_records GROUP BY wallet
        ''');
        await customStatement('''
          UPDATE transaction_records SET account_id =
            (SELECT id FROM accounts WHERE accounts.name = wallet)
        ''');
        await _ensureMainAccount();
      }
      if (from < 4) await m.createTable(budgets);
    }),
  );

  Future<void> _ensureMainAccount() => into(accounts).insert(
    AccountsCompanion.insert(
      id: 'acc-main',
      name: 'Utama',
      kind: 'cash',
      color: 0xFF0175C2,
    ),
    mode: InsertMode.insertOrIgnore,
  );
}
