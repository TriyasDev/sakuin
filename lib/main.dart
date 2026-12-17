import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'features/auth/screens/login_screen.dart';


void main() => runApp(const SakuinApp());

class SakuinApp extends StatefulWidget {
  const SakuinApp({super.key});

  @override
  State<SakuinApp> createState() => _SakuinAppState();
}

class _SakuinAppState extends State<SakuinApp>
    with WidgetsBindingObserver {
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
    return ListenableBuilder(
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
    );
  }
}
