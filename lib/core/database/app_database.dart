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

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DriftDatabase(tables: [TransactionRecords])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'sakuin'));

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.addColumn(transactionRecords, transactionRecords.receipt);
      }
    },
  );
}
