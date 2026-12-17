import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';


enum HistorySort { newest, oldest, highestAmount, lowestAmount }

class HistoryHeader extends StatelessWidget {
  final bool showBackButton;
  final bool searchMode;
  final TextEditingController searchController;
  final bool amountsHidden;
  final bool hasActiveSort;
  final VoidCallback onTogglePrivacy;
  final VoidCallback onToggleSearch;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onSortPressed;
  final VoidCallback onExportPressed;

  const HistoryHeader({
    super.key,
    required this.showBackButton,
    required this.searchMode,
    required this.searchController,
    required this.amountsHidden,
    required this.hasActiveSort,
    required this.onTogglePrivacy,
    required this.onToggleSearch,
    required this.onSearchChanged,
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
            if (showBackButton)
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
              tooltip: amountsHidden
                  ? 'Tampilkan nominal'
                  : 'Sembunyikan nominal',
              onPressed: onTogglePrivacy,
              icon: Icon(
                amountsHidden
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 21,
                color: cs.onSurfaceVariant,
              ),
              visualDensity: VisualDensity.compact,
            ),
            IconButton(
              tooltip: searchMode ? 'Tutup pencarian' : 'Cari transaksi',
              onPressed: onToggleSearch,
              icon: Icon(
                searchMode ? Icons.close_rounded : Icons.search_rounded,
                size: 22,
                color: searchMode ? cs.primary : cs.onSurface,
              ),
              visualDensity: VisualDensity.compact,
            ),
            IconButton(
              tooltip: 'Urutkan',
              onPressed: onSortPressed,
              icon: Icon(
                Icons.swap_vert_rounded,
                size: 22,
                color: hasActiveSort ? cs.primary : cs.onSurface,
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
          curve: appleCurve,
          child: searchMode
              ? Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: TextField(
                    controller: searchController,
                    autofocus: true,
                    autocorrect: false,
                    enableSuggestions: false,
                    textInputAction: TextInputAction.search,
                    inputFormatters: [LengthLimitingTextInputFormatter(60)],
                    onChanged: onSearchChanged,
                    decoration: InputDecoration(
                      hintText: 'Cari nama, catatan, kategori, dompet...',
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        size: 20,
                        color: cs.onSurfaceVariant,
                      ),
                      suffixIcon: searchController.text.isNotEmpty
                          ? IconButton(
                              tooltip: 'Bersihkan',
                              icon: const Icon(Icons.cancel_rounded, size: 18),
                              onPressed: () {
                                searchController.clear();
                                onSearchChanged('');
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
