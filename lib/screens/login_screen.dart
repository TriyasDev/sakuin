import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailC = TextEditingController();
  final _passC = TextEditingController();
  bool _sembunyi = true;

  /// false = Sign In, true = Create Account
  bool _daftar = false;

  /// Tombol yang sedang loading: 'email', 'google', 'apple', atau null.
  String? _proses;
  bool get _sibuk => _proses != null;

  late final AnimationController _anim;
  late final Animation<double> _muncul;
  late final Animation<Offset> _geserMasuk;

  static const _durasi = Duration(milliseconds: 720);
  static const _kurvaSinkron = Curves.easeInOutCubic;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    );
    _muncul = CurvedAnimation(parent: _anim, curve: kurvaApple);
    _geserMasuk = Tween(
      begin: const Offset(0, 0.025),
      end: Offset.zero,
    ).animate(_muncul);
    _anim.forward();
  }

  int _gagalLogin = 0;
  DateTime? _terkunciHingga;

  @override
  void dispose() {
    _anim.dispose();
    _emailC.clear();
    _passC.clear();
    _emailC.dispose();
    _passC.dispose();
    super.dispose();
  }

  void _gantiMode(bool daftar) {
    if (_sibuk || daftar == _daftar) return;
    FocusScope.of(context).unfocus();
    setState(() => _daftar = daftar);
  }

  Future<void> _jalankan(String jenis, String email) async {
    FocusScope.of(context).unfocus();
    setState(() => _proses = jenis);
    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    setState(() => _proses = null);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => HomeScreen(email: email)),
    );
  }

  void _kirim() {
    if (_terkunciHingga != null && DateTime.now().isBefore(_terkunciHingga!)) {
      final sisa = _terkunciHingga!.difference(DateTime.now()).inSeconds + 1;
      _segera('Terlalu banyak percobaan. Coba lagi dalam $sisa detik.');
      return;
    }

    if (!_formKey.currentState!.validate()) {
      _gagalLogin++;
      if (_gagalLogin >= 5) {
        _terkunciHingga = DateTime.now().add(const Duration(seconds: 30));
        _gagalLogin = 0;
        _segera('Percobaan dibatasi sementara selama 30 detik.');
      }
      return;
    }

    _gagalLogin = 0;
    _jalankan('email', _emailC.text.trim());
  }

  void _segera(String fitur) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('$fitur belum tersedia di versi offline.'),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final gelap = Theme.of(context).brightness == Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: gelap ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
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
                        opacity: _muncul,
                        child: SlideTransition(
                          position: _geserMasuk,
                          child: AutofillGroup(
                            child: Form(
                              key: _formKey,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _HeaderAtas(cs: cs),
                                  const SizedBox(height: 28),
                                  _JudulHalaman(
                                    daftar: _daftar,
                                    durasi: _durasi,
                                    cs: cs,
                                  ),
                                  const SizedBox(height: 24),
                                  _SaklarMode(
                                    daftar: _daftar,
                                    durasi: _durasi,
                                    onGanti: _gantiMode,
                                  ),
                                  const SizedBox(height: 24),

                                  _label('Email', cs),
                                  TextFormField(
                                    controller: _emailC,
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
                                      _label('Kata sandi', cs, bawah: 0),
                                      AnimatedOpacity(
                                        opacity: _daftar ? 0 : 1,
                                        duration: _durasi,
                                        curve: _kurvaSinkron,
                                        child: IgnorePointer(
                                          ignoring: _daftar,
                                          child: TextButton(
                                            onPressed: () =>
                                                _segera('Reset kata sandi'),
                                            child: const Text('Lupa sandi?'),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  TextFormField(
                                    controller: _passC,
                                    obscureText: _sembunyi,
                                    autocorrect: false,
                                    enableSuggestions: false,
                                    textInputAction: TextInputAction.done,
                                    autofillHints: [
                                      _daftar
                                          ? AutofillHints.newPassword
                                          : AutofillHints.password,
                                    ],
                                    inputFormatters: [
                                      LengthLimitingTextInputFormatter(64),
                                    ],
                                    onFieldSubmitted: (_) => _kirim(),
                                    decoration: InputDecoration(
                                      hintText: 'Minimal 6 karakter',
                                      suffixIcon: IconButton(
                                        tooltip: _sembunyi
                                            ? 'Tampilkan'
                                            : 'Sembunyikan',
                                        icon: Icon(
                                          _sembunyi
                                              ? Icons.visibility_outlined
                                              : Icons.visibility_off_outlined,
                                          size: 20,
                                        ),
                                        onPressed: () => setState(
                                          () => _sembunyi = !_sembunyi,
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
                                    onPressed: _sibuk ? null : _kirim,
                                    child: _isiTombol(
                                      'email',
                                      _TeksFlipY(
                                        kunci: ValueKey(_daftar),
                                        durasi: _durasi,
                                        alignment: Alignment.center,
                                        child: Text(
                                          _daftar
                                              ? 'Create Account'
                                              : 'Sign In',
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
                                        child: _TombolSosial(
                                          label: 'Google',
                                          logo: const _LogoGoogle(ukuran: 18),
                                          memuat: _proses == 'google',
                                          onPressed: _sibuk
                                              ? null
                                              : () => _jalankan(
                                                  'google',
                                                  'pengguna.google@demo',
                                                ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: _TombolSosial(
                                          label: 'Apple',
                                          logo: Transform.translate(
                                            offset: const Offset(0, -1),
                                            child: const Icon(
                                              Icons.apple_rounded,
                                              size: 20,
                                            ),
                                          ),
                                          memuat: _proses == 'apple',
                                          onPressed: _sibuk
                                              ? null
                                              : () => _jalankan(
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

  Widget _label(String teks, ColorScheme cs, {double bawah = 8}) => Padding(
    padding: EdgeInsets.only(bottom: bawah),
    child: Text(
      teks,
      style: TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w600,
        color: cs.onSurface,
      ),
    ),
  );

  Widget _isiTombol(String jenis, Widget isi, Color warnaSpinner) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      child: _proses == jenis
          ? SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: warnaSpinner,
              ),
            )
          : isi,
    );
  }
}

/// Baris atas simetris: identitas aplikasi di kiri, tombol bulat tema di kanan.
class _HeaderAtas extends StatelessWidget {
  final ColorScheme cs;
  const _HeaderAtas({required this.cs});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: cs.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.account_balance_wallet_rounded,
                size: 20,
                color: cs.primary,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'Saku Keuangan',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
                color: cs.onSurface,
              ),
            ),
          ],
        ),
        const TombolModeTema(),
      ],
    );
  }
}

class _JudulHalaman extends StatelessWidget {
  final bool daftar;
  final Duration durasi;
  final ColorScheme cs;

  const _JudulHalaman({
    required this.daftar,
    required this.durasi,
    required this.cs,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _TeksFlipY(
          kunci: ValueKey('judul_$daftar'),
          durasi: durasi,
          child: Text(
            daftar ? 'Buat akun baru' : 'Selamat datang',
            style: TextStyle(
              fontSize: 28,
              height: 1.15,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.7,
              color: cs.onSurface,
            ),
          ),
        ),
        const SizedBox(height: 6),
        _TeksFlipY(
          kunci: ValueKey('subjudul_$daftar'),
          // Sedikit jeda 60ms agar deskripsi berbalik berurutan setelah judul
          durasi: durasi + const Duration(milliseconds: 60),
          child: Text(
            daftar
                ? 'Mulai permudah pencatatan keuanganmu hari ini.'
                : 'Masukkan email untuk melanjutkan ke akunmu.',
            style: TextStyle(fontSize: 14.5, color: cs.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}

/// Efek animasi 3D Flip pada sumbu Y (seperti `animate-flip-y` di Tailwind CSS).
/// Efek animasi 3D Flip-Y ringan (GPU-friendly) dengan sudut halus.
class _TeksFlipY extends StatelessWidget {
  final Key kunci;
  final Widget child;
  final Duration durasi;
  final Alignment alignment;

  const _TeksFlipY({
    required this.kunci,
    required this.child,
    this.durasi = const Duration(milliseconds: 720),
    this.alignment = Alignment.centerLeft,
  });

  @override
  Widget build(BuildContext context) {
    const kurva = Curves.easeInOutCubic;
    // Sudut maksimal ~36 derajat (0.62 rad) agar putaran terasa organik & tidak patah
    const sudutMaks = 0.62;

    return RepaintBoundary(
      child: AnimatedSwitcher(
        duration: durasi,
        reverseDuration: durasi,
        layoutBuilder: (currentChild, previousChildren) => Stack(
          alignment: alignment,
          children: [
            ...previousChildren,
            if (currentChild != null) currentChild,
          ],
        ),
        transitionBuilder: (widget, animation) {
          final adalahMasuk = widget.key == kunci;

          return AnimatedBuilder(
            animation: animation,
            builder: (context, child) {
              if (adalahMasuk) {
                if (animation.value < 0.42) {
                  return const SizedBox.shrink();
                }
                final t = kurva.transform(
                  ((animation.value - 0.42) / 0.58).clamp(0.0, 1.0),
                );
                final sudut = (1.0 - t) * sudutMaks;

                return Opacity(
                  opacity: t,
                  child: Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.001)
                      ..rotateY(sudut),
                    child: child,
                  ),
                );
              } else {
                if (animation.value < 0.58) {
                  return const SizedBox.shrink();
                }
                final t = kurva.transform(
                  ((1.0 - animation.value) / 0.42).clamp(0.0, 1.0),
                );
                final sudut = -t * sudutMaks;

                return Opacity(
                  opacity: 1.0 - t,
                  child: Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.001)
                      ..rotateY(sudut),
                    child: child,
                  ),
                );
              }
            },
            child: widget,
          );
        },
        child: KeyedSubtree(key: kunci, child: child),
      ),
    );
  }
}

/// Saklar Sign In / Create Account dengan pil yang meluncur seirama dengan transisi tema.
class _SaklarMode extends StatelessWidget {
  final bool daftar;
  final Duration durasi;
  final ValueChanged<bool> onGanti;

  const _SaklarMode({
    required this.daftar,
    required this.durasi,
    required this.onGanti,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    const kurva = Curves.easeInOutCubic;

    Widget pilihan(String teks, bool nilai) {
      final aktif = daftar == nilai;
      return Expanded(
        child: Semantics(
          button: true,
          selected: aktif,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onGanti(nilai),
            child: Center(
              child: AnimatedDefaultTextStyle(
                duration: durasi,
                curve: kurva,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: aktif ? FontWeight.w600 : FontWeight.w500,
                  color: aktif ? cs.primary : cs.onSurfaceVariant,
                ),
                child: Text(teks),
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
          final lebarPil = box.maxWidth / 2;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: durasi,
                curve: kurva,
                left: daftar ? lebarPil : 0,
                top: 0,
                bottom: 0,
                width: lebarPil,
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
                  pilihan('Sign In', false),
                  pilihan('Create Account', true),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _TombolSosial extends StatelessWidget {
  final String label;
  final Widget logo;
  final bool memuat;
  final VoidCallback? onPressed;

  const _TombolSosial({
    required this.label,
    required this.logo,
    required this.memuat,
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
        child: memuat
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
class _LogoGoogle extends StatelessWidget {
  final double ukuran;
  const _LogoGoogle({this.ukuran = 18});

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        size: Size.square(ukuran),
        painter: _PelukisLogoGoogle(),
      ),
    );
  }
}

class _PelukisLogoGoogle extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final tebal = size.width * 0.21;
    final radius = (size.width - tebal) / 2;
    final rect = Rect.fromCircle(center: Offset(cx, cy), radius: radius);

    Paint cat(Color warna) => Paint()
      ..color = warna
      ..style = PaintingStyle.stroke
      ..strokeWidth = tebal
      ..strokeCap = StrokeCap.butt;

    // 4 busur warna resmi Google (Merah, Kuning, Hijau, Biru)
    canvas.drawArc(
      rect,
      -2.42,
      1.72,
      false,
      cat(const Color(0xFFEA4335)),
    ); // Merah
    canvas.drawArc(
      rect,
      2.42,
      1.44,
      false,
      cat(const Color(0xFFFBBC05)),
    ); // Kuning
    canvas.drawArc(
      rect,
      0.68,
      1.74,
      false,
      cat(const Color(0xFF34A853)),
    ); // Hijau
    canvas.drawArc(
      rect,
      -0.04,
      0.76,
      false,
      cat(const Color(0xFF4285F4)),
    ); // Biru

    // Palang horizontal huruf "G" berwarna biru
    final tinggiPalang = tebal * 0.92;
    canvas.drawRect(
      Rect.fromLTWH(cx, cy - tinggiPalang / 2, size.width * 0.48, tinggiPalang),
      Paint()..color = const Color(0xFF4285F4),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
