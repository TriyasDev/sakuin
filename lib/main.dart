import 'package:material_ui/material_ui.dart';

import 'screens/login_screen.dart';
import 'theme/app_theme.dart';

void main() => runApp(const SakuKeuanganApp());

class SakuKeuanganApp extends StatelessWidget {
  const SakuKeuanganApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([temaAktif, pengaturMode]),
      builder: (context, _) {
        final tema = temaAktif.value;
        return MaterialApp(
          title: 'Saku Keuangan',
          debugShowCheckedModeBanner: false,
          theme: buatTema(Brightness.light, tema),
          darkTheme: buatTema(Brightness.dark, tema),
          themeMode: pengaturMode.value,
          themeAnimationDuration: Duration.zero,
          // Letakkan PengungkapTema di dalam builder MaterialApp
          // agar sudah memiliki Directionality & Navigator.
          builder: (context, child) {
            return PengungkapTema(child: child ?? const SizedBox.shrink());
          },
          home: const LoginScreen(),
        );
      },
    );
  }
}
