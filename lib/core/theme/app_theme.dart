import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// Kurva standar bergaya Apple (iOS fluid deceleration).
const appleCurve = Cubic(0.22, 1.0, 0.36, 1.0);

/// Durasi & kurva BERSAMA untuk saklar Sign In/Create Account, teks lift,
/// dan transisi lingkaran ganti tema, supaya semuanya terasa satu irama.
/// Ubah di sini saja kalau ingin lebih cepat/lambat.
const transitionDuration = Duration(milliseconds: 820);
const transitionCurve = Curves.easeInOutCubic;

/// Simulasi pegas khas iOS untuk gerakan yang organik tanpa memantul berlebihan.
final appleSpring = SpringDescription.withDampingRatio(
  mass: 1.0,
  stiffness: 380.0,
  ratio: 0.92,
);

/// Kumpulan warna untuk satu mode (terang atau gelap).
class ModeColors {
  final Color accent;
  final Color onAccent;
  final Color background;
  final Color panel;
  final Color text;
  final Color textMuted;
  final Color error;

  const ModeColors({
    required this.accent,
    required this.onAccent,
    required this.background,
    required this.panel,
    required this.text,
    required this.textMuted,
    required this.error,
  });
}

/// Satu tema = palet mode terang + palet mode gelap.
class SakuTheme {
  final String id;
  final String name;
  final ModeColors lightColors;
  final ModeColors darkColors;
  final bool premium;

  const SakuTheme({
    required this.id,
    required this.name,
    required this.lightColors,
    required this.darkColors,
    this.premium = false,
  });
}

/// Tema gratis: Flutter Blue.
const defaultTheme = SakuTheme(
  id: 'flutter-blue',
  name: 'Flutter Blue',
  lightColors: ModeColors(
    accent: Color(0xFF0175C2),
    onAccent: Color(0xFFFFFFFF),
    background: Color(0xFFF8FAFC),
    panel: Color(0xFFEFF4F9),
    text: Color(0xFF0F172A),
    textMuted: Color(0xFF64748B),
    error: Color(0xFFDC2626),
  ),
  darkColors: ModeColors(
    accent: Color(0xFF38BDF8),
    onAccent: Color(0xFF0B1120),
    background: Color(0xFF0B1120),
    panel: Color(0xFF162032),
    text: Color(0xFFF1F5F9),
    textMuted: Color(0xFF94A3B8),
    error: Color(0xFFF87171),
  ),
);

final activeTheme = ValueNotifier<SakuTheme>(defaultTheme);
final themeModeNotifier = ValueNotifier<ThemeMode>(ThemeMode.system);

final Map<String, ThemeData> _themeCache = {};

ThemeData buildTheme(Brightness brightness, SakuTheme theme) {
  final cacheKey = '${theme.id}_${brightness.name}';
  return _themeCache.putIfAbsent(
    cacheKey,
    () => _assembleTheme(brightness, theme),
  );
}

ThemeData _assembleTheme(Brightness brightness, SakuTheme theme) {
  final w = brightness == Brightness.dark
      ? theme.darkColors
      : theme.lightColors;
  final line = Color.lerp(w.panel, w.textMuted, 0.22)!;

  final scheme = ColorScheme(
    brightness: brightness,
    primary: w.accent,
    onPrimary: w.onAccent,
    secondary: w.accent,
    onSecondary: w.onAccent,
    error: w.error,
    onError: Colors.white,
    surface: w.background,
    onSurface: w.text,
    onSurfaceVariant: w.textMuted,
    outline: line,
    outlineVariant: line,
    surfaceContainerLow: w.panel,
  );

  OutlineInputBorder outlined(Color color, [double thickness = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color, width: thickness),
      );
  final noBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide.none,
  );

  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
  const buttonTextStyle = TextStyle(fontSize: 15, fontWeight: FontWeight.w600);

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: w.background,
    dividerTheme: DividerThemeData(color: line, thickness: 1, space: 1),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: w.panel,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      hintStyle: TextStyle(color: w.textMuted, fontSize: 15),
      suffixIconColor: w.textMuted,
      border: noBorder,
      enabledBorder: noBorder,
      focusedBorder: outlined(w.accent, 1.5),
      errorBorder: outlined(w.error),
      focusedErrorBorder: outlined(w.error, 1.5),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: w.accent,
        foregroundColor: w.onAccent,
        disabledBackgroundColor: w.accent.withValues(alpha: 0.7),
        disabledForegroundColor: w.onAccent,
        minimumSize: const Size.fromHeight(50),
        shape: shape,
        textStyle: buttonTextStyle,
        elevation: 0,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: w.text,
        disabledForegroundColor: w.textMuted,
        minimumSize: const Size.fromHeight(50),
        side: BorderSide(color: line),
        shape: shape,
        textStyle: buttonTextStyle,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: w.accent,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
      ),
    ),
  );
}

/// Transisi tema Circular Reveal ringan (120Hz-ready) menggunakan ClipOval tunggal.
class ThemeReveal extends StatefulWidget {
  final Widget child;
  const ThemeReveal({super.key, required this.child});

  static ThemeRevealState? of(BuildContext context) =>
      context.findAncestorStateOfType<ThemeRevealState>();

  @override
  State<ThemeReveal> createState() => ThemeRevealState();
}

class ThemeRevealState extends State<ThemeReveal>
    with SingleTickerProviderStateMixin {
  static const _duration = transitionDuration;

  final GlobalKey _boundaryKey = GlobalKey();
  late final AnimationController _ctrl;
  late final Animation<double> _curve;

  ui.Image? _oldCapture;
  Offset _center = Offset.zero;
  double _maxRadius = 0;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: _duration);
    _curve = CurvedAnimation(parent: _ctrl, curve: transitionCurve);
    _ctrl.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _disposeCapture();
        if (mounted) setState(() {});
      }
    });
  }

  void _disposeCapture() {
    _oldCapture?.dispose();
    _oldCapture = null;
  }

  @override
  void dispose() {
    _disposeCapture();
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> switchModeWithCircle({
    required ThemeMode newMode,
    required Offset origin,
  }) async {
    if (_ctrl.isAnimating) return;

    final boundary =
        _boundaryKey.currentContext?.findRenderObject()
            as RenderRepaintBoundary?;
    if (boundary == null || !mounted) {
      themeModeNotifier.value = newMode;
      return;
    }

    final size = boundary.size;
    final dx = math.max(origin.dx, size.width - origin.dx);
    final dy = math.max(origin.dy, size.height - origin.dy);
    final finalRadius = math.sqrt(dx * dx + dy * dy);

    try {
      final dpr = math.min(View.of(context).devicePixelRatio, 2.0);
      final image = await boundary.toImage(pixelRatio: dpr);
      if (!mounted) {
        image.dispose();
        return;
      }

      _disposeCapture();
      setState(() {
        _oldCapture = image;
        _center = origin;
        _maxRadius = finalRadius;
      });

      themeModeNotifier.value = newMode;
      _ctrl.duration = _duration;
      _ctrl.forward(from: 0);
    } catch (_) {
      themeModeNotifier.value = newMode;
    }
  }

  @override
  Widget build(BuildContext context) {
    final newTheme = RepaintBoundary(key: _boundaryKey, child: widget.child);

    if (_oldCapture == null) {
      return newTheme;
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        // Lapisan bawah: snapshot tema lama yang statis (zero-cost)
        IgnorePointer(
          child: RawImage(image: _oldCapture, fit: BoxFit.fill),
        ),
        // Lapisan atas: tema baru diungkap via ClipOval tunggal (hardware-accelerated)
        AnimatedBuilder(
          animation: _curve,
          builder: (context, child) {
            return ClipOval(
              clipper: _SmoothCircleClipper(
                center: _center,
                radius: _maxRadius * _curve.value,
              ),
              child: child,
            );
          },
          child: newTheme,
        ),
      ],
    );
  }
}

class _SmoothCircleClipper extends CustomClipper<Rect> {
  final Offset center;
  final double radius;

  const _SmoothCircleClipper({required this.center, required this.radius});

  @override
  Rect getClip(Size size) => Rect.fromCircle(center: center, radius: radius);

  @override
  bool shouldReclip(_SmoothCircleClipper oldClipper) =>
      oldClipper.radius != radius || oldClipper.center != center;
}

/// Tombol ikon polos dengan transisi rotasi + skala presisi ala iOS.
class ThemeModeButton extends StatelessWidget {
  const ThemeModeButton({super.key});

  void _onPress(BuildContext context, bool isDark) {
    final newMode = isDark ? ThemeMode.light : ThemeMode.dark;
    final box = context.findRenderObject() as RenderBox?;
    if (box != null) {
      final buttonCenter = box.localToGlobal(box.size.center(Offset.zero));
      final reveal = ThemeReveal.of(context);
      if (reveal != null) {
        reveal.switchModeWithCircle(newMode: newMode, origin: buttonCenter);
        return;
      }
    }
    themeModeNotifier.value = newMode;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return IconButton(
      tooltip: isDark ? 'Ubah ke mode terang' : 'Ubah ke mode gelap',
      color: cs.onSurfaceVariant,
      onPressed: () => _onPress(context, isDark),
      icon: AnimatedSwitcher(
        duration: transitionDuration,
        switchInCurve: transitionCurve,
        switchOutCurve: transitionCurve,
        transitionBuilder: (child, anim) => RotationTransition(
          turns: Tween(begin: 0.85, end: 1.0).animate(anim),
          child: FadeTransition(
            opacity: anim,
            child: ScaleTransition(
              scale: Tween(begin: 0.72, end: 1.0).animate(anim),
              child: child,
            ),
          ),
        ),
        child: Icon(
          // Mode gelap -> ikon bulan, Mode terang -> ikon matahari
          isDark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
          key: ValueKey(isDark),
        ),
      ),
    );
  }
}
