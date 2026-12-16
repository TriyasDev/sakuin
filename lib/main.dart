import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import 'features/auth/screens/login_screen.dart';
import 'core/theme/app_theme.dart';

void main() => runApp(const SakuKeuanganApp());

class SakuKeuanganApp extends StatefulWidget {
  const SakuKeuanganApp({super.key});

  @override
  State<SakuKeuanganApp> createState() => _SakuKeuanganAppState();
}

class _SakuKeuanganAppState extends State<SakuKeuanganApp>
    with WidgetsBindingObserver {
  bool _samarkanLayar = false;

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
    final sembunyi =
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden;
    if (_samarkanLayar != sembunyi) {
      setState(() => _samarkanLayar = sembunyi);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([temaAktif, pengaturMode]),
      builder: (context, _) {
        final tema = temaAktif.value;
        return MaterialApp(
          title: 'Sakuin',
          debugShowCheckedModeBanner: false,
          theme: buatTema(Brightness.light, tema),
          darkTheme: buatTema(Brightness.dark, tema),
          themeMode: pengaturMode.value,
          locale: const Locale('id'),
          supportedLocales: const [Locale('id'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          themeAnimationDuration: Duration.zero,
          builder: (context, child) {
            return PengungkapTema(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  child ?? const SizedBox.shrink(),
                  if (_samarkanLayar)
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
    );
  }
}
