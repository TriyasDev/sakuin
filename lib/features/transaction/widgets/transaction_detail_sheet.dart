import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/models/transaction_model.dart';

Future<void> showTransactionDetailSheet(
  BuildContext context, {
  required TransaksiItem item,
  required ValueChanged<TransaksiItem> onSimpan,
  required VoidCallback onHapus,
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
    builder: (_) => _TransactionDetailSheet(
      item: item,
      onSimpan: onSimpan,
      onHapus: onHapus,
    ),
  );
}

class _TransactionDetailSheet extends StatefulWidget {
  final TransaksiItem item;
  final ValueChanged<TransaksiItem> onSimpan;
  final VoidCallback onHapus;

  const _TransactionDetailSheet({
    required this.item,
    required this.onSimpan,
    required this.onHapus,
  });

  @override
  State<_TransactionDetailSheet> createState() =>
      _TransactionDetailSheetState();
}

class _TransactionDetailSheetState extends State<_TransactionDetailSheet> {
  late final TextEditingController _judulC;
  late final TextEditingController _catatanC;
  late final TextEditingController _nominalC;
  late JenisTransaksi _jenis;
  late String _dompet;

  static const _opsiDompet = ['BCA', 'GoPay', 'Tunai', 'Mandiri', 'Utama'];

  @override
  void initState() {
    super.initState();
    _judulC = TextEditingController(text: widget.item.judul);
    _catatanC = TextEditingController(text: widget.item.catatan);
    _nominalC = TextEditingController(text: widget.item.nominal.toString());
    _jenis = widget.item.jenis;
    _dompet = _opsiDompet.contains(widget.item.dompet)
        ? widget.item.dompet
        : _opsiDompet.first;
  }

  @override
  void dispose() {
    _judulC.clear();
    _catatanC.clear();
    _nominalC.clear();
    _judulC.dispose();
    _catatanC.dispose();
    _nominalC.dispose();
    super.dispose();
  }

  void _simpan() {
    final judulBaru = _judulC.text.trim();
    final nominalBaru =
        int.tryParse(_nominalC.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    if (judulBaru.isEmpty || nominalBaru <= 0) return;

    final hasil = widget.item.copyWith(
      judul: judulBaru,
      catatan: _catatanC.text.trim(),
      nominal: nominalBaru,
      jenis: _jenis,
      dompet: _dompet,
    );
    Navigator.of(context).pop();
    widget.onSimpan(hasil);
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
                    widget.onHapus();
                  },
                  icon: Icon(Icons.delete_outline_rounded, color: cs.error),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SegmentedButton<JenisTransaksi>(
              segments: const [
                ButtonSegment(
                  value: JenisTransaksi.pengeluaran,
                  label: Text('Keluar'),
                ),
                ButtonSegment(
                  value: JenisTransaksi.pemasukan,
                  label: Text('Masuk'),
                ),
                ButtonSegment(
                  value: JenisTransaksi.transfer,
                  label: Text('Transfer'),
                ),
              ],
              selected: {_jenis},
              onSelectionChanged: (s) => setState(() => _jenis = s.first),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _nominalC,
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
              controller: _judulC,
              textCapitalization: TextCapitalization.sentences,
              inputFormatters: [LengthLimitingTextInputFormatter(60)],
              decoration: const InputDecoration(labelText: 'Nama Transaksi'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _catatanC,
              textCapitalization: TextCapitalization.sentences,
              inputFormatters: [LengthLimitingTextInputFormatter(100)],
              decoration: const InputDecoration(
                labelText: 'Catatan (opsional)',
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _dompet,
              decoration: const InputDecoration(labelText: 'Akun / Dompet'),
              items: _opsiDompet
                  .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _dompet = v);
              },
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _simpan,
              child: const Text('Simpan Perubahan'),
            ),
          ],
        ),
      ),
    );
  }
}
