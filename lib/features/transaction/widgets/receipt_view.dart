import 'package:material_ui/material_ui.dart';

import '../repositories/receipt_storage.dart';

/// Baris bukti nota di detail transaksi. Ketuk untuk melihat layar penuh.
class ReceiptView extends StatelessWidget {
  final String fileName;
  const ReceiptView({super.key, required this.fileName});

  @override
  Widget build(BuildContext context) {
    final file = ReceiptStorage.file(fileName);

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.file(
          file,
          width: 44,
          height: 44,
          cacheWidth: 132,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined),
        ),
      ),
      title: const Text('Bukti Nota'),
      subtitle: const Text('Ketuk untuk melihat'),
      onTap: () => Navigator.of(context, rootNavigator: true).push(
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
      ),
    );
  }
}
