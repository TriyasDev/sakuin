import 'transaction_model.dart';

enum AccountKind { bank, ewallet, cash }

/// Nominal disimpan sebagai bilangan bulat satuan terkecil:
/// IDR = rupiah, USD/SGD/MYR = sen.
enum Currency {
  idr('IDR', 'Rp', 0),
  usd('USD', 'US\$', 2),
  sgd('SGD', 'S\$', 2),
  myr('MYR', 'RM', 2);

  final String code;
  final String symbol;
  final int decimals;
  const Currency(this.code, this.symbol, this.decimals);

  static Currency fromCode(String code) =>
      values.firstWhere((c) => c.code == code, orElse: () => idr);

  /// Teks isian -> satuan terkecil. "1.000,50" (USD) -> 100050
  int parse(String text) {
    final parts = text.replaceAll('.', '').split(',');
    final whole = int.tryParse(parts.first) ?? 0;
    if (decimals == 0) return whole;
    final cents = parts.length > 1 ? parts[1].padRight(2, '0') : '00';
    return whole * 100 + (int.tryParse(cents.substring(0, 2)) ?? 0);
  }

  /// Satuan terkecil -> teks isian tanpa simbol.
  String input(int value) => format(value.abs()).substring(symbol.length + 1);

  /// 1250 (USD) -> "US$ 12,50"
  String format(int value) {
    final abs = value.abs();
    final unit = decimals == 0 ? 1 : 100;
    final whole = (abs ~/ unit).toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );
    final fraction = decimals == 0
        ? ''
        : ',${(abs % unit).toString().padLeft(2, '0')}';
    return '${value < 0 ? '-' : ''}$symbol $whole$fraction';
  }
}

class Account {
  final String id;
  final String name;
  final AccountKind kind;
  final Currency currency;
  final int openingBalance;
  final double openingRate; // rupiah per 1 unit mata uang
  final int color;
  final bool archived;

  const Account({
    required this.id,
    required this.name,
    required this.kind,
    this.currency = Currency.idr,
    this.openingBalance = 0,
    this.openingRate = 1,
    this.color = 0xFF0175C2,
    this.archived = false,
  });

  /// Saldo dalam mata uang akun ini.
  int balance(List<TransactionItem> items) {
    var total = openingBalance;
    for (final t in items) {
      if (t.accountId == id) {
        total += t.type == TransactionType.income ? t.amount : -t.amount;
      }
      if (t.type == TransactionType.transfer && t.toAccountId == id) {
        total += t.toAmount ?? t.amount;
      }
    }
    return total;
  }

  /// Saldo dalam rupiah, memakai kurs yang diisi pengguna.
  int idrValue(List<TransactionItem> items) {
    final value = balance(items);
    if (currency == Currency.idr) return value;
    return (value / 100 * openingRate).round();
  }
}
