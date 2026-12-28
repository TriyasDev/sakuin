import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../repositories/receipt_storage.dart';

/// Baris bukti nota di detail transaksi.
/// - Thumbnail lebih besar (72) dengan border yang sama seperti field lain.
/// - Ketuk thumbnail → layar penuh (InteractiveViewer).
/// - Tombol "Ganti" → panggil [onRetake] untuk memindai ulang.
/// - Tombol "Hapus" → panggil [onDelete] untuk menghapus file.
class ReceiptView extends StatelessWidget {
  final String fileName;
  final VoidCallback? onRetake;
  final VoidCallback? onDelete;

  const ReceiptView({
    super.key,
    required this.fileName,
    this.onRetake,
    this.onDelete,
  });

  void _openFullScreen(BuildContext context, File file) {
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Bukti Nota')),
          body: SafeArea(
            child: InteractiveViewer(
              maxScale: 5,
              child: SizedBox.expand(
                child: Image.file(file, fit: BoxFit.contain),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final file = ReceiptStorage.file(fileName);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Row(
        children: [
          // Thumbnail lebih besar + border, bisa diketuk untuk fullscreen.
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _openFullScreen(context, file),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  border: Border.all(color: cs.outlineVariant),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Image.file(
                  file,
                  cacheWidth: 216,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Icon(
                    Icons.broken_image_outlined,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Bukti Nota',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: cs.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Ketuk gambar untuk melihat',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: cs.onSurfaceVariant),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    if (onRetake != null)
                      _ActionChip(
                        icon: Icons.refresh_rounded,
                        label: 'Ganti',
                        onTap: onRetake!,
                      ),
                    if (onRetake != null && onDelete != null)
                      const SizedBox(width: 8),
                    if (onDelete != null)
                      _ActionChip(
                        icon: Icons.delete_outline_rounded,
                        label: 'Hapus',
                        color: cs.error,
                        onTap: onDelete!,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;
  final VoidCallback onTap;

  const _ActionChip({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final fg = color ?? cs.primary;

    return Material(
      color: cs.surfaceContainerLow,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: fg),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
