import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/models/transaction_model.dart';
import '../models/transaction_category.dart';
import '../repositories/receipt_storage.dart'; // ← TAMBAH (ReceiptStorage)
import 'add_transaction_sheet.dart'
    show
        CategoryGrid,
        KeyboardPadding,
        amountFormatters,
        fieldDecoration,
        fieldText,
        formatDateTimeId,
        formatThousands;
import 'receipt_field.dart'; // ← TAMBAH (pickReceiptPhoto)
import 'receipt_reader.dart'; // ← tetap (readReceiptTotal)
import 'receipt_view.dart';

Future<void> showTransactionDetailSheet(
  BuildContext context, {
  required TransactionItem item,
  required ValueChanged<TransactionItem> onSave,
  required VoidCallback onDelete,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    constraints: const BoxConstraints(maxWidth: 560),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) =>
        _DetailSheet(item: item, onSave: onSave, onDelete: onDelete),
  );
}

const _gap = SizedBox(height: 16);

class _DetailSheet extends StatefulWidget {
  final TransactionItem item;
  final ValueChanged<TransactionItem> onSave;
  final VoidCallback onDelete;

  const _DetailSheet({
    required this.item,
    required this.onSave,
    required this.onDelete,
  });

  @override
  State<_DetailSheet> createState() => _DetailSheetState();
}

class _DetailSheetState extends State<_DetailSheet> {
  late final _amountC = TextEditingController(
    text: formatThousands(widget.item.amount),
  );
  late final _titleC = TextEditingController(text: widget.item.title);
  late final _noteC = TextEditingController(text: widget.item.note);

  // ValueNotifier: hanya widget yang membutuhkan yang rebuild saat
  // tipe/kategori berubah — persis pola di Tambah Catatan.
  late final _type = ValueNotifier(widget.item.type);
  late final _category = ValueNotifier(widget.item.category);

  late String _wallet = widget.item.wallet;
  late DateTime _time = widget.item.time;

  late final _wallets = <String>{
    'Utama',
    'BCA',
    'GoPay',
    'Tunai',
    'Mandiri',
    widget.item.wallet, // dompet lama tidak boleh tergantikan diam-diam
  }.toList();

  late String? _receipt = widget.item.receipt;

  bool _receiptDirty = false;

  int get _amount => int.tryParse(_amountC.text.replaceAll('.', '')) ?? 0;

  bool get _categoryValid =>
      _type.value == TransactionType.transfer ||
      _type.value == widget.item.type &&
          _category.value == widget.item.category ||
      findCategory(_type.value, _category.value) != null;

  @override
  void dispose() {
    _amountC.dispose();
    _titleC.dispose();
    _noteC.dispose();
    _type.dispose();
    _category.dispose();
    super.dispose();
  }

  void _setType(TransactionType type) {
    if (type == _type.value) return;
    HapticFeedback.selectionClick();
    _type.value = type;
    if (type == widget.item.type) {
      _category.value = widget.item.category;
    } else if (type == TransactionType.transfer) {
      _category.value = 'Transfer';
    }
  }

  Future<void> _pickTime() async {
    FocusScope.of(context).unfocus();
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _time.isAfter(now) ? now : _time,
      firstDate: DateTime(2000),
      lastDate: now,
    );
    if (date == null || !mounted) return;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_time),
    );
    if (!mounted) return;
    final t = picked ?? TimeOfDay.fromDateTime(_time);
    setState(() {
      _time = DateTime(date.year, date.month, date.day, t.hour, t.minute);
    });
  }

  Future<void> _retakeReceipt() async {
    FocusScope.of(context).unfocus();
    final path = await pickReceiptPhoto(context);
    if (path == null || !mounted) return;

    final amount = await readReceiptTotal(path);
    if (!mounted) return;

    setState(() {
      _receipt = path;
      _receiptDirty = true;
      if (amount != null) {
        _amountC.text = formatThousands(amount);
      }
    });
  }

  void _deleteReceipt() {
    HapticFeedback.mediumImpact();
    setState(() {
      _receipt = null;
      _receiptDirty = true;
    });
  }

  Future<void> _confirmDeleteReceipt() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final cs = Theme.of(ctx).colorScheme;
        final tt = Theme.of(ctx).textTheme;
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          backgroundColor: cs.surface,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 24,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Hapus Bukti Nota',
                    style: tt.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: cs.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Anda yakin ingin menghapus bukti nota?',
                    style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          onPressed: () => Navigator.of(ctx).pop(false),
                          child: const Text('Tidak'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: cs.error,
                            foregroundColor: cs.onError,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          onPressed: () => Navigator.of(ctx).pop(true),
                          child: const Text('Ya'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
    if (confirmed == true && mounted) _deleteReceipt();
  }

  void _save() {
    final oldReceipt = widget.item.receipt;
    final newReceipt = _receipt;

    // Jika nota diganti/dihapus, hapus file lama setelah sukses simpan.
    if (_receiptDirty && oldReceipt != null && oldReceipt != newReceipt) {
      ReceiptStorage.delete(oldReceipt);
    }

    final result = widget.item.copyWith(
      title: _titleC.text.trim(),
      note: _noteC.text.trim(),
      amount: _amount,
      type: _type.value,
      category: _category.value,
      icon: iconForCategory(_category.value),
      wallet: _wallet,
      time: _time,
      receipt: newReceipt,
    );
    Navigator.of(context).pop();
    widget.onSave(result);
  }

  void _delete() {
    HapticFeedback.mediumImpact();
    Navigator.of(context).pop();
    widget.onDelete();
  }

  Widget _textField(
    TextEditingController controller,
    String label,
    int maxLength,
  ) {
    return TextField(
      controller: controller,
      maxLength: maxLength,
      textCapitalization: TextCapitalization.sentences,
      textInputAction: TextInputAction.done,
      style: fieldText,
      decoration: fieldDecoration(Theme.of(context).colorScheme, label),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    );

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
                  // ── Header ────────────────────────────────────────────
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Edit Catatan',
                          style: tt.titleLarge?.copyWith(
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
                  ),
                  const SizedBox(height: 10),

                  // ── Saklar tipe (pil bergeser, sama persis dgn Tambah) ─
                  ValueListenableBuilder<TransactionType>(
                    valueListenable: _type,
                    builder: (_, type, _) => RepaintBoundary(
                      child: _TypeToggle(value: type, onChanged: _setType),
                    ),
                  ),
                  _gap,

                  // ── Nominal ────────────────────────────────────────────
                  TextField(
                    controller: _amountC,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    inputFormatters: amountFormatters,
                    style: fieldText,
                    decoration: fieldDecoration(
                      cs,
                      'Nominal',
                      hint: '0',
                      prefix: 'Rp ',
                    ),
                  ),
                  _gap,

                  // ── Nama Transaksi ────────────────────────────────────
                  _textField(_titleC, 'Nama Transaksi', 100),
                  _gap,

                  // ── Catatan ────────────────────────────────────────────
                  _textField(_noteC, 'Catatan (opsional)', 100),
                  _gap,

                  // ── Waktu ──────────────────────────────────────────────
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: _pickTime,
                    child: InputDecorator(
                      decoration: fieldDecoration(cs, 'Waktu').copyWith(
                        suffixIcon: const Icon(
                          Icons.edit_calendar_outlined,
                          size: 18,
                        ),
                      ),
                      child: Text(formatDateTimeId(_time), style: fieldText),
                    ),
                  ),
                  _gap,

                  // ── Akun / Dompet ──────────────────────────────────────
                  DropdownButtonFormField<String>(
                    initialValue: _wallet,
                    isExpanded: true,
                    style: fieldText.copyWith(color: cs.onSurface),
                    dropdownColor: cs.surface,
                    borderRadius: BorderRadius.circular(14),
                    decoration: fieldDecoration(cs, 'Akun / Dompet'),
                    items: [
                      for (final w in _wallets)
                        DropdownMenuItem(value: w, child: Text(w)),
                    ],
                    onChanged: (w) {
                      if (w != null) setState(() => _wallet = w);
                    },
                  ),

                  // ── Bukti Nota (dipindah ke bawah setelah dompet) ──────
                  _gap,
                  if (_receipt != null)
                    ReceiptView(
                      fileName: _receipt!,
                      onRetake: _retakeReceipt,
                      onDelete:
                          _confirmDeleteReceipt, // ← pakai dialog konfirmasi
                    )
                  else
                    ReceiptField(
                      // ← sama persis dgn add sheet
                      decoration: fieldDecoration(cs, 'Bukti Nota'),
                      textStyle: fieldText,
                      image: null,
                      hasReceipt: false,
                      savePhoto: true,
                      onPick: _retakeReceipt,
                      onToggleSave: () {},
                      onRemove: () {},
                    ),

                  // ── Kategori (animasi halus, sama seperti Tambah) ──────
                  ValueListenableBuilder<TransactionType>(
                    valueListenable: _type,
                    builder: (_, type, _) => AnimatedSize(
                      duration: transitionDuration,
                      curve: transitionCurve,
                      alignment: Alignment.topCenter,
                      child: type == TransactionType.transfer
                          ? const SizedBox.shrink(key: ValueKey('none'))
                          : Column(
                              key: ValueKey(type),
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _gap,
                                Text(
                                  'Kategori',
                                  style: tt.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: cs.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                AnimatedSwitcher(
                                  duration: transitionDuration,
                                  switchInCurve: transitionCurve,
                                  switchOutCurve: transitionCurve,
                                  child: RepaintBoundary(
                                    key: ValueKey(type),
                                    child: ValueListenableBuilder<String>(
                                      valueListenable: _category,
                                      builder: (_, cat, _) => CategoryGrid(
                                        categories: categoriesFor(type),
                                        selected: findCategory(type, cat),
                                        onSelected: (c) {
                                          HapticFeedback.selectionClick();
                                          _category.value = c.label;
                                        },
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Tombol aksi ─────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: cs.error,
                      shape: shape,
                    ),
                    onPressed: _delete,
                    child: const Text('Hapus'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ListenableBuilder(
                    listenable: Listenable.merge([
                      _amountC,
                      _titleC,
                      _type,
                      _category,
                    ]),
                    builder: (_, _) => FilledButton(
                      style: FilledButton.styleFrom(shape: shape),
                      onPressed:
                          _amount > 0 &&
                              _titleC.text.trim().isNotEmpty &&
                              _categoryValid
                          ? _save
                          : null,
                      child: const Text('Simpan'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Saklar tiga tipe, gayanya identik dengan saklar di Tambah Catatan:
/// pil aktif bergeser dengan `AnimatedPositioned`, ikon centang
/// muncul dengan `AnimatedSize`, teks berubah via `AnimatedDefaultTextStyle`,
/// dan seluruh animasi dibungkus `RepaintBoundary`.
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
    final activeIndex = _options.indexWhere((o) => o.$1 == value);

    Widget option(String text, TransactionType type, bool active) {
      return Expanded(
        child: Semantics(
          button: true,
          selected: active,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onChanged(type),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: AnimatedDefaultTextStyle(
                  duration: transitionDuration,
                  curve: transitionCurve,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: active ? cs.primary : cs.onSurfaceVariant,
                  ),
                  child: Text(text),
                ),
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
            final seg = box.maxWidth / _options.length;
            return Stack(
              children: [
                AnimatedPositioned(
                  duration: transitionDuration,
                  curve: transitionCurve,
                  left: activeIndex * seg,
                  width: seg,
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
                    for (final (type, label) in _options)
                      option(label, type, value == type),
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
