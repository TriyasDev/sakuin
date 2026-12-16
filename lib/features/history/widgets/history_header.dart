import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';

enum UrutanRiwayat { terbaru, terlama, nominalTerbesar, nominalTerkecil }

class HistoryHeader extends StatelessWidget {
  final bool tampilkanTombolKembali;
  final bool modeCari;
  final TextEditingController cariController;
  final bool nominalTersembunyi;
  final bool adaSortAktif;
  final VoidCallback onTogglePrivasi;
  final VoidCallback onToggleCari;
  final ValueChanged<String> onCariChanged;
  final VoidCallback onSortPressed;
  final VoidCallback onExportPressed;

  const HistoryHeader({
    super.key,
    required this.tampilkanTombolKembali,
    required this.modeCari,
    required this.cariController,
    required this.nominalTersembunyi,
    required this.adaSortAktif,
    required this.onTogglePrivasi,
    required this.onToggleCari,
    required this.onCariChanged,
    required this.onSortPressed,
    required this.onExportPressed,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            if (tampilkanTombolKembali)
              IconButton(
                tooltip: 'Kembali',
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back_rounded, size: 22),
                color: cs.onSurface,
                visualDensity: VisualDensity.compact,
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Personal Finance',
                    style: tt.labelMedium?.copyWith(
                      color: cs.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Riwayat',
                    style: tt.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                      color: cs.onSurface,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: nominalTersembunyi
                  ? 'Tampilkan nominal'
                  : 'Sembunyikan nominal',
              onPressed: onTogglePrivasi,
              icon: Icon(
                nominalTersembunyi
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 21,
                color: cs.onSurfaceVariant,
              ),
              visualDensity: VisualDensity.compact,
            ),
            IconButton(
              tooltip: modeCari ? 'Tutup pencarian' : 'Cari transaksi',
              onPressed: onToggleCari,
              icon: Icon(
                modeCari ? Icons.close_rounded : Icons.search_rounded,
                size: 22,
                color: modeCari ? cs.primary : cs.onSurface,
              ),
              visualDensity: VisualDensity.compact,
            ),
            IconButton(
              tooltip: 'Urutkan',
              onPressed: onSortPressed,
              icon: Icon(
                Icons.swap_vert_rounded,
                size: 22,
                color: adaSortAktif ? cs.primary : cs.onSurface,
              ),
              visualDensity: VisualDensity.compact,
            ),
            IconButton(
              tooltip: 'Ekspor CSV / PDF',
              onPressed: onExportPressed,
              icon: Icon(
                Icons.ios_share_rounded,
                size: 20,
                color: cs.onSurface,
              ),
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 240),
          curve: kurvaApple,
          child: modeCari
              ? Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: TextField(
                    controller: cariController,
                    autofocus: true,
                    autocorrect: false,
                    enableSuggestions: false,
                    textInputAction: TextInputAction.search,
                    inputFormatters: [LengthLimitingTextInputFormatter(60)],
                    onChanged: onCariChanged,
                    decoration: InputDecoration(
                      hintText: 'Cari nama, catatan, kategori, dompet...',
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        size: 20,
                        color: cs.onSurfaceVariant,
                      ),
                      suffixIcon: cariController.text.isNotEmpty
                          ? IconButton(
                              tooltip: 'Bersihkan',
                              icon: const Icon(Icons.cancel_rounded, size: 18),
                              onPressed: () {
                                cariController.clear();
                                onCariChanged('');
                              },
                            )
                          : null,
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}
