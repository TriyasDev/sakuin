import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/models/transaction_model.dart';
import '../models/transaction_category.dart';
import '../models/transaction_suggestion.dart';
import 'note_suggestion_list.dart';
import 'quick_add_bar.dart';

// ─────────────────────────── Data ───────────────────────────

/// Hasil pemindaian nota. [amount] mengisi nominal otomatis,
/// [image] dipakai sebagai thumbnail di kartu Bukti Nota.
class ReceiptScan {
  final int? amount;
  final ImageProvider? image;
  const ReceiptScan({this.amount, this.image});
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

  const TransactionDraft({
    required this.type,
    required this.amount,
    required this.note,
    required this.category,
    required this.timestamp,
    required this.fromReceipt,
    required this.savePhoto,
  });

  Map<String, Object?> toMap() => {
    'type': type.name,
    'amount': amount,
    'note': note,
    'category': category.id,
    'timestamp': timestamp.toIso8601String(),
    'fromReceipt': fromReceipt,
    'savePhoto': savePhoto,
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

// ───────────────────────── Sheet ─────────────────────────

const _fast = Duration(milliseconds: 200);
final _amountFormatters = <TextInputFormatter>[_ThousandsFormatter()];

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

  @override
  void initState() {
    super.initState();
    final r = widget.initialReceipt;
    if (r != null) _applyReceipt(r);
  }

  void _applyReceipt(ReceiptScan r) {
    _receipt = r;
    _savePhoto = true;
    if (r.amount != null) {
      _amountC.text = formatThousands(r.amount!);
      _fromReceipt = true;
    }
  }

  int get _amount => int.tryParse(_amountC.text.replaceAll('.', '')) ?? 0;

  @override
  void dispose() {
    _amountC.dispose();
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
    _type.value = t;
  }

  Future<void> _scan() async {
    FocusScope.of(context).unfocus();
    final result = await widget.onScanReceiptPressed?.call();
    if (result == null || !mounted) return;
    setState(() => _applyReceipt(result));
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

  /// Chip "Tambah cepat": tutup sheet, lalu pemanggil langsung menyimpan.
  void _quickAdd(TransactionSuggestion s) {
    HapticFeedback.mediumImpact();
    Navigator.of(context).pop();
    widget.onQuickAdd?.call(s);
  }

  /// Autocomplete catatan: isi catatan + kategori (+ nominal jika kosong).
  void _applySuggestion(TransactionSuggestion s) {
    HapticFeedback.selectionClick();
    _noteC.value = TextEditingValue(
      text: s.label,
      selection: TextSelection.collapsed(offset: s.label.length),
    );
    final category = findCategory(_type.value, s.category);
    if (category != null) _category.value = category;
    if (_amount == 0) {
      setState(() {
        _amountC.text = formatThousands(s.amount);
        _fromReceipt = false;
      });
    }
    FocusScope.of(context).unfocus();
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
                  const SizedBox(height: 14),

                  // Tambah cepat: 5 saran teratas dari riwayat, scroll horizontal.
                  if (loader != null && widget.onQuickAdd != null)
                    ValueListenableBuilder<TransactionType>(
                      valueListenable: _type,
                      builder: (_, type, _) => QuickAddBar(
                        suggestions: loader(type, ''),
                        onSelected: _quickAdd,
                      ),
                    ),

                  Align(
                    alignment: Alignment.centerLeft,
                    child: _DateChip(
                      label: formatDateTimeId(_time),
                      onTap: _pickDateTime,
                    ),
                  ),
                  const SizedBox(height: 8),

                  _AmountField(
                    controller: _amountC,
                    onUserEdit: () {
                      if (_fromReceipt) setState(() => _fromReceipt = false);
                    },
                  ),
                  AnimatedSize(
                    duration: _fast,
                    curve: Curves.easeOut,
                    alignment: Alignment.topLeft,
                    child: _fromReceipt
                        ? Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              'Terisi otomatis dari nota',
                              style: tt.bodySmall?.copyWith(
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          )
                        : const SizedBox(width: double.infinity),
                  ),
                  const SizedBox(height: _sectionGap),

                  _ReceiptCard(
                    receipt: _receipt,
                    savePhoto: _savePhoto,
                    onToggleSave: () =>
                        setState(() => _savePhoto = !_savePhoto),
                    onScan: widget.onScanReceiptPressed == null ? null : _scan,
                  ),
                  const SizedBox(height: _sectionGap),

                  // Catatan + autocomplete dari riwayat.
                  TextField(
                    controller: _noteC,
                    focusNode: _noteFocus,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.done,
                    maxLength: 100,
                    // Ruang ekstra agar daftar saran ikut terlihat di atas keyboard.
                    scrollPadding: const EdgeInsets.only(bottom: 240),
                    style: const TextStyle(fontSize: 14.5),
                    decoration: InputDecoration(
                      labelText: 'Catatan (opsional)',
                      hintText: 'Contoh: Makan siang di warung',
                      floatingLabelBehavior: FloatingLabelBehavior.always,
                      counterText: '',
                      filled: false,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      enabledBorder: _outline(cs.outlineVariant),
                      focusedBorder: _outline(cs.primary, 1.5),
                    ),
                  ),
                  AnimatedSize(
                    duration: _fast,
                    curve: Curves.easeOut,
                    alignment: Alignment.topCenter,
                    child: ListenableBuilder(
                      listenable: Listenable.merge([_noteC, _noteFocus, _type]),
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
                  ),
                  const SizedBox(height: 18),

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

  OutlineInputBorder _outline(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color, width: width),
      );
}

const _sectionGap = 16.0;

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

/// Nominal: auto-fokus saat sheet dibuka. Hanya field ini yang dibangun ulang saat mengetik.
class _AmountField extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onUserEdit;

  const _AmountField({required this.controller, required this.onUserEdit});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final len = controller.text.length;
        final size = len <= 9 ? 34.0 : (len <= 13 ? 28.0 : 22.0);
        final style = TextStyle(
          fontSize: size,
          height: 1.2,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.8,
          color: cs.onSurface,
        );

        return Row(
          children: [
            Text(
              'Rp',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: cs.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: controller,
                autofocus: true,
                keyboardType: TextInputType.number,
                inputFormatters: _amountFormatters,
                cursorColor: cs.primary,
                style: style,
                decoration: InputDecoration.collapsed(
                  hintText: '0',
                  hintStyle: style.copyWith(
                    color: cs.onSurfaceVariant.withValues(alpha: 0.4),
                  ),
                ),
                onChanged: (_) => onUserEdit(),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Chip waktu: ikon kalender + teks + panah dropdown.
class _DateChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _DateChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surfaceContainerLow,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.edit_calendar_outlined,
                size: 16,
                color: cs.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: cs.onSurface,
                ),
              ),
              Icon(
                Icons.arrow_drop_down_rounded,
                size: 20,
                color: cs.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kartu Bukti Nota (tanpa bingkai): kosong = ajakan Scan Nota,
/// terisi = thumbnail + Simpan Foto + Scan Ulang.
class _ReceiptCard extends StatelessWidget {
  final ReceiptScan? receipt;
  final bool savePhoto;
  final VoidCallback onToggleSave;
  final VoidCallback? onScan;

  const _ReceiptCard({
    required this.receipt,
    required this.savePhoto,
    required this.onToggleSave,
    required this.onScan,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final filled = receipt != null;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 48,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: filled ? cs.primary.withValues(alpha: 0.12) : cs.surface,
              borderRadius: BorderRadius.circular(8),
            ),
            child: filled && receipt!.image != null
                ? Image(image: receipt!.image!, fit: BoxFit.cover)
                : Icon(
                    filled
                        ? Icons.receipt_long_rounded
                        : Icons.document_scanner_outlined,
                    size: 20,
                    color: filled ? cs.primary : cs.onSurfaceVariant,
                  ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bukti Nota',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: cs.onSurface,
                  ),
                ),
                const SizedBox(height: 3),
                if (filled)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onToggleSave,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          savePhoto
                              ? Icons.check_circle_rounded
                              : Icons.circle_outlined,
                          size: 15,
                          color: savePhoto ? cs.primary : cs.onSurfaceVariant,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'Simpan Foto',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Text(
                    'Belum ada nota',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TextButton.icon(
            onPressed: onScan,
            icon: const Icon(Icons.photo_camera_outlined, size: 16),
            label: Text(filled ? 'Scan Ulang' : 'Scan Nota'),
            style: TextButton.styleFrom(
              backgroundColor: cs.surface,
              foregroundColor: cs.onSurface,
              disabledForegroundColor: cs.onSurfaceVariant,
              textStyle: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              shape: const StadiumBorder(),
            ),
          ),
        ],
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

/// Grid kategori adaptif: 4 kolom di HP, semua sebaris di tablet/landscape.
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
                  // Sel kosong agar baris terakhir tetap sejajar dengan kolom di atasnya.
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
