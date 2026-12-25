import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Membaca total belanja dari foto nota, sepenuhnya di perangkat.
/// Mengembalikan null jika tidak yakin, agar nominal tidak ditebak.
Future<int?> readReceiptTotal(String path) async {
  final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
  try {
    final result = await recognizer.processImage(InputImage.fromFilePath(path));
    final lines = [for (final block in result.blocks) ...block.lines];
    return findTotal(_toRows(lines));
  } catch (_) {
    return null;
  } finally {
    await recognizer.close();
  }
}

/// Gabungkan teks yang sejajar: label "TOTAL" dan angkanya sering
/// terbaca sebagai dua potongan terpisah.
List<String> _toRows(List<TextLine> lines) {
  lines.sort(
    (a, b) => a.boundingBox.center.dy.compareTo(b.boundingBox.center.dy),
  );
  final rows = <List<TextLine>>[];
  for (final line in lines) {
    final last = rows.isEmpty ? null : rows.last.first.boundingBox;
    if (last != null &&
        (line.boundingBox.center.dy - last.center.dy).abs() <
            last.height * 0.6) {
      rows.last.add(line);
    } else {
      rows.add([line]);
    }
  }
  return [
    for (final row in rows)
      (row..sort((a, b) => a.boundingBox.left.compareTo(b.boundingBox.left)))
          .map((line) => line.text)
          .join(' '),
  ];
}

// Urutan = prioritas.
final _keywords = [
  RegExp(r'grand\s*total|total\s*(bayar|belanja|tagihan|pembayaran)'),
  RegExp(r'\btotal\b'),
  RegExp(r'jumlah\s*(bayar|tagihan)'),
];

final _ignored = RegExp(
  r'sub\s*-?\s*total|total\s*(item|qty|disk|disc|hemat|poin)|kembali|change|tunai|cash',
);

int? findTotal(List<String> rows) {
  for (final keyword in _keywords) {
    // Dari bawah: total akhir biasanya paling bawah.
    for (var i = rows.length - 1; i >= 0; i--) {
      final row = rows[i].toLowerCase();
      if (!keyword.hasMatch(row) || _ignored.hasMatch(row)) continue;

      var amount = _lastAmount(row);
      // Angka kadang berada di baris bawahnya.
      if (amount == null && i + 1 < rows.length) {
        final next = rows[i + 1].toLowerCase();
        if (!_ignored.hasMatch(next)) amount = _lastAmount(next);
      }
      if (amount != null) return amount;
    }
  }
  return null;
}

/// Mendukung 35.000, 35,000, 35000, dan 35.000,00.
int? _lastAmount(String row) {
  // OCR sering membaca angka 0 sebagai huruf o.
  final fixed = row.replaceAllMapped(
    RegExp(r'\d[\do.,]*'),
    (m) => m[0]!.replaceAll('o', '0'),
  );
  final matches = RegExp(
    r'(?<![\d.,])(\d{1,3}(?:[.,]\d{3})+|\d{3,9})(?:[.,]\d{2})?(?![\d.,]*\d)',
  ).allMatches(fixed);
  if (matches.isEmpty) return null;
  final value = int.tryParse(matches.last[1]!.replaceAll(RegExp(r'[.,]'), ''));
  return value != null && value >= 100 ? value : null;
}
