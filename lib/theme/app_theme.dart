import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// Kurva standar bergaya Apple (iOS fluid deceleration).
const kurvaApple = Cubic(0.22, 1.0, 0.36, 1.0);

/// Durasi & kurva BERSAMA untuk saklar Sign In/Create Account, teks lift,
/// dan transisi lingkaran ganti tema, supaya semuanya terasa satu irama.
/// Ubah di sini saja kalau ingin lebih cepat/lambat.
const durasiTransisi = Duration(milliseconds: 820);
const kurvaTransisi = Curves.easeInOutCubic;

/// Simulasi pegas khas iOS untuk gerakan yang organik tanpa memantul berlebihan.
final pegasApple = SpringDescription.withDampingRatio(
  mass: 1.0,
  stiffness: 380.0,
  ratio: 0.92,
);

/// Kumpulan warna untuk satu mode (terang atau gelap).
class WarnaMode {
  final Color aksen;
  final Color diAksen;
  final Color latar;
  final Color permukaan;
  final Color teks;
  final Color teksRedup;
  final Color salah;

  const WarnaMode({
    required this.aksen,
    required this.diAksen,
    required this.latar,
    required this.permukaan,
    required this.teks,
    required this.teksRedup,
    required this.salah,
  });
}

/// Satu tema = palet mode terang + palet mode gelap.
class TemaSaku {
  final String id;
  final String nama;
  final WarnaMode terang;
  final WarnaMode gelap;
  final bool premium;

  const TemaSaku({
    required this.id,
    required this.nama,
    required this.terang,
    required this.gelap,
    this.premium = false,
  });
}

/// Tema gratis: Flutter Blue.
const temaBawaan = TemaSaku(
  id: 'flutter-blue',
  nama: 'Flutter Blue',
  terang: WarnaMode(
    aksen: Color(0xFF0175C2),
    diAksen: Color(0xFFFFFFFF),
    latar: Color(0xFFF8FAFC),
    permukaan: Color(0xFFEFF4F9),
    teks: Color(0xFF0F172A),
    teksRedup: Color(0xFF64748B),
    salah: Color(0xFFDC2626),
  ),
  gelap: WarnaMode(
    aksen: Color(0xFF38BDF8),
    diAksen: Color(0xFF0B1120),
    latar: Color(0xFF0B1120),
    permukaan: Color(0xFF162032),
    teks: Color(0xFFF1F5F9),
    teksRedup: Color(0xFF94A3B8),
    salah: Color(0xFFF87171),
  ),
);

final temaAktif = ValueNotifier<TemaSaku>(temaBawaan);
final pengaturMode = ValueNotifier<ThemeMode>(ThemeMode.system);

final Map<String, ThemeData> _cacheTema = {};

ThemeData buatTema(Brightness kecerahan, TemaSaku tema) {
  final kunci = '${tema.id}_${kecerahan.name}';
  return _cacheTema.putIfAbsent(kunci, () => _rakitTema(kecerahan, tema));
}

ThemeData _rakitTema(Brightness kecerahan, TemaSaku tema) {
  final w = kecerahan == Brightness.dark ? tema.gelap : tema.terang;
  final garis = Color.lerp(w.permukaan, w.teksRedup, 0.22)!;

  final skema = ColorScheme(
    brightness: kecerahan,
    primary: w.aksen,
    onPrimary: w.diAksen,
    secondary: w.aksen,
    onSecondary: w.diAksen,
    error: w.salah,
    onError: Colors.white,
    surface: w.latar,
    onSurface: w.teks,
    onSurfaceVariant: w.teksRedup,
    outline: garis,
    outlineVariant: garis,
    surfaceContainerLow: w.permukaan,
  );

  OutlineInputBorder bingkai(Color warna, [double tebal = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: warna, width: tebal),
      );
  final tanpaGaris = OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide.none,
  );

  final bentuk = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(12),
  );
  const teksTombol = TextStyle(fontSize: 15, fontWeight: FontWeight.w600);

  return ThemeData(
    useMaterial3: true,
    brightness: kecerahan,
    colorScheme: skema,
    scaffoldBackgroundColor: w.latar,
    dividerTheme: DividerThemeData(color: garis, thickness: 1, space: 1),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: w.permukaan,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      hintStyle: TextStyle(color: w.teksRedup, fontSize: 15),
      suffixIconColor: w.teksRedup,
      border: tanpaGaris,
      enabledBorder: tanpaGaris,
      focusedBorder: bingkai(w.aksen, 1.5),
      errorBorder: bingkai(w.salah),
      focusedErrorBorder: bingkai(w.salah, 1.5),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: w.aksen,
        foregroundColor: w.diAksen,
        disabledBackgroundColor: w.aksen.withValues(alpha: 0.7),
        disabledForegroundColor: w.diAksen,
        minimumSize: const Size.fromHeight(50),
        shape: bentuk,
        textStyle: teksTombol,
        elevation: 0,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: w.teks,
        disabledForegroundColor: w.teksRedup,
        minimumSize: const Size.fromHeight(50),
        side: BorderSide(color: garis),
        shape: bentuk,
        textStyle: teksTombol,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: w.aksen,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
      ),
    ),
  );
}

/// Transisi tema Circular Reveal ringan (120Hz-ready) menggunakan ClipOval tunggal.
class PengungkapTema extends StatefulWidget {
  final Widget child;
  const PengungkapTema({super.key, required this.child});

  static PengungkapTemaState? of(BuildContext context) =>
      context.findAncestorStateOfType<PengungkapTemaState>();

  @override
  State<PengungkapTema> createState() => PengungkapTemaState();
}

class PengungkapTemaState extends State<PengungkapTema>
    with SingleTickerProviderStateMixin {
  static const _durasi = durasiTransisi;

  final GlobalKey _batasKey = GlobalKey();
  late final AnimationController _ctrl;
  late final Animation<double> _kurva;

  ui.Image? _tangkapanLama;
  Offset _pusat = Offset.zero;
  double _radiusMaks = 0;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: _durasi);
    _kurva = CurvedAnimation(parent: _ctrl, curve: kurvaTransisi);
    _ctrl.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _bersihkanGambar();
        if (mounted) setState(() {});
      }
    });
  }

  void _bersihkanGambar() {
    _tangkapanLama?.dispose();
    _tangkapanLama = null;
  }

  @override
  void dispose() {
    _bersihkanGambar();
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> gantiModeDenganLingkaran({
    required ThemeMode modeBaru,
    required Offset titikAsal,
  }) async {
    if (_ctrl.isAnimating) return;

    final boundary =
        _batasKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null || !mounted) {
      pengaturMode.value = modeBaru;
      return;
    }

    final ukuran = boundary.size;
    final dx = math.max(titikAsal.dx, ukuran.width - titikAsal.dx);
    final dy = math.max(titikAsal.dy, ukuran.height - titikAsal.dy);
    final radiusAkhir = math.sqrt(dx * dx + dy * dy);

    try {
      final dpr = math.min(View.of(context).devicePixelRatio, 2.0);
      final gambar = await boundary.toImage(pixelRatio: dpr);
      if (!mounted) {
        gambar.dispose();
        return;
      }

      _bersihkanGambar();
      setState(() {
        _tangkapanLama = gambar;
        _pusat = titikAsal;
        _radiusMaks = radiusAkhir;
      });

      pengaturMode.value = modeBaru;
      _ctrl.duration = _durasi;
      _ctrl.forward(from: 0);
    } catch (_) {
      pengaturMode.value = modeBaru;
    }
  }

  @override
  Widget build(BuildContext context) {
    final temaBaru = RepaintBoundary(key: _batasKey, child: widget.child);

    if (_tangkapanLama == null) {
      return temaBaru;
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        // Lapisan bawah: snapshot tema lama yang statis (zero-cost)
        IgnorePointer(
          child: RawImage(image: _tangkapanLama, fit: BoxFit.fill),
        ),
        // Lapisan atas: tema baru diungkap via ClipOval tunggal (hardware-accelerated)
        AnimatedBuilder(
          animation: _kurva,
          builder: (context, child) {
            return ClipOval(
              clipper: _KlipLingkaranMulus(
                pusat: _pusat,
                radius: _radiusMaks * _kurva.value,
              ),
              child: child,
            );
          },
          child: temaBaru,
        ),
      ],
    );
  }
}

class _KlipLingkaranMulus extends CustomClipper<Rect> {
  final Offset pusat;
  final double radius;

  const _KlipLingkaranMulus({required this.pusat, required this.radius});

  @override
  Rect getClip(Size size) => Rect.fromCircle(center: pusat, radius: radius);

  @override
  bool shouldReclip(_KlipLingkaranMulus oldClipper) =>
      oldClipper.radius != radius || oldClipper.pusat != pusat;
}

/// Tombol ikon polos dengan transisi rotasi + skala presisi ala iOS.
class TombolModeTema extends StatelessWidget {
  const TombolModeTema({super.key});

  void _tekan(BuildContext context, bool gelap) {
    final modeBaru = gelap ? ThemeMode.light : ThemeMode.dark;
    final box = context.findRenderObject() as RenderBox?;
    if (box != null) {
      final pusatTombol = box.localToGlobal(box.size.center(Offset.zero));
      final pengungkap = PengungkapTema.of(context);
      if (pengungkap != null) {
        pengungkap.gantiModeDenganLingkaran(
          modeBaru: modeBaru,
          titikAsal: pusatTombol,
        );
        return;
      }
    }
    pengaturMode.value = modeBaru;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final gelap = Theme.of(context).brightness == Brightness.dark;

    return IconButton(
      tooltip: gelap ? 'Ubah ke mode terang' : 'Ubah ke mode gelap',
      color: cs.onSurfaceVariant,
      onPressed: () => _tekan(context, gelap),
      icon: AnimatedSwitcher(
        duration: durasiTransisi,
        switchInCurve: kurvaTransisi,
        switchOutCurve: kurvaTransisi,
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
          gelap ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
          key: ValueKey(gelap),
        ),
      ),
    );
  }
}
