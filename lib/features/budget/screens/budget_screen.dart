import 'package:material_ui/material_ui.dart';

import '../../../shared/models/account_model.dart';
import '../../../shared/models/transaction_model.dart';
import '../../account/widgets/money_input.dart';
import '../../transaction/models/transaction_category.dart';
import '../../transaction/providers/transaction_scope.dart';
import '../../transaction/widgets/add_transaction_sheet.dart'
    show fieldDecoration, fieldText;
import '../models/budget_model.dart';

class BudgetScreen extends StatelessWidget {
  const BudgetScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tx = TransactionScope.of(context);
    final plan = tx.budget;
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Anggaran Bulanan')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            for (final group in BudgetGroup.values) ...[
              Text(
                group.label,
                style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              _BudgetRow(
                icon: Icons.donut_large_rounded,
                title: 'Total ${group.label.toLowerCase()}',
                spent: plan.groupSpent(tx.items, group),
                limit: plan.groupLimit(group),
                onTap: () => showDialog<void>(
                  context: context,
                  builder: (_) => _BudgetDialog(name: group.key),
                ),
              ),
              for (final c in expenseCategories)
                if (plan.groupOf(c.label) == group)
                  _BudgetRow(
                    icon: c.icon,
                    title: c.label,
                    spent: plan.categorySpent(tx.items, c.label),
                    limit: plan.limitOf(c.label),
                    onTap: () => showDialog<void>(
                      context: context,
                      builder: (_) => _BudgetDialog(name: c.label),
                    ),
                  ),
              const SizedBox(height: 14),
            ],
          ],
        ),
      ),
    );
  }
}

class _BudgetRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final int spent;
  final int limit;
  final VoidCallback onTap;

  const _BudgetRow({
    required this.icon,
    required this.title,
    required this.spent,
    required this.limit,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final over = limit > 0 && spent > limit;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: cs.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.75)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 20, color: cs.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        title,
                        style: tt.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const Icon(Icons.edit_outlined, size: 18),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  limit == 0
                      ? '${formatRupiah(spent)}, batas belum diatur'
                      : over
                      ? 'Lewat ${formatRupiah(spent - limit)} dari ${formatRupiah(limit)}'
                      : '${formatRupiah(spent)} dari ${formatRupiah(limit)}',
                  style: tt.bodySmall?.copyWith(
                    color: over ? cs.error : cs.onSurfaceVariant,
                  ),
                ),
                if (limit > 0) ...[
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: (spent / limit).clamp(0.0, 1.0),
                      minHeight: 6,
                      color: over ? cs.error : cs.primary,
                      backgroundColor: cs.surfaceContainerLow,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BudgetDialog extends StatefulWidget {
  final String name;
  const _BudgetDialog({required this.name});

  @override
  State<_BudgetDialog> createState() => _BudgetDialogState();
}

class _BudgetDialogState extends State<_BudgetDialog> {
  late final _isGroup = widget.name.startsWith('@');
  late final _plan = TransactionScope.read(context).budget;
  late final _limit = TextEditingController(
    text: (_plan.settings[widget.name]?.limit ?? 0) == 0
        ? ''
        : Currency.idr.input(_plan.settings[widget.name]!.limit),
  );
  late BudgetGroup _group = _plan.groupOf(widget.name);

  @override
  void dispose() {
    _limit.dispose();
    super.dispose();
  }

  void _save() {
    TransactionScope.read(context).saveBudget(
      BudgetSetting(
        name: widget.name,
        group: _isGroup ? null : _group,
        limit: Currency.idr.parse(_limit.text),
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return AlertDialog(
      title: Text(_isGroup ? 'Batas kelompok' : widget.name),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 6),
          TextField(
            controller: _limit,
            keyboardType: TextInputType.number,
            inputFormatters: const [MoneyFormatter(Currency.idr)],
            style: fieldText,
            decoration: fieldDecoration(
              cs,
              'Batas per bulan',
              hint: '0',
              prefix: 'Rp ',
            ),
          ),
          if (!_isGroup) ...[
            const SizedBox(height: 16),
            SegmentedButton<BudgetGroup>(
              segments: const [
                ButtonSegment(value: BudgetGroup.pokok, label: Text('Pokok')),
                ButtonSegment(
                  value: BudgetGroup.sekunder,
                  label: Text('Sekunder'),
                ),
              ],
              selected: {_group},
              onSelectionChanged: (s) => setState(() => _group = s.first),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        TextButton(onPressed: _save, child: const Text('Simpan')),
      ],
    );
  }
}
