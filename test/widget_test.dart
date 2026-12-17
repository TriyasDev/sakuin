import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saku_keuangan/core/database/app_database.dart';
import 'package:saku_keuangan/features/transaction/providers/transaction_provider.dart';
import 'package:saku_keuangan/features/transaction/repositories/transaction_repository.dart';
import 'package:saku_keuangan/main.dart';

void main() {
  testWidgets('App menampilkan halaman login', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final repository = TransactionRepository(db);
    final provider = TransactionProvider(repository);

    await tester.pumpWidget(SakuinApp(transactions: provider));
    await tester.pumpAndSettle();

    expect(find.text('Selamat datang'), findsOneWidget);
  });
}
