import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/models/transaction_model.dart';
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
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) =>
        _TransactionDetailSheet(item: item, onSave: onSave, onDelete: onDelete),
  );
}

class _TransactionDetailSheet extends StatefulWidget {
  final TransactionItem item;
  final ValueChanged<TransactionItem> onSave;
  final VoidCallback onDelete;

  const _TransactionDetailSheet({
    required this.item,
    required this.onSave,
    required this.onDelete,
  });

  @override
  State<_TransactionDetailSheet> createState() =>
      _TransactionDetailSheetState();
}

class _TransactionDetailSheetState extends State<_TransactionDetailSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _noteController;
  late final TextEditingController _amountController;
  late TransactionType _type;
  late String _wallet;

  static const _walletOptions = ['BCA', 'GoPay', 'Tunai', 'Mandiri', 'Utama'];

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.item.title);
    _noteController = TextEditingController(text: widget.item.note);
    _amountController = TextEditingController(
      text: widget.item.amount.toString(),
    );
    _type = widget.item.type;
    _wallet = _walletOptions.contains(widget.item.wallet)
        ? widget.item.wallet
        : _walletOptions.first;
  }

  @override
  void dispose() {
    _titleController.clear();
    _noteController.clear();
    _amountController.clear();
    _titleController.dispose();
    _noteController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  void _saveChanges() {
    final newTitle = _titleController.text.trim();
    final newAmount =
        int.tryParse(
          _amountController.text.replaceAll(RegExp(r'[^0-9]'), ''),
        ) ??
        0;
    if (newTitle.isEmpty || newAmount <= 0) return;

    final result = widget.item.copyWith(
      title: newTitle,
      note: _noteController.text.trim(),
      amount: newAmount,
      type: _type,
      wallet: _wallet,
    );
    Navigator.of(context).pop();
    widget.onSave(result);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Detail & Edit Transaksi',
                    style: tt.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                      color: cs.onSurface,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Hapus transaksi',
                  onPressed: () {
                    Navigator.of(context).pop();
                    widget.onDelete();
                  },
                  icon: Icon(Icons.delete_outline_rounded, color: cs.error),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SegmentedButton<TransactionType>(
              segments: const [
                ButtonSegment(
                  value: TransactionType.expense,
                  label: Text('Keluar'),
                ),
                ButtonSegment(
                  value: TransactionType.income,
                  label: Text('Masuk'),
                ),
                ButtonSegment(
                  value: TransactionType.transfer,
                  label: Text('Transfer'),
                ),
              ],
              selected: {_type},
              onSelectionChanged: (s) => setState(() => _type = s.first),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(12),
              ],
              decoration: const InputDecoration(
                labelText: 'Nominal (Rp)',
                prefixText: 'Rp ',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _titleController,
              textCapitalization: TextCapitalization.sentences,
              inputFormatters: [LengthLimitingTextInputFormatter(60)],
              decoration: const InputDecoration(labelText: 'Nama Transaksi'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteController,
              textCapitalization: TextCapitalization.sentences,
              inputFormatters: [LengthLimitingTextInputFormatter(100)],
              decoration: const InputDecoration(
                labelText: 'Catatan (opsional)',
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _wallet,
              decoration: const InputDecoration(labelText: 'Akun / Dompet'),
              items: _walletOptions
                  .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _wallet = v);
              },
            ),

            if (widget.item.receipt != null)
              ReceiptView(fileName: widget.item.receipt!),

            const SizedBox(height: 20),
            FilledButton(
              onPressed: _saveChanges,
              child: const Text('Simpan Perubahan'),
            ),
          ],
        ),
      ),
    );
  }
}
