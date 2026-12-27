import 'dart:io';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path_provider/path_provider.dart';

/// Menyimpan foto nota di folder aplikasi. Database hanya menyimpan nama file.
class ReceiptStorage {
  static late final Directory _dir;

  /// Panggil sekali di main() sebelum runApp.
  static Future<void> init() async {
    final docs = await getApplicationDocumentsDirectory();
    _dir = await Directory('${docs.path}/receipts').create(recursive: true);
  }

  static File file(String name) => File('${_dir.path}/$name');

  /// Kompres ke WebP. Jika gagal, salin foto asli agar tidak hilang.
  static Future<String?> save(String sourcePath) async {
    final stamp = DateTime.now().microsecondsSinceEpoch;
    try {
      final name = '$stamp.webp';
      final result = await FlutterImageCompress.compressAndGetFile(
        sourcePath,
        file(name).path,
        format: CompressFormat.webp,
        quality: 75,
        // Sisi terpendek dijaga 1080 px agar teks nota tetap terbaca.
        minWidth: 1080,
        minHeight: 1080,
      );
      if (result != null) return name;
    } catch (_) {
      // Lanjut ke cadangan di bawah.
    }
    try {
      final name = '$stamp.jpg';
      await File(sourcePath).copy(file(name).path);
      return name;
    } catch (_) {
      return null;
    }
  }

  static Future<void> delete(String fileName) async {
    final f = file(fileName);
    if (await f.exists()) await f.delete();
  }

  /// Hapus foto yang sudah tidak dipakai transaksi mana pun.
  static Future<void> cleanup(Set<String> used) async {
    await for (final entity in _dir.list()) {
      if (entity is File && !used.contains(entity.uri.pathSegments.last)) {
        await entity.delete();
      }
    }
  }
}
