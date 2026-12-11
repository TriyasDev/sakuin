import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

class ItemNav {
  final IconData ikon;
  final String label;
  const ItemNav(this.ikon, this.label);
}

/// Navigasi bawah melayang: gaya sama dengan kolom input & saklar
/// (latar Cool Mist, sudut 12, tanpa garis). Lebar tiap tombol mengikuti
/// teksnya, dan pil aktif bergeser dengan durasi & kurva yang sama
/// seperti saklar Sign In / Create Account.
class NavBawah extends StatelessWidget {
  final List<ItemNav> item;
  final int indeks;
  final ValueChanged<int> onPilih;

  const NavBawah({
    super.key,
    required this.item,
    required this.indeks,
    required this.onPilih,
  });

  static const _tinggi = 52.0;
  static const _tepi = 4.0;
  static const _padH = 12.0;
  static const _ukuranIkon = 18.0;
  static const _jarak = 6.0;
  // Ketebalan sama untuk aktif & tidak aktif, supaya lebar tidak berubah.
  static const _gayaTeks = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 1.0,
  );

  double _lebarItem(String label, TextScaler skala) {
    final tp = TextPainter(
      text: TextSpan(text: label, style: _gayaTeks),
      textDirection: TextDirection.ltr,
      textScaler: skala,
      maxLines: 1,
    )..layout();
    final lebar = _padH * 2 + _ukuranIkon + _jarak + tp.width;
    tp.dispose();
    return lebar.ceilToDouble();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final skala = MediaQuery.textScalerOf(context);

    // Hitung lebar & posisi tiap tombol dari panjang teksnya.
    final lebar = [for (final it in item) _lebarItem(it.label, skala)];
    final kiri = <double>[];
    var x = 0.0;
    for (final l in lebar) {
      kiri.add(x);
      x += l;
    }

    final nav = Container(
      height: _tinggi,
      padding: const EdgeInsets.all(_tepi),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: SizedBox(
        width: x,
        child: Stack(
          children: [
            AnimatedPositioned(
              duration: durasiTransisi,
              curve: kurvaTransisi,
              left: kiri[indeks],
              width: lebar[indeks],
              top: 0,
              bottom: 0,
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
                for (var i = 0; i < item.length; i++)
                  SizedBox(
                    width: lebar[i],
                    child: _TombolNav(
                      item: item[i],
                      aktif: i == indeks,
                      onTap: () {
                        if (i == indeks) return;
                        HapticFeedback.selectionClick();
                        onPilih(i);
                      },
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );

    // Di layar sempit, navigasi mengecil sedikit alih-alih terpotong.
    return RepaintBoundary(
      child: FittedBox(fit: BoxFit.scaleDown, child: nav),
    );
  }
}

class _TombolNav extends StatelessWidget {
  final ItemNav item;
  final bool aktif;
  final VoidCallback onTap;

  const _TombolNav({
    required this.item,
    required this.aktif,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      selected: aktif,
      label: item.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: TweenAnimationBuilder<Color?>(
          tween: ColorTween(end: aktif ? cs.primary : cs.onSurfaceVariant),
          duration: durasiTransisi,
          curve: kurvaTransisi,
          builder: (context, warna, _) => Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(item.ikon, size: NavBawah._ukuranIkon, color: warna),
              const SizedBox(width: NavBawah._jarak),
              Text(
                item.label,
                maxLines: 1,
                softWrap: false,
                style: NavBawah._gayaTeks.copyWith(color: warna),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
