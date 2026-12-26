import 'dart:ui';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:material_ui/material_ui.dart';

import 'core/database/app_database.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/screens/login_screen.dart';
import 'features/transaction/providers/transaction_provider.dart';
import 'features/transaction/providers/transaction_scope.dart';
import 'features/transaction/repositories/transaction_repository.dart';
import 'features/transaction/repositories/transaction_seed.dart';
import 'features/transaction/repositories/receipt_storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final repository = TransactionRepository(AppDatabase());
  // Mode debug: isi data contoh saat database masih kosong.
  if (kDebugMode && await repository.isEmpty()) {
    await repository.upsertAll(demoTransactions());
  }

  await ReceiptStorage.init();
  await ReceiptStorage.cleanup(await repository.receiptNames());

  runApp(SakuinApp(transactions: TransactionProvider(repository)));
}

class SakuinApp extends StatefulWidget {
  final TransactionProvider transactions;

  const SakuinApp({super.key, required this.transactions});

  @override
  State<SakuinApp> createState() => _SakuinAppState();
}

class _SakuinAppState extends State<SakuinApp> with WidgetsBindingObserver {
  bool _blurScreen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final shouldHide =
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden;
    if (_blurScreen != shouldHide) {
      setState(() => _blurScreen = shouldHide);
    }
  }

  @override
  Widget build(BuildContext context) {
    return TransactionScope(
      provider: widget.transactions,
      child: ListenableBuilder(
        listenable: Listenable.merge([activeTheme, themeModeNotifier]),
        builder: (context, _) {
          final theme = activeTheme.value;
          return MaterialApp(
            title: 'Sakuin',
            debugShowCheckedModeBanner: false,
            theme: buildTheme(Brightness.light, theme),
            darkTheme: buildTheme(Brightness.dark, theme),
            themeMode: themeModeNotifier.value,
            locale: const Locale('id'),
            supportedLocales: const [Locale('id'), Locale('en')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            themeAnimationDuration: Duration.zero,
            builder: (context, child) {
              return ThemeReveal(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    child ?? const SizedBox.shrink(),
                    if (_blurScreen)
                      BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                        child: ColoredBox(
                          color: Theme.of(context).colorScheme.surface
                              .withValues(alpha: 0.75),
                        ),
                      ),
                  ],
                ),
              );
            },
            home: const LoginScreen(),
          );
        },
      ),
    );
  }
}
