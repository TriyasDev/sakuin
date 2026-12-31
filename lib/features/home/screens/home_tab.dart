import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/models/transaction_model.dart';
import '../../account/widgets/account_strip.dart';
import '../../transaction/models/transaction_suggestion.dart';
import '../../transaction/providers/transaction_scope.dart';
import '../../transaction/widgets/quick_add_bar.dart';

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

ShapeBorder _outlined(ColorScheme cs) => RoundedRectangleBorder(
  borderRadius: BorderRadius.circular(16),
  side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.75)),
);

Color _positive(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const Color(0xFF4ADE80)
    : const Color(0xFF15803D);

class HomeTab extends StatefulWidget {
  final String userName;
  final FinanceSummary summary;
  final List<TransactionItem> transactions;
  final List<TransactionSuggestion> suggestions;
  final ValueChanged<TransactionSuggestion> onQuickAdd;
  final ValueChanged<TransactionItem> onTransactionPressed;
  final VoidCallback onSeeAllPressed;

  const HomeTab({
    super.key,
    required this.userName,
    required this.summary,
    required this.transactions,
    required this.suggestions,
    required this.onQuickAdd,
    required this.onTransactionPressed,
    required this.onSeeAllPressed,
  });

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> with WidgetsBindingObserver {
  // Saldo disamarkan secara default dan terkunci lagi saat app ke latar.
  bool _hidden = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && !_hidden && mounted) {
      setState(() => _hidden = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final summary = widget.summary;
    final bottomPadding = MediaQuery.paddingOf(context).bottom + 112;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: EdgeInsets.fromLTRB(20, 16, 20, bottomPadding),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Halo, ${widget.userName}!',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tt.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.5,
                        color: cs.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    summary.periodLabel,
                    style: tt.labelLarge?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _BalanceCard(
                summary: summary,
                hidden: _hidden,
                onToggle: () {
                  HapticFeedback.selectionClick();
                  setState(() => _hidden = !_hidden);
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _FlowTile(
                      label: 'Masuk',
                      amount: summary.totalIncome,
                      hidden: _hidden,
                      icon: Icons.arrow_upward_rounded,
                      color: _positive(context),
                      onTap: widget.onSeeAllPressed,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _FlowTile(
                      label: 'Keluar',
                      amount: summary.totalExpense,
                      hidden: _hidden,
                      icon: Icons.arrow_downward_rounded,
                      color: cs.error,
                      onTap: widget.onSeeAllPressed,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              AccountStrip(hidden: _hidden),
              const SizedBox(height: 20),
              QuickAddBar(
                suggestions: widget.suggestions,
                onSelected: widget.onQuickAdd,
              ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Transaksi terbaru',
                      style: tt.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: cs.onSurface,
                      ),
                    ),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: widget.onSeeAllPressed,
                    child: const Text('Lihat semua'),
                  ),
                ],
              ),
              if (widget.transactions.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    'Belum ada catatan. Ketuk tombol + untuk mulai.',
                    textAlign: TextAlign.center,
                    style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                  ),
                )
              else
                for (final item in widget.transactions)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Material(
                      color: cs.surface,
                      shape: _outlined(cs),
                      clipBehavior: Clip.antiAlias,
                      child: _TransactionRow(
                        item: item,
                        hidden: _hidden,
                        onTap: () => widget.onTransactionPressed(item),
                      ),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Satu-satunya blok berwarna penuh di Beranda.
class _BalanceCard extends StatelessWidget {
  final FinanceSummary summary;
  final bool hidden;
  final VoidCallback onToggle;

  const _BalanceCard({
    required this.summary,
    required this.hidden,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final on = cs.onPrimary;

    // Sisa anggaran dibagi sisa hari bulan ini (termasuk hari ini).
    final now = DateTime.now();
    final daysLeft = DateTime(now.year, now.month + 1, 0).day - now.day + 1;
    final over = summary.budgetUsed - summary.budgetLimit;
    final daily = summary.budgetRemaining ~/ daysLeft;

    String money(int value) => hidden ? 'Rp •••••' : formatRupiah(value);

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 12, 20),
      decoration: BoxDecoration(
        color: cs.primary,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Total saldo',
                  style: tt.titleSmall?.copyWith(color: on),
                ),
              ),
              IconButton(
                tooltip: hidden ? 'Tampilkan saldo' : 'Sembunyikan saldo',
                onPressed: onToggle,
                color: on,
                icon: Icon(
                  hidden
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
              ),
            ],
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              money(summary.totalBalance),
              style: tt.headlineLarge?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -1,
                color: on,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  summary.budgetLimit == 0
                      ? 'Atur anggaran di Profil > Target Anggaran'
                      : over > 0
                      ? 'Anggaran terlewati ${money(over)}'
                      : 'Aman dipakai hari ini ${money(daily)}',
                  style: tt.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: on,
                  ),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: summary.budgetRatio,
                    minHeight: 6,
                    color: on,
                    backgroundColor: on.withValues(alpha: 0.25),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Terpakai ${summary.usedPercent}% dari ${money(summary.budgetLimit)}',
                  style: tt.bodySmall?.copyWith(color: on),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FlowTile extends StatelessWidget {
  final String label;
  final int amount;
  final bool hidden;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _FlowTile({
    required this.label,
    required this.amount,
    required this.hidden,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Material(
      color: cs.surface,
      shape: _outlined(cs),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(icon, size: 20, color: color),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: tt.labelMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        hidden ? 'Rp •••••' : formatRupiahCompact(amount),
                        style: tt.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: cs.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TransactionRow extends StatelessWidget {
  final TransactionItem item;
  final bool hidden;
  final VoidCallback onTap;

  const _TransactionRow({
    required this.item,
    required this.hidden,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final (prefix, color) = switch (item.type) {
      TransactionType.income => ('+', _positive(context)),
      TransactionType.expense => ('-', cs.onSurface),
      TransactionType.transfer => ('', cs.onSurfaceVariant),
    };

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: cs.surfaceContainerLow,
                shape: BoxShape.circle,
              ),
              child: Icon(item.icon, size: 20, color: cs.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tt.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: cs.onSurface,
                    ),
                  ),
                  Text(
                    '${item.time.day} ${_months[item.time.month - 1]}, ${item.category}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(
              hidden
                  ? 'Rp •••••'
                  : '$prefix${TransactionScope.of(context).currencyOfName(item.wallet).format(item.amount)}',
              style: tt.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
