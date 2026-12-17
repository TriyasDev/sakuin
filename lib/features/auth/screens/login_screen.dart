import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../home/screens/home_screen.dart';


class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscured = true;

  /// false = Sign In, true = Create Account
  bool _isSignUp = false;

  /// Tombol yang sedang loading: 'email', 'google', 'apple', atau null.
  String? _loadingAction;
  bool get _isBusy => _loadingAction != null;

  late final AnimationController _anim;
  late final Animation<double> _fadeIn;
  late final Animation<Offset> _slideIn;

  static const _duration = transitionDuration;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    );
    _fadeIn = CurvedAnimation(parent: _anim, curve: appleCurve);
    _slideIn = Tween(
      begin: const Offset(0, 0.025),
      end: Offset.zero,
    ).animate(_fadeIn);
    _anim.forward();
  }

  int _failedAttempts = 0;
  DateTime? _lockedUntil;

  @override
  void dispose() {
    _anim.dispose();
    _emailController.clear();
    _passwordController.clear();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _switchMode(bool isSignUp) {
    if (_isBusy || isSignUp == _isSignUp) return;
    FocusScope.of(context).unfocus();
    setState(() => _isSignUp = isSignUp);
  }

  Future<void> _runAuth(String type, String email) async {
    FocusScope.of(context).unfocus();
    setState(() => _loadingAction = type);
    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    setState(() => _loadingAction = null);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => HomeScreen(email: email)),
    );
  }

  void _submit() {
    if (_lockedUntil != null && DateTime.now().isBefore(_lockedUntil!)) {
      final remaining = _lockedUntil!.difference(DateTime.now()).inSeconds + 1;
      _showUnavailable('Terlalu banyak percobaan. Coba lagi dalam $remaining detik.');
      return;
    }

    if (!_formKey.currentState!.validate()) {
      _failedAttempts++;
      if (_failedAttempts >= 5) {
        _lockedUntil = DateTime.now().add(const Duration(seconds: 30));
        _failedAttempts = 0;
        _showUnavailable('Percobaan dibatasi sementara selama 30 detik.');
      }
      return;
    }

    _failedAttempts = 0;
    _runAuth('email', _emailController.text.trim());
  }

  void _showUnavailable(String feature) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('$feature belum tersedia di versi offline.'),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Padding horizontal adaptif untuk ponsel sempit vs layar lebar.
              final padHorizontal = constraints.maxWidth < 360 ? 20.0 : 24.0;

              return SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: padHorizontal,
                  vertical: 16,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: (constraints.maxHeight - 32).clamp(
                      0,
                      double.infinity,
                    ),
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      // Menjaga kolom tetap simetris & proporsional di tablet/lanskap.
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: FadeTransition(
                        opacity: _fadeIn,
                        child: SlideTransition(
                          position: _slideIn,
                          child: AutofillGroup(
                            child: Form(
                              key: _formKey,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  const SizedBox(height: 28),
                                  _PageTitle(
                                    isSignUp: _isSignUp,
                                    duration: _duration,
                                    cs: cs,
                                  ),
                                  const SizedBox(height: 24),
                                  _ModeSwitch(
                                    isSignUp: _isSignUp,
                                    duration: _duration,
                                    onSwitch: _switchMode,
                                  ),
                                  const SizedBox(height: 24),

                                  _label('Email', cs),
                                  TextFormField(
                                    controller: _emailController,
                                    keyboardType: TextInputType.emailAddress,
                                    autocorrect: false,
                                    enableSuggestions: false,
                                    textInputAction: TextInputAction.next,
                                    autofillHints: const [AutofillHints.email],
                                    inputFormatters: [
                                      LengthLimitingTextInputFormatter(254),
                                      FilteringTextInputFormatter.deny(
                                        RegExp(r'\s'),
                                      ),
                                    ],
                                    decoration: const InputDecoration(
                                      hintText: 'nama@email.com',
                                    ),
                                    validator: (v) {
                                      final s = v?.trim() ?? '';
                                      if (s.isEmpty) {
                                        return 'Email wajib diisi.';
                                      }
                                      final ok = RegExp(
                                        r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                                      ).hasMatch(s);
                                      if (!ok) {
                                        return 'Format email belum benar, contoh: nama@email.com';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 16),

                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      _label('Kata sandi', cs, bottom: 0),
                                      // Ikut efek lift bersama judul:
                                      // turun keluar saat ke Create Account,
                                      // naik masuk lagi saat kembali ke Sign In.
                                      _TextLift(
                                        value: _isSignUp,
                                        alignment: Alignment.centerRight,
                                        builder: (isSignUp) => SizedBox(
                                          height: 28,
                                          child: isSignUp
                                              ? const SizedBox.shrink()
                                              : TextButton(
                                                  onPressed: () => _showUnavailable(
                                                    'Reset kata sandi',
                                                  ),
                                                  child: const Text(
                                                    'Lupa sandi?',
                                                  ),
                                                ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  TextFormField(
                                    controller: _passwordController,
                                    obscureText: _obscured,
                                    autocorrect: false,
                                    enableSuggestions: false,
                                    textInputAction: TextInputAction.done,
                                    autofillHints: [
                                      _isSignUp
                                          ? AutofillHints.newPassword
                                          : AutofillHints.password,
                                    ],
                                    inputFormatters: [
                                      LengthLimitingTextInputFormatter(64),
                                    ],
                                    onFieldSubmitted: (_) => _submit(),
                                    decoration: InputDecoration(
                                      hintText: 'Minimal 6 karakter',
                                      suffixIcon: IconButton(
                                        tooltip: _obscured
                                            ? 'Tampilkan'
                                            : 'Sembunyikan',
                                        icon: Icon(
                                          _obscured
                                              ? Icons.visibility_outlined
                                              : Icons.visibility_off_outlined,
                                          size: 20,
                                        ),
                                        onPressed: () => setState(
                                          () => _obscured = !_obscured,
                                        ),
                                      ),
                                    ),
                                    validator: (v) {
                                      final s = v ?? '';
                                      if (s.isEmpty) {
                                        return 'Kata sandi wajib diisi.';
                                      }
                                      if (s.length < 6) {
                                        return 'Kata sandi minimal 6 karakter.';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 24),

                                  FilledButton(
                                    onPressed: _isBusy ? null : _submit,
                                    child: _buttonContent(
                                      'email',
                                      _TextLift(
                                        value: _isSignUp,
                                        alignment: Alignment.center,
                                        builder: (isSignUp) => Text(
                                          isSignUp ? 'Create Account' : 'Sign In',
                                        ),
                                      ),
                                      cs.onPrimary,
                                    ),
                                  ),
                                  SizedBox(height: 24),

                                  Row(
                                    children: [
                                      const Expanded(child: Divider()),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                        ),
                                        child: Text(
                                          'atau lanjutkan dengan',
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            color: cs.onSurfaceVariant,
                                          ),
                                        ),
                                      ),
                                      const Expanded(child: Divider()),
                                    ],
                                  ),
                                  const SizedBox(height: 20),

                                  Row(
                                    children: [
                                      Expanded(
                                        child: _SocialButton(
                                          label: 'Google',
                                          logo: const _GoogleLogo(size: 18),
                                          loading: _loadingAction == 'google',
                                          onPressed: _isBusy
                                              ? null
                                              : () => _runAuth(
                                                  'google',
                                                  'pengguna.google@demo',
                                                ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: _SocialButton(
                                          label: 'Apple',
                                          logo: Transform.translate(
                                            offset: const Offset(0, -1),
                                            child: const Icon(
                                              Icons.apple_rounded,
                                              size: 20,
                                            ),
                                          ),
                                          loading: _loadingAction == 'apple',
                                          onPressed: _isBusy
                                              ? null
                                              : () => _runAuth(
                                                  'apple',
                                                  'pengguna.apple@demo',
                                                ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _label(String text, ColorScheme cs, {double bottom = 8}) => Padding(
    padding: EdgeInsets.only(bottom: bottom),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w600,
        color: cs.onSurface,
      ),
    ),
  );

  Widget _buttonContent(String type, Widget content, Color spinnerColor) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      child: _loadingAction == type
          ? SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: spinnerColor,
              ),
            )
          : content,
    );
  }
}

class _PageTitle extends StatelessWidget {
  final bool isSignUp;
  final Duration duration;
  final ColorScheme cs;

  const _PageTitle({
    required this.isSignUp,
    required this.duration,
    required this.cs,
  });

  @override
  Widget build(BuildContext context) {
    // Judul + deskripsi satu paket, jadi naik/turunnya selalu bersamaan.
    return AnimatedSize(
      duration: duration,
      curve: transitionCurve,
      alignment: Alignment.topLeft,
      child: _TextLift(
        value: isSignUp,
        duration: duration,
        builder: (isSignUp) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isSignUp ? 'Buat akun baru' : 'Selamat datang',
              style: TextStyle(
                fontSize: 28,
                height: 1.15,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.7,
                color: cs.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isSignUp
                  ? 'Mulai permudah pencatatan keuanganmu hari ini.'
                  : 'Masukkan email untuk melanjutkan ke akunmu.',
              style: TextStyle(fontSize: 14.5, color: cs.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

/// Animasi "lift": isi lama dan isi baru bergeser BERSAMAAN di dalam area
/// yang terpotong, jadi keduanya sama-sama terlihat saat berganti.
/// - Ke Create Account (nilai = true): semuanya bergerak TURUN
///   (isi baru masuk dari atas, isi lama keluar ke bawah).
/// - Kembali ke Sign In (nilai = false): semuanya bergerak NAIK.
/// Jika saklar ditekan lagi di tengah animasi, gerakan berbalik
/// dari posisi saat itu tanpa melompat.
class _TextLift extends StatefulWidget {
  final bool value;
  final Widget Function(bool value) builder;
  final Alignment alignment;
  final Duration duration;

  const _TextLift({
    required this.value,
    required this.builder,
    this.alignment = Alignment.topLeft,
    this.duration = transitionDuration,
  });

  @override
  State<_TextLift> createState() => _TextLiftState();
}

class _TextLiftState extends State<_TextLift>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.duration,
    value: 1, // diam di posisi akhir saat pertama tampil
  );
  late final Animation<double> _t = CurvedAnimation(
    parent: _c,
    curve: transitionCurve,
  );

  late bool _current = widget.value;
  bool? _previous;

  @override
  void didUpdateWidget(covariant _TextLift old) {
    super.didUpdateWidget(old);
    _c.duration = widget.duration;
    if (widget.value == _current) return;
    _previous = _current;
    _current = widget.value;
    // Kurva simetris, jadi mulai dari (1 - posisi) = lanjut dari titik yang sama.
    _c.forward(from: 1 - _c.value);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ClipRect(
        child: AnimatedBuilder(
          animation: _t,
          builder: (context, _) {
            final t = _t.value;
            final direction = _current ? 1.0 : -1.0; // 1 = turun, -1 = naik
            final moving = _c.value < 1 && _previous != null;

            return Stack(
              alignment: widget.alignment,
              children: [
                if (moving)
                  IgnorePointer(
                    child: FractionalTranslation(
                      translation: Offset(0, direction * t),
                      child: widget.builder(_previous!),
                    ),
                  ),
                FractionalTranslation(
                  translation: Offset(0, moving ? -direction * (1 - t) : 0),
                  child: widget.builder(_current),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Saklar Sign In / Create Account dengan pil yang meluncur seirama dengan transisi tema.
class _ModeSwitch extends StatelessWidget {
  final bool isSignUp;
  final Duration duration;
  final ValueChanged<bool> onSwitch;

  const _ModeSwitch({
    required this.isSignUp,
    required this.duration,
    required this.onSwitch,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    const curve = transitionCurve;

    Widget options(String text, bool value) {
      final active = isSignUp == value;
      return Expanded(
        child: Semantics(
          button: true,
          selected: active,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onSwitch(value),
            child: Center(
              child: AnimatedDefaultTextStyle(
                duration: duration,
                curve: curve,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                  color: active ? cs.primary : cs.onSurfaceVariant,
                ),
                child: Text(text),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      height: 46,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final pillWidth = box.maxWidth / 2;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: duration,
                curve: curve,
                left: isSignUp ? pillWidth : 0,
                top: 0,
                bottom: 0,
                width: pillWidth,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: cs.surface,
                    borderRadius: BorderRadius.circular(9),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x12000000),
                        blurRadius: 4,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  options('Sign In', false),
                  options('Create Account', true),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SocialButton extends StatelessWidget {
  final String label;
  final Widget logo;
  final bool loading;
  final VoidCallback? onPressed;

  const _SocialButton({
    required this.label,
    required this.logo,
    required this.loading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 180),
        child: loading
            ? SizedBox(
                key: const ValueKey('loading'),
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: cs.onSurface,
                ),
              )
            : Row(
                key: const ValueKey('konten'),
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(width: 22, height: 22, child: Center(child: logo)),
                  const SizedBox(width: 8),
                  Text(label, style: const TextStyle(height: 1.0)),
                ],
              ),
      ),
    );
  }
}

/// Logo Google "G" 4 warna vektor murni tanpa aset eksternal atau internet.
class _GoogleLogo extends StatelessWidget {
  final double size;
  const _GoogleLogo({this.size = 18});

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        size: Size.square(size),
        painter: _GoogleLogoPainter(),
      ),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final thickness = size.width * 0.21;
    final radius = (size.width - thickness) / 2;
    final rect = Rect.fromCircle(center: Offset(cx, cy), radius: radius);

    Paint arcPaint(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = thickness
      ..strokeCap = StrokeCap.butt;

    // 4 busur warna resmi Google (Merah, Kuning, Hijau, Biru)
    canvas.drawArc(
      rect,
      -2.42,
      1.72,
      false,
      arcPaint(const Color(0xFFEA4335)),
    ); // Merah
    canvas.drawArc(
      rect,
      2.42,
      1.44,
      false,
      arcPaint(const Color(0xFFFBBC05)),
    ); // Kuning
    canvas.drawArc(
      rect,
      0.68,
      1.74,
      false,
      arcPaint(const Color(0xFF34A853)),
    ); // Hijau
    canvas.drawArc(
      rect,
      -0.04,
      0.76,
      false,
      arcPaint(const Color(0xFF4285F4)),
    ); // Biru

    // Palang horizontal huruf "G" berwarna biru
    final barHeight = thickness * 0.92;
    canvas.drawRect(
      Rect.fromLTWH(cx, cy - barHeight / 2, size.width * 0.48, barHeight),
      Paint()..color = const Color(0xFF4285F4),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
