import 'package:flutter_test/flutter_test.dart';
import 'package:saku_keuangan/main.dart';

void main() {
  testWidgets('App menampilkan halaman login', (tester) async {
    await tester.pumpWidget(const SakuinApp());
    await tester.pumpAndSettle();

    expect(find.text('Selamat datang'), findsOneWidget);
  });
}
