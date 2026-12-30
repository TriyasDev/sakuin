import 'package:material_ui/material_ui.dart';

import '../../../shared/models/account_model.dart';
import '../../transaction/providers/transaction_scope.dart';
import '../../transaction/widgets/add_transaction_sheet.dart'
    show KeyboardPadding, fieldDecoration, fieldText;

/// Pilihan cepat: nama, jenis, mata uang, warna.
const _presets = [
  ('BCA', AccountKind.bank, Currency.idr, 0xFF0060AF),
  ('Mandiri', AccountKind.bank, Currency.idr, 0xFF003D79),
  ('BRI', AccountKind.bank, Currency.idr, 0xFF00529C),
  ('BNI', AccountKind.bank, Currency.idr, 0xFFF15A23),
  ('GoPay', AccountKind.ewallet, Currency.idr, 0xFF00AA13),
  ('DANA', AccountKind.ewallet, Currency.idr, 0xFF118EEA),
  ('OVO', AccountKind.ewallet, Currency.idr, 0xFF4C3494),
  ('Tunai', AccountKind.cash, Currency.idr, 0xFF15803D),
  ('Wise', AccountKind.bank, Currency.usd, 0xFF2F5711),
  ('PayPal', AccountKind.ewallet, Currency.usd, 0xFF003087),
];

const _kindLabels = {
  AccountKind.bank: 'Bank',
  AccountKind.ewallet: 'E-wallet',
  AccountKind.cash: 'Tunai',
};

Future<void> showAccountForm(BuildContext context, {Account? account}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    constraints: const BoxConstraints(maxWidth: 560),
    builder: (_) => _AccountForm(account: account),
  );
}

/// "1.250.000" -> 1250000; mata uang asing: "1.000,50" -> 100050.
int _parseMoney(String text, Currency currency) {
  var whole = text;
  var cents = '00';
  if (currency.decimals > 0) {
    final match = RegExp(r'[.,](\d{1,2})$').firstMatch(text);
    if (match != null) {
      whole = text.substring(0, match.start);
      cents = match[1]!.padRight(2, '0');
    }
  }
  final value = int.tryParse(whole.replaceAll(RegExp(r'\D'), '')) ?? 0;
  return currency.decimals == 0 ? value : value * 100 + int.parse(cents);
}

class _AccountForm extends StatefulWidget {
  final Account? account;
  const _AccountForm({this.account});

  @override
  State<_AccountForm> createState() => _AccountFormState();
}

class _AccountFormState extends State<_AccountForm> {
  late final _old = widget.account;
  late final _name = TextEditingController(text: _old?.name ?? '');
  late final _balance = TextEditingController(
    text: _old == null
        ? ''
        : _old.currency
              .format(_old.openingBalance)
              .replaceFirst('${_old.currency.symbol} ', ''),
  );
  late final _rate = TextEditingController(
    text: _old == null || _old.currency == Currency.idr
        ? ''
        : _old.openingRate.round().toString(),
  );
  late AccountKind _kind = _old?.kind ?? AccountKind.bank;
  late Currency _currency = _old?.currency ?? Currency.idr;
  late int _color = _old?.color ?? 0xFF0175C2;
  String? _error;

  /// Akun Utama dipakai sebagai bawaan, jadi tidak boleh diganti.
  bool get _isMain => _old?.id == 'acc-main';

  @override
  void dispose() {
    _name.dispose();
    _balance.dispose();
    _rate.dispose();
    super.dispose();
  }

  Future<void> _save({bool? archived}) async {
    final tx = TransactionScope.read(context);
    final name = _name.text.trim();
    final rate = double.tryParse(_rate.text.replaceAll(RegExp(r'\D'), ''));

    String? error;
    if (name.isEmpty) {
      error = 'Nama akun wajib diisi.';
    } else if (tx.allAccounts.any(
      (a) => a.id != _old?.id && a.name.toLowerCase() == name.toLowerCase(),
    )) {
      error = 'Nama akun sudah dipakai.';
    } else if (_currency != Currency.idr && (rate == null || rate <= 0)) {
      error = 'Isi kurs ke rupiah.';
    }
    if (error != null) {
      setState(() => _error = error);
      return;
    }

    await tx.saveAccount(
      Account(
        id: _old?.id ?? 'acc-${DateTime.now().microsecondsSinceEpoch}',
        name: name,
        kind: _kind,
        currency: _currency,
        openingBalance: _parseMoney(_balance.text, _currency),
        openingRate: _currency == Currency.idr ? 1 : rate!,
        color: _color,
        archived: archived ?? _old?.archived ?? false,
      ),
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    const gap = SizedBox(height: 16);
    // Mata uang dikunci jika akun sudah punya transaksi.
    final used = TransactionScope.of(context).items
        .any((t) => t.accountId == _old?.id && _old != null);

    return KeyboardPadding(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _old == null ? 'Tambah Akun' : 'Edit Akun',
              style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            gap,
            if (_old == null) ...[
              Wrap(
                spacing: 8,
                children: [
                  for (final (name, kind, currency, color) in _presets)
                    ActionChip(
                      label: Text(name),
                      onPressed: () => setState(() {
                        _name.text = name;
                        _kind = kind;
                        _currency = currency;
                        _color = color;
                        _error = null;
                      }),
                    ),
                ],
              ),
              gap,
            ],
            TextField(
              controller: _name,
              enabled: !_isMain,
              maxLength: 40,
              style: fieldText,
              decoration: fieldDecoration(cs, 'Nama akun'),
            ),
            gap,
            DropdownButtonFormField<AccountKind>(
              key: ValueKey(_kind),
              initialValue: _kind,
              decoration: fieldDecoration(cs, 'Jenis'),
              items: [
                for (final k in AccountKind.values)
                  DropdownMenuItem(value: k, child: Text(_kindLabels[k]!)),
              ],
              onChanged: (k) => setState(() => _kind = k!),
            ),
            gap,
            DropdownButtonFormField<Currency>(
              key: ValueKey(_currency),
              initialValue: _currency,
              decoration: fieldDecoration(cs, 'Mata uang'),
              items: [
                for (final c in Currency.values)
                  DropdownMenuItem(value: c, child: Text(c.code)),
              ],
              onChanged: used || _isMain
                  ? null
                  : (c) => setState(() => _currency = c!),
            ),
            gap,
            TextField(
              controller: _balance,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              style: fieldText,
              decoration: fieldDecoration(
                cs,
                'Saldo awal',
                hint: '0',
                prefix: '${_currency.symbol} ',
              ),
            ),
            if (_currency != Currency.idr) ...[
              gap,
              TextField(
                controller: _rate,
                keyboardType: TextInputType.number,
                style: fieldText,
                decoration: fieldDecoration(
                  cs,
                  'Kurs: 1 ${_currency.code} = Rp',
                ),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: TextStyle(color: cs.error)),
            ],
            gap,
            FilledButton(onPressed: _save, child: const Text('Simpan Akun')),
            if (_old != null && !_isMain) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => _save(archived: !_old.archived),
                child: Text(_old.archived ? 'Aktifkan lagi' : 'Arsipkan akun'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
