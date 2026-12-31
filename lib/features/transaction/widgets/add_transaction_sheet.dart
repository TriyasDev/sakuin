import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/models/account_model.dart';
import '../../../shared/models/transaction_model.dart';
import '../models/transaction_category.dart';
import '../models/transaction_suggestion.dart';
import '../providers/transaction_scope.dart';
import '../../account/widgets/money_input.dart';
import '../../account/widgets/balance_warning.dart';
import 'note_suggestion_list.dart';
import 'receipt_field.dart';
import 'receipt_reader.dart';

// ─────────────────────────── Data ───────────────────────────

/// Hasil pemindaian nota. [amount] mengisi nominal otomatis,
/// [image] dipakai sebagai thumbnail di kartu Bukti Nota.
class ReceiptScan {
  final int? amount;
  final ImageProvider? image;
  final String? path; // lokasi file foto
  const ReceiptScan({this.amount, this.image, this.path});
}

/// Hasil form yang dikirim lewat onSave.
class TransactionDraft {
  final TransactionType type;
  final int amount;
  final String note;
  final TransactionCategory category;
  final DateTime timestamp;
  final bool fromReceipt; // nominal diisi dari nota
  final bool savePhoto; // foto nota ikut disimpan
  final String? receiptPath; // terisi jika foto disimpan
  final String wallet;
  final String? toAccountId;
  final int? toAmount;
  final String party;
  final int? baseAmount;

  const TransactionDraft({
    required this.type,
    required this.amount,
    required this.note,
    required this.category,
    required this.timestamp,
    required this.fromReceipt,
    required this.savePhoto,
    this.receiptPath,
    this.wallet = 'Utama',
    this.toAccountId,
    this.toAmount,
    this.party = '',
    this.baseAmount,
  });

  Map<String, Object?> toMap() => {
    'type': type.name,
    'amount': amount,
    'note': note,
    'category': category.id,
    'timestamp': timestamp.toIso8601String(),
    'fromReceipt': fromReceipt,
    'savePhoto': savePhoto,
    'receiptPath': receiptPath,
  };
}

// ───────────────────────── Format ID ─────────────────────────

/// 35000 -> "35.000"
String formatThousands(int value) {
  final s = value.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return b.toString();
}

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

/// "11 Des 2026 • 14:08"
String formatDateTimeId(DateTime t) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${t.day} ${_months[t.month - 1]} ${t.year} • ${two(t.hour)}:${two(t.minute)}';
}

/// Hanya angka, otomatis diberi titik ribuan, maksimal 13 digit.
class _ThousandsFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    digits = digits.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    if (digits.isEmpty) return const TextEditingValue();
    if (digits.length > 13) return oldValue;
    final text = formatThousands(int.parse(digits));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

// ───────────────────────── Helper ─────────────────────────

/// Mengembalikan saran untuk [type]. [query] kosong = saran umum (quick add).
typedef SuggestionsLoader = List<TransactionSuggestion> Function(
  TransactionType type,
  String query,
);

/// Buka form Tambah Catatan.
/// [onScanReceiptPressed] mengembalikan hasil scan (atau null jika dibatalkan).
/// [suggestionsFor] + [onQuickAdd] mengaktifkan "Tambah cepat" dan autocomplete.
Future<void> showAddTransactionSheet(
  BuildContext context, {
  required ValueChanged<TransactionDraft> onSave,
  Future<ReceiptScan?> Function()? onScanReceiptPressed,
  ReceiptScan? initialReceipt,
  SuggestionsLoader? suggestionsFor,
  ValueChanged<TransactionSuggestion>? onQuickAdd,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    // Tablet / landscape: sheet tidak melebar, tetap rata tengah.
    constraints: const BoxConstraints(maxWidth: 560),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => AddTransactionSheet(
      onSave: onSave,
      onScanReceiptPressed: onScanReceiptPressed,
      initialReceipt: initialReceipt,
      suggestionsFor: suggestionsFor,
      onQuickAdd: onQuickAdd,
    ),
  );
}

// ───────────────────────── Gaya bersama ─────────────────────────

const _fast = Duration(milliseconds: 200);
const _radius = 14.0;
const _sectionGap = 16.0;
const fieldText = TextStyle(fontSize: 14.5);
final amountFormatters = <TextInputFormatter>[_ThousandsFormatter()];

/// Satu gaya untuk Nominal, Catatan, dan Waktu. Semua border diisi agar
/// tidak mewarisi border dari inputDecorationTheme.
InputDecoration fieldDecoration(
  ColorScheme cs,
  String label, {
  String? hint,
  String? prefix,
}) {
  OutlineInputBorder line(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(_radius),
        borderSide: BorderSide(color: color, width: width),
      );
  final muted = fieldText.copyWith(color: cs.onSurfaceVariant);
  return InputDecoration(
    labelText: label,
    hintText: hint,
    hintStyle: muted,
    prefixText: prefix,
    prefixStyle: muted,
    floatingLabelBehavior: FloatingLabelBehavior.always,
    counterText: '',
    filled: false,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: line(cs.outlineVariant),
    enabledBorder: line(cs.outlineVariant),
    focusedBorder: line(cs.primary, 1.5),
  );
}

// ───────────────────────── Sheet ─────────────────────────

class AddTransactionSheet extends StatefulWidget {
  final ValueChanged<TransactionDraft> onSave;
  final Future<ReceiptScan?> Function()? onScanReceiptPressed;
  final ReceiptScan? initialReceipt;
  final SuggestionsLoader? suggestionsFor;
  final ValueChanged<TransactionSuggestion>? onQuickAdd;

  const AddTransactionSheet({
    super.key,
    required this.onSave,
    this.onScanReceiptPressed,
    this.initialReceipt,
    this.suggestionsFor,
    this.onQuickAdd,
  });

  @override
  State<AddTransactionSheet> createState() => _AddTransactionSheetState();
}

class _AddTransactionSheetState extends State<AddTransactionSheet> {
  final _amountC = TextEditingController();
  final _noteC = TextEditingController();
  final _noteFocus = FocusNode();
  final _partyC = TextEditingController();
  final _toAmountC = TextEditingController();
  final _rateC = TextEditingController();
  Account? _account;
  Account? _toAccount;

  // Notifier kecil: mengetik / memilih kategori / ganti tipe hanya
  // membangun ulang widget yang memerlukannya, bukan seluruh sheet.
  final _type = ValueNotifier(TransactionType.expense);
  final _category = ValueNotifier<TransactionCategory?>(null);

  DateTime _time = DateTime.now(); // detik tercatat otomatis
  ReceiptScan? _receipt;
  bool _savePhoto = true;
  bool _fromReceipt = false;
  bool _autoFilled = false;
  String _lastAutofilled = '';

  @override
  void initState() {
    super.initState();
    final r = widget.initialReceipt;
    _noteC.addListener(_autofillDariCatatan);
    if (r != null) _applyReceipt(r);
  }

  void _applyReceipt(ReceiptScan r) {
    _receipt = r;
    _savePhoto = true;
    if (r.amount != null && _currency == Currency.idr) {
      _amountC.text = formatThousands(r.amount!);
      _fromReceipt = true;
      _autoFilled = false; // hasil scan tidak boleh ditimpa saran
    } else {
      if (_fromReceipt) _amountC.clear(); // buang angka dari nota lama
      _fromReceipt = false;
    }
  }

  Currency get _currency => _account?.currency ?? Currency.idr;
  bool get _isTransfer => _type.value == TransactionType.transfer;
  bool get _foreign => _currency != Currency.idr;
  bool get _crossCurrency =>
      _toAccount != null && _toAccount!.currency != _currency;
  int get _amount => _currency.parse(_amountC.text);
  int get _toAmount => _toAccount?.currency.parse(_toAmountC.text) ?? 0;
  int get _rate => Currency.idr.parse(_rateC.text);

  bool get _canSave =>
      _amount > 0 &&
      _account != null &&
      (!_foreign || _rate > 0) &&
      (_isTransfer
          ? _toAccount != null &&
                _toAccount!.id != _account!.id &&
                (!_crossCurrency || _toAmount > 0)
          : _category.value != null);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_account != null) return;
    final tx = TransactionScope.of(context);
    final accounts = tx.accounts;
    if (accounts.isEmpty) return;
    // Bawaan: akun yang terakhir dipakai, supaya cepat.
    final last = tx.items.isEmpty ? null : tx.items.first.wallet;
    _setAccount(
      accounts.firstWhere((a) => a.name == last, orElse: () => accounts.first),
    );
  }

  void _setAccount(Account account) {
    // Ganti mata uang: angka lama tidak berlaku lagi.
    if (_account != null && _account!.currency != account.currency) {
      _amountC.clear();
      _fromReceipt = false;
    }
    _account = account;
    if (_toAccount?.id == account.id) _toAccount = null;
    _rateC.text = account.currency == Currency.idr
        ? ''
        : Currency.idr.input(account.openingRate.round());
  }

  @override
  void dispose() {
    _amountC.dispose();
    _noteC.removeListener(_autofillDariCatatan);
    _noteC.dispose();
    _noteFocus.dispose();
    _partyC.dispose();
    _toAmountC.dispose();
    _rateC.dispose();
    _type.dispose();
    _category.dispose();
    super.dispose();
  }

  void _setType(TransactionType t) {
    if (t == _type.value) return;
    HapticFeedback.selectionClick();
    _category.value = null; // daftar kategori berganti
    _toAccount = null;
    _toAmountC.clear();
    _lastAutofilled = '';
    _autoFilled = false;
    setState(() => _type.value = t);
  }

  Future<void> _scan() async {
    FocusScope.of(context).unfocus();
    final custom = widget.onScanReceiptPressed;
    final ReceiptScan? result;
    if (custom != null) {
      result = await custom();
    } else {
      final path = await pickReceiptPhoto(context);
      result = path == null
          ? null
          : ReceiptScan(
              amount: await readReceiptTotal(path),
              image: FileImage(File(path)),
              path: path,
            );
    }
    if (result == null || !mounted) return;
    final scan = result;
    setState(() => _applyReceipt(scan));
  }

  void _removeReceipt() {
    setState(() {
      _receipt = null;
      _fromReceipt = false;
    });
  }

  Future<void> _pickDateTime() async {
    FocusScope.of(context).unfocus();
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _time.isAfter(now) ? now : _time,
      firstDate: DateTime(2000),
      lastDate: now,
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_time),
    );
    if (!mounted) return;
    final t = time ?? TimeOfDay.fromDateTime(_time);
    setState(() {
      _time = DateTime(
        date.year,
        date.month,
        date.day,
        t.hour,
        t.minute,
        DateTime.now().second,
      );
    });
  }

  void _isi(TransactionSuggestion s) {
    final category = findCategory(_type.value, s.category);
    if (category != null) _category.value = category;
    setState(() {
      for (final a in TransactionScope.of(context).accounts) {
        if (a.name == s.wallet) _setAccount(a);
      }
      _amountC.text = _currency.input(s.amount);
      _fromReceipt = false;
      _autoFilled = true;
    });
  }

  void _applySuggestion(TransactionSuggestion s) {
    HapticFeedback.selectionClick();
    _lastAutofilled = s.label.toLowerCase();
    _noteC.value = TextEditingValue(
      text: s.label,
      selection: TextSelection.collapsed(offset: s.label.length),
    );
    _isi(s);
    FocusScope.of(context).unfocus();
  }

  void _autofillDariCatatan() {
    final loader = widget.suggestionsFor;
    final q = _noteC.text.trim().toLowerCase();
    if (loader == null || q.isEmpty || _isTransfer) {
      _lastAutofilled = '';
      return;
    }
    if (q == _lastAutofilled) return;

    final cocok = loader(
      _type.value,
      q,
    ).where((s) => s.label.toLowerCase() == q).firstOrNull;
    if (cocok == null) return; // catatan baru: biarkan kosong

    final sudahManual =
        (_amount != 0 || _category.value != null) && !_autoFilled;
    if (sudahManual) return;

    _lastAutofilled = q;
    _isi(cocok);
  }

  void _save() {
    final transfer = _isTransfer;
    final note = _noteC.text.trim();
    final draft = TransactionDraft(
      type: _type.value,
      amount: _amount,
      note: transfer && note.isEmpty ? 'Transfer ke ${_toAccount!.name}' : note,
      category: transfer
          ? const TransactionCategory(
              'transfer',
              'Transfer',
              Icons.swap_horiz_rounded,
            )
          : _category.value!,
      timestamp: _time,
      fromReceipt: _fromReceipt,
      savePhoto: _receipt != null && _savePhoto,
      receiptPath: _savePhoto ? _receipt?.path : null,
      wallet: _account!.name,
      toAccountId: transfer ? _toAccount!.id : null,
      toAmount: transfer ? (_crossCurrency ? _toAmount : _amount) : null,
      party: transfer ? '' : _partyC.text.trim(),
      baseAmount: _foreign ? (_amount / 100 * _rate).round() : null,
    );
    Navigator.of(context).pop();
    widget.onSave(draft);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final loader = widget.suggestionsFor;
    final accounts = TransactionScope.of(context).accounts;

    return KeyboardPadding(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _Header(),
                  const SizedBox(height: 10),

                  ValueListenableBuilder<TransactionType>(
                    valueListenable: _type,
                    builder: (_, type, _) =>
                        _TypeToggle(value: type, onChanged: _setType),
                  ),
                  const SizedBox(height: _sectionGap),

                  _AmountField(
                    controller: _amountC,
                    currency: _currency,
                    fromReceipt: _fromReceipt,
                    onUserEdit: () {
                      _autoFilled = false;
                      if (_fromReceipt) setState(() => _fromReceipt = false);
                    },
                  ),
                  const SizedBox(height: _sectionGap),

                  BalanceWarning(
                    account: _account,
                    type: _type.value,
                    amount: _amountC,
                  ),
                  const SizedBox(height: _sectionGap),

                  _AccountDropdown(
                    label: _isTransfer ? 'Dari akun' : 'Akun',
                    accounts: accounts,
                    value: _account,
                    onChanged: (a) => setState(() => _setAccount(a)),
                  ),
                  const SizedBox(height: _sectionGap),

                  if (_isTransfer) ...[
                    _AccountDropdown(
                      label: 'Ke akun',
                      accounts: [
                        for (final a in accounts)
                          if (a.id != _account?.id) a,
                      ],
                      value: _toAccount,
                      onChanged: (a) => setState(() {
                        _toAccount = a;
                        _toAmountC.clear();
                      }),
                    ),
                    const SizedBox(height: _sectionGap),
                    if (_crossCurrency) ...[
                      TextField(
                        controller: _toAmountC,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [MoneyFormatter(_toAccount!.currency)],
                        style: fieldText,
                        decoration: fieldDecoration(
                          cs,
                          'Jumlah diterima',
                          prefix: '${_toAccount!.currency.symbol} ',
                        ),
                      ),
                      const SizedBox(height: _sectionGap),
                    ],
                  ],
                  if (_foreign) ...[
                    TextField(
                      controller: _rateC,
                      keyboardType: TextInputType.number,
                      inputFormatters: amountFormatters,
                      style: fieldText,
                      decoration: fieldDecoration(
                        cs,
                        'Kurs: 1 ${_currency.code} = Rp',
                      ),
                    ),
                    const SizedBox(height: _sectionGap),
                  ],

                  ReceiptField(
                    decoration: fieldDecoration(cs, 'Bukti Nota'),
                    textStyle: fieldText,
                    image: _receipt?.image,
                    hasReceipt: _receipt != null,
                    savePhoto: _savePhoto,
                    onPick: _scan,
                    onToggleSave: () =>
                        setState(() => _savePhoto = !_savePhoto),
                    onRemove: _removeReceipt,
                  ),
                  const SizedBox(height: _sectionGap),

                  // Catatan + autocomplete dari riwayat
                  AnimatedSize(
                    duration: _fast,
                    curve: Curves.easeOut,
                    alignment: Alignment.topCenter,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Jarak untuk label melayang agar tidak terpotong.
                        const SizedBox(height: 4),
                        TextField(
                          controller: _noteC,
                          focusNode: _noteFocus,
                          autofocus: false,
                          textCapitalization: TextCapitalization.sentences,
                          textInputAction: TextInputAction.done,
                          maxLength: 100,
                          scrollPadding: const EdgeInsets.only(bottom: 240),
                          style: const TextStyle(fontSize: 14.5),
                          decoration: fieldDecoration(
                            cs,
                            'Catatan (opsional)',
                            hint: 'Contoh: Makan siang di warung',
                          ),
                        ),
                        ListenableBuilder(
                          listenable: Listenable.merge([
                            _noteC,
                            _noteFocus,
                            _type,
                          ]),
                          builder: (_, _) {
                            final query = _noteC.text.trim();
                            if (loader == null ||
                                !_noteFocus.hasFocus ||
                                query.isEmpty) {
                              return const SizedBox(width: double.infinity);
                            }
                            return NoteSuggestionList(
                              suggestions: loader(_type.value, query),
                              onSelected: _applySuggestion,
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: _sectionGap),

                  if (!_isTransfer) ...[
                    TextField(
                      controller: _partyC,
                      maxLength: 60,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.done,
                      style: fieldText,
                      decoration: fieldDecoration(
                        cs,
                        _type.value == TransactionType.income
                            ? 'Dari siapa (opsional)'
                            : 'Ke siapa (opsional)',
                      ),
                    ),
                    const SizedBox(height: _sectionGap),
                  ],

                  _DateField(
                    label: formatDateTimeId(_time),
                    onTap: _pickDateTime,
                  ),
                  const SizedBox(height: _sectionGap),

                  if (!_isTransfer) ...[
                    Text(
                      'Kategori',
                      style: tt.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: cs.onSurface,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ValueListenableBuilder<TransactionType>(
                      valueListenable: _type,
                      builder: (_, type, _) => AnimatedSwitcher(
                        duration: _fast,
                        child: ValueListenableBuilder<TransactionCategory?>(
                          key: ValueKey(type),
                          valueListenable: _category,
                          builder: (_, selected, _) => CategoryGrid(
                            categories: categoriesFor(type),
                            selected: selected,
                            onSelected: (c) {
                              HapticFeedback.selectionClick();
                              _autoFilled = false;
                              _category.value = c;
                            },
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // Tombol Simpan terkunci di bawah; hanya ia yang ikut memantau nominal & kategori.
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            child: SizedBox(
              width: double.infinity,
              child: ListenableBuilder(
                listenable: Listenable.merge([
                  _amountC,
                  _category,
                  _toAmountC,
                  _rateC,
                ]),
                builder: (_, _) => FilledButton(
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(_radius),
                    ),
                  ),
                  onPressed: _canSave ? _save : null,
                  child: const Text('Simpan Catatan'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────── Bagian kecil ─────────────────────────

/// Hanya widget ini yang mengikuti animasi keyboard; isi sheet
/// (child) tidak ikut dibangun ulang di setiap frame.
class KeyboardPadding extends StatelessWidget {
  final Widget child;
  const KeyboardPadding({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: child,
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(
          child: Text(
            'Tambah Catatan',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
              color: cs.onSurface,
            ),
          ),
        ),
        IconButton(
          tooltip: 'Tutup',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.close_rounded, size: 20),
          color: cs.onSurfaceVariant,
          visualDensity: VisualDensity.compact,
        ),
      ],
    );
  }
}

/// Nominal: gaya sama persis dengan Catatan.
class _AmountField extends StatelessWidget {
  final TextEditingController controller;
  final Currency currency;
  final bool fromReceipt;
  final VoidCallback onUserEdit;

  const _AmountField({
    required this.controller,
    required this.currency,
    required this.fromReceipt,
    required this.onUserEdit,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputAction: TextInputAction.done,
      inputFormatters: [MoneyFormatter(currency)],
      style: fieldText,
      decoration: fieldDecoration(
        cs,
        fromReceipt ? 'Nominal (terisi otomatis dari nota)' : 'Nominal',
        hint: '0',
        prefix: '${currency.symbol} ',
      ),
      onChanged: (_) => onUserEdit(),
    );
  }
}

/// Waktu: tampil seperti field, ketuk untuk memilih tanggal & jam.
class _DateField extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _DateField({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return InkWell(
      borderRadius: BorderRadius.circular(_radius),
      onTap: onTap,
      child: InputDecorator(
        decoration: fieldDecoration(cs, 'Waktu').copyWith(
          suffixIcon: const Icon(Icons.edit_calendar_outlined, size: 18),
        ),
        child: Text(label, style: const TextStyle(fontSize: 14.5)),
      ),
    );
  }
}

/// Saklar Pengeluaran / Pemasukan / Transfer dengan pil yang bergeser.
class _TypeToggle extends StatelessWidget {
  final TransactionType value;
  final ValueChanged<TransactionType> onChanged;

  const _TypeToggle({required this.value, required this.onChanged});

  static const _options = [
    (TransactionType.expense, 'Pengeluaran'),
    (TransactionType.income, 'Pemasukan'),
    (TransactionType.transfer, 'Transfer'),
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final index = _options.indexWhere((o) => o.$1 == value);

    return RepaintBoundary(
      child: Container(
        height: 44,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: cs.surfaceContainerLow,
          borderRadius: BorderRadius.circular(_radius),
        ),
        child: Stack(
          children: [
            AnimatedAlign(
              duration: transitionDuration,
              curve: transitionCurve,
              alignment: Alignment(index - 1.0, 0),
              child: FractionallySizedBox(
                widthFactor: 1 / 3,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (type, label) in _options)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: value == type,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onChanged(type),
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              label,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: value == type
                                    ? cs.primary
                                    : cs.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AccountDropdown extends StatelessWidget {
  final String label;
  final List<Account> accounts;
  final Account? value;
  final ValueChanged<Account> onChanged;

  const _AccountDropdown({
    required this.label,
    required this.accounts,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final selected = accounts.any((a) => a.id == value?.id) ? value!.id : null;

    return DropdownButtonFormField<String>(
      key: ValueKey('$label-$selected'),
      initialValue: selected,
      isExpanded: true,
      style: fieldText.copyWith(color: cs.onSurface),
      dropdownColor: cs.surface,
      borderRadius: BorderRadius.circular(_radius),
      decoration: fieldDecoration(cs, label),
      items: [
        for (final a in accounts)
          DropdownMenuItem(
            value: a.id,
            child: Text('${a.name} (${a.currency.code})'),
          ),
      ],
      onChanged: (id) {
        if (id != null) onChanged(accounts.firstWhere((a) => a.id == id));
      },
    );
  }
}

/// Grid kategori adaptif: 4 kolom di HP, 8 kolom di tablet/landscape.
/// Dibuat dari Row biasa (lebih ringan daripada GridView).
class CategoryGrid extends StatelessWidget {
  final List<TransactionCategory> categories;
  final TransactionCategory? selected;
  final ValueChanged<TransactionCategory> onSelected;

  const CategoryGrid({
    super.key,
    required this.categories,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: LayoutBuilder(
        builder: (context, box) {
          final columns = box.maxWidth >= 440 ? 8 : 4;
          final rows = <Widget>[];
          for (var i = 0; i < categories.length; i += columns) {
            final slice = categories.skip(i).take(columns).toList();
            if (rows.isNotEmpty) rows.add(const SizedBox(height: 12));
            rows.add(
              Row(
                children: [
                  for (final c in slice)
                    Expanded(
                      child: _CategoryItem(
                        category: c,
                        active: c.id == selected?.id,
                        onTap: () => onSelected(c),
                      ),
                    ),
                  // Sel kosong agar baris terakhir tetap sejajar.
                  for (var k = slice.length; k < columns; k++)
                    const Expanded(child: SizedBox.shrink()),
                ],
              ),
            );
          }
          return Column(children: rows);
        },
      ),
    );
  }
}

class _CategoryItem extends StatelessWidget {
  final TransactionCategory category;
  final bool active;
  final VoidCallback onTap;

  const _CategoryItem({
    required this.category,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      selected: active,
      label: category.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOut,
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: active ? cs.primary : cs.surfaceContainerLow,
              ),
              child: Icon(
                category.icon,
                size: 20,
                color: active ? cs.onPrimary : cs.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                category.label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                  color: active ? cs.onSurface : cs.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
