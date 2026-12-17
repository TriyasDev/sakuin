import 'package:material_ui/material_ui.dart';

/// Pembungkus card standar halaman Statistik: border tipis, tanpa shadow.
class StatsCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const StatsCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.75)),
      ),
      child: child,
    );
  }
}

/// Titik indikator kecil untuk legenda.
class StatsDot extends StatelessWidget {
  final Color color;
  final double size;

  const StatsDot({super.key, required this.color, this.size = 8});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

/// Hijau semantik, adaptif terang/gelap (sama dengan Beranda & Riwayat).
Color statsPositiveColor(BuildContext context) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return dark ? const Color(0xFF4ADE80) : const Color(0xFF15803D);
}
