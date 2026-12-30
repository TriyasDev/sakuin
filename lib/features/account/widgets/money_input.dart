import 'package:flutter/services.dart';

import '../../../shared/models/account_model.dart';

/// Titik ribuan otomatis; koma untuk sen pada mata uang asing.
class MoneyFormatter extends TextInputFormatter {
  final Currency currency;
  const MoneyFormatter(this.currency);

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var text = newValue.text;
    final cursor = newValue.selection.end;
    // Keypad yang hanya punya titik: titik yang baru diketik dianggap koma.
    if (currency.decimals > 0 &&
        text.length == oldValue.text.length + 1 &&
        cursor > 0 &&
        text[cursor - 1] == '.') {
      text = text.replaceRange(cursor - 1, cursor, ',');
    }

    final parts = text.split(',');
    var whole = parts.first.replaceAll(RegExp(r'\D'), '');
    whole = whole.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    if (whole.length > 13) return oldValue;
    final hasComma = currency.decimals > 0 && parts.length > 1;
    if (whole.isEmpty && !hasComma) return const TextEditingValue();

    var result = (whole.isEmpty ? '0' : whole).replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );
    if (hasComma) {
      final cents = parts[1].replaceAll(RegExp(r'\D'), '');
      result += ',${cents.length > 2 ? cents.substring(0, 2) : cents}';
    }
    return TextEditingValue(
      text: result,
      selection: TextSelection.collapsed(offset: result.length),
    );
  }
}
