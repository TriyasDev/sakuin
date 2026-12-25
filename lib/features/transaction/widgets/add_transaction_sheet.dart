import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/models/transaction_model.dart';
import '../models/transaction_category.dart';
import '../models/transaction_suggestion.dart';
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

  const TransactionDraft({
    required this.type,
    required this.amount,
    required this.note,
    required this.category,
    required this.timestamp,
    required this.fromReceipt,
    required this.savePhoto,
    this.receiptPath,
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
const _fieldText = TextStyle(fontSize: 14.5);
final _amountFormatters = <TextInputFormatter>[_ThousandsFormatter()];

/// Satu gaya untuk Nominal, Catatan, dan Waktu. Semua border diisi agar
/// tidak mewarisi border dari inputDecorationTheme.
InputDecoration _fieldDecoration(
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
  final muted = _fieldText.copyWith(color: cs.onSurfaceVariant);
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
    if (r.amount != null) {
      _amountC.text = formatThousands(r.amount!);
      _fromReceipt = true;
      _autoFilled = false; // hasil scan tidak boleh ditimpa saran
    } else {
      if (_fromReceipt) _amountC.clear(); // buang angka dari nota lama
      _fromReceipt = false;
    }
  }

  int get _amount => int.tryParse(_amountC.text.replaceAll('.', '')) ?? 0;

  @override
  void dispose() {
    _amountC.dispose();
    _noteC.removeListener(_autofillDariCatatan);
    _noteC.dispose();
    _noteFocus.dispose();
    _type.dispose();
    _category.dispose();
    super.dispose();
  }

  void _setType(TransactionType t) {
    if (t == _type.value) return;
    HapticFeedback.selectionClick();
    _category.value = null; // daftar kategori berganti
    _lastAutofilled = '';
    _autoFilled = false;
    _type.value = t;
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
      _amountC.text = formatThousands(s.amount);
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
    if (loader == null || q.isEmpty) {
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
    final draft = TransactionDraft(
      type: _type.value,
      amount: _amount,
      note: _noteC.text.trim(),
      category: _category.value!,
      timestamp: _time,
      fromReceipt: _fromReceipt,
      savePhoto: _receipt != null && _savePhoto,
      receiptPath: _savePhoto ? _receipt?.path : null,
    );
    Navigator.of(context).pop();
    widget.onSave(draft);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final loader = widget.suggestionsFor;

    return _KeyboardPadding(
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
                    fromReceipt: _fromReceipt,
                    onUserEdit: () {
                      _autoFilled = false;
                      if (_fromReceipt) setState(() => _fromReceipt = false);
                    },
                  ),
                  const SizedBox(height: _sectionGap),

                  ReceiptField(
                    decoration: _fieldDecoration(cs, 'Bukti Nota'),
                    textStyle: _fieldText,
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
                          decoration: _fieldDecoration(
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

                  _DateField(
                    label: formatDateTimeId(_time),
                    onTap: _pickDateTime,
                  ),
                  const SizedBox(height: _sectionGap),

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
                        builder: (_, selected, _) => _CategoryGrid(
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
              ),
            ),
          ),

          // Tombol Simpan terkunci di bawah; hanya ia yang ikut memantau nominal & kategori.
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            child: SizedBox(
              width: double.infinity,
              child: ListenableBuilder(
                listenable: Listenable.merge([_amountC, _category]),
                builder: (_, _) => FilledButton(
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(_radius),
                    ),
                  ),
                  onPressed: (_amount > 0 && _category.value != null)
                      ? _save
                      : null,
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
class _KeyboardPadding extends StatelessWidget {
  final Widget child;
  const _KeyboardPadding({required this.child});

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
  final bool fromReceipt;
  final VoidCallback onUserEdit;

  const _AmountField({
    required this.controller,
    required this.fromReceipt,
    required this.onUserEdit,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.done,
      inputFormatters: _amountFormatters,
      style: _fieldText,
      decoration: _fieldDecoration(
        cs,
        fromReceipt ? 'Nominal (terisi otomatis dari nota)' : 'Nominal',
        hint: '0',
        prefix: 'Rp ',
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
        decoration: _fieldDecoration(cs, 'Waktu').copyWith(
          suffixIcon: const Icon(Icons.edit_calendar_outlined, size: 18),
        ),
        child: Text(label, style: const TextStyle(fontSize: 14.5)),
      ),
    );
  }
}

/// Saklar Pengeluaran / Pemasukan (tanpa bingkai), pil aktif bergeser
/// dengan durasi & kurva yang sama seperti saklar login.
class _TypeToggle extends StatelessWidget {
  final TransactionType value;
  final ValueChanged<TransactionType> onChanged;

  const _TypeToggle({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final income = value == TransactionType.income;

    Widget option(String text, TransactionType type) {
      final active = value == type;
      return Expanded(
        child: Semantics(
          button: true,
          selected: active,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onChanged(type),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedSize(
                    duration: transitionDuration,
                    curve: transitionCurve,
                    child: active
                        ? Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: Icon(
                              Icons.check_rounded,
                              size: 16,
                              color: cs.primary,
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                  AnimatedDefaultTextStyle(
                    duration: transitionDuration,
                    curve: transitionCurve,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: active ? cs.primary : cs.onSurfaceVariant,
                    ),
                    child: Text(text),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return RepaintBoundary(
      child: Container(
        height: 44,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: cs.surfaceContainerLow,
          borderRadius: BorderRadius.circular(14),
        ),
        child: LayoutBuilder(
          builder: (context, box) {
            final half = box.maxWidth / 2;
            return Stack(
              children: [
                AnimatedPositioned(
                  duration: transitionDuration,
                  curve: transitionCurve,
                  left: income ? half : 0,
                  width: half,
                  top: 0,
                  bottom: 0,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: cs.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                Row(
                  children: [
                    option('Pengeluaran', TransactionType.expense),
                    option('Pemasukan', TransactionType.income),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Grid kategori adaptif: 4 kolom di HP, 8 kolom di tablet/landscape.
/// Dibuat dari Row biasa (lebih ringan daripada GridView).
class _CategoryGrid extends StatelessWidget {
  final List<TransactionCategory> categories;
  final TransactionCategory? selected;
  final ValueChanged<TransactionCategory> onSelected;

  const _CategoryGrid({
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
