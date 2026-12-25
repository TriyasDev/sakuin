import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

/// Pilih sumber foto lalu kembalikan lokasi filenya (null jika batal).
Future<String?> pickReceiptPhoto(BuildContext context) async {
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    showDragHandle: true,
    useSafeArea: true,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('Ambil foto'),
            onTap: () => Navigator.pop(ctx, ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Pilih dari galeri'),
            onTap: () => Navigator.pop(ctx, ImageSource.gallery),
          ),
        ],
      ),
    ),
  );
  if (source == null) return null;

  try {
    // Diperkecil agar hemat memori dan penyimpanan.
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 2048,
      maxHeight: 2048,
      imageQuality: 90,
    );
    return file?.path;
  } on PlatformException {
    if (!context.mounted) return null;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: const Text(
          'Foto tidak bisa diambil. Periksa izin kamera atau galeri.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
    return null;
  }
}

enum _ReceiptAction { replace, toggleSave, remove }

/// Kolom Bukti Nota: kosong = ketuk untuk mengambil foto,
/// terisi = thumbnail, ketuk untuk melihat layar penuh.
class ReceiptField extends StatelessWidget {
  final InputDecoration decoration;
  final TextStyle textStyle;
  final ImageProvider? image;
  final bool hasReceipt;
  final bool savePhoto;
  final VoidCallback onPick;
  final VoidCallback onToggleSave;
  final VoidCallback onRemove;

  const ReceiptField({
    super.key,
    required this.decoration,
    required this.textStyle,
    required this.image,
    required this.hasReceipt,
    required this.savePhoto,
    required this.onPick,
    required this.onToggleSave,
    required this.onRemove,
  });

  void _open(BuildContext context) {
    FocusScope.of(context).unfocus();
    final photo = image;
    if (photo == null) return;
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => _ReceiptPreview(image: photo),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    // Tinggi isi dibuat tetap agar kolom tidak berubah saat terisi.
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: hasReceipt ? () => _open(context) : onPick,
      child: InputDecorator(
        decoration: decoration.copyWith(
          contentPadding: const EdgeInsets.fromLTRB(14, 8, 4, 8),
        ),
        child: SizedBox(
          height: 32,
          child: Row(
            children: [
              if (image != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Image(
                    image: ResizeImage(image!, width: 96),
                    width: 32,
                    height: 32,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Text(
                  !hasReceipt
                      ? 'Scan nota'
                      : savePhoto
                      ? 'Foto akan disimpan'
                      : 'Foto tidak disimpan',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: hasReceipt
                      ? textStyle
                      : textStyle.copyWith(color: cs.onSurfaceVariant),
                ),
              ),
              if (!hasReceipt)
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: Icon(
                    Icons.photo_camera_outlined,
                    size: 18,
                    color: cs.onSurfaceVariant,
                  ),
                )
              else
                PopupMenuButton<_ReceiptAction>(
                  tooltip: 'Opsi nota',
                  padding: EdgeInsets.zero,
                  icon: const Icon(Icons.more_vert_rounded, size: 18),
                  onSelected: (action) => switch (action) {
                    _ReceiptAction.replace => onPick(),
                    _ReceiptAction.toggleSave => onToggleSave(),
                    _ReceiptAction.remove => onRemove(),
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(
                      value: _ReceiptAction.replace,
                      child: Text('Scan ulang'),
                    ),
                    PopupMenuItem(
                      value: _ReceiptAction.toggleSave,
                      child: Text(
                        savePhoto ? 'Jangan simpan foto' : 'Simpan foto',
                      ),
                    ),
                    const PopupMenuItem(
                      value: _ReceiptAction.remove,
                      child: Text('Hapus nota'),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReceiptPreview extends StatelessWidget {
  final ImageProvider image;
  const _ReceiptPreview({required this.image});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bukti Nota')),
      body: SafeArea(
        child: InteractiveViewer(
          maxScale: 5,
          child: SizedBox.expand(
            child: Image(image: image, fit: BoxFit.contain),
          ),
        ),
      ),
    );
  }
}
