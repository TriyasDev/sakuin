import 'package:material_ui/material_ui.dart';

import '../../../shared/models/transaction_model.dart';


class HistoryFilterSection extends StatelessWidget {
  final DateTime selectedMonth;
  final DateTimeRange? customRange;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final VoidCallback onCustomRangePressed;
  final VoidCallback onResetRange;

  final TransactionType? typeFilter;
  final String walletFilter;
  final String categoryFilter;
  final List<String> walletOptions;
  final List<String> categoryOptions;
  final ValueChanged<TransactionType?> onTypeChanged;
  final ValueChanged<String> onWalletChanged;
  final ValueChanged<String> onCategoryChanged;

  final int totalIncome;
  final int totalExpense;
  final bool amountsHidden;

  const HistoryFilterSection({
    super.key,
    required this.selectedMonth,
    required this.customRange,
    required this.onPreviousMonth,
    required this.onNextMonth,
    required this.onCustomRangePressed,
    required this.onResetRange,
    required this.typeFilter,
    required this.walletFilter,
    required this.categoryFilter,
    required this.walletOptions,
    required this.categoryOptions,
    required this.onTypeChanged,
    required this.onWalletChanged,
    required this.onCategoryChanged,
    required this.totalIncome,
    required this.totalExpense,
    required this.amountsHidden,
  });

  static const _monthsShort = [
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

  static const _monthsFull = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  @override
  Widget build(BuildContext context) {
    final periodLabel = customRange != null
        ? '${customRange!.start.day} ${_monthsShort[customRange!.start.month - 1]} – '
              '${customRange!.end.day} ${_monthsShort[customRange!.end.month - 1]}'
        : '${_monthsFull[selectedMonth.month - 1]} ${selectedMonth.year}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PeriodRow(
          periodLabel: periodLabel,
          hasCustomRange: customRange != null,
          onPrev: onPreviousMonth,
          onNext: onNextMonth,
          onRangeTap: onCustomRangePressed,
          onRangeLongPress: onResetRange,
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: [
              _FilterPill(
                label: 'Semua',
                active: typeFilter == null,
                onTap: () => onTypeChanged(null),
              ),
              const SizedBox(width: 6),
              _FilterPill(
                label: 'Keluar',
                active: typeFilter == TransactionType.expense,
                onTap: () => onTypeChanged(TransactionType.expense),
              ),
              const SizedBox(width: 6),
              _FilterPill(
                label: 'Masuk',
                active: typeFilter == TransactionType.income,
                onTap: () => onTypeChanged(TransactionType.income),
              ),
              const SizedBox(width: 6),
              _FilterPill(
                label: 'Transfer',
                active: typeFilter == TransactionType.transfer,
                onTap: () => onTypeChanged(TransactionType.transfer),
              ),
              const SizedBox(width: 6),
              _DropdownPill(
                icon: Icons.account_balance_wallet_outlined,
                label: walletFilter == 'Semua' ? 'Dompet' : walletFilter,
                active: walletFilter != 'Semua',
                options: walletOptions,
                selected: walletFilter,
                onSelected: onWalletChanged,
              ),
              const SizedBox(width: 6),
              _DropdownPill(
                icon: Icons.sell_outlined,
                label: categoryFilter == 'Semua' ? 'Kategori' : categoryFilter,
                active: categoryFilter != 'Semua',
                options: categoryOptions,
                selected: categoryFilter,
                onSelected: onCategoryChanged,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _SummaryBar(
          totalIncome: totalIncome,
          totalExpense: totalExpense,
          hidden: amountsHidden,
        ),
      ],
    );
  }
}

class _PeriodRow extends StatelessWidget {
  final String periodLabel;
  final bool hasCustomRange;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onRangeTap;
  final VoidCallback onRangeLongPress;

  const _PeriodRow({
    required this.periodLabel,
    required this.hasCustomRange,
    required this.onPrev,
    required this.onNext,
    required this.onRangeTap,
    required this.onRangeLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Row(
      children: [
        Expanded(
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: cs.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: cs.outlineVariant.withValues(alpha: 0.7),
              ),
            ),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Bulan sebelumnya',
                  onPressed: onPrev,
                  icon: const Icon(Icons.chevron_left_rounded, size: 20),
                  color: cs.onSurface,
                  visualDensity: VisualDensity.compact,
                ),
                Expanded(
                  child: Text(
                    periodLabel,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tt.labelLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: cs.onSurface,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Bulan berikutnya',
                  onPressed: onNext,
                  icon: const Icon(Icons.chevron_right_rounded, size: 20),
                  color: cs.onSurface,
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Material(
          color: hasCustomRange
              ? cs.primary.withValues(alpha: 0.12)
              : cs.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: hasCustomRange
                  ? cs.primary
                  : cs.outlineVariant.withValues(alpha: 0.7),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onRangeTap,
            onLongPress: hasCustomRange ? onRangeLongPress : null,
            child: SizedBox(
              height: 40,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.date_range_rounded,
                      size: 17,
                      color: hasCustomRange
                          ? cs.primary
                          : cs.onSurfaceVariant,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Rentang',
                      style: tt.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: hasCustomRange ? cs.primary : cs.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Material(
      color: active ? cs.primary : cs.surfaceContainerLow,
      shape: StadiumBorder(
        side: BorderSide(
          color: active ? cs.primary : cs.outlineVariant.withValues(alpha: 0.75),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
          child: Text(
            label,
            style: tt.labelMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: active ? cs.onPrimary : cs.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

class _DropdownPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelected;

  const _DropdownPill({
    required this.icon,
    required this.label,
    required this.active,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return PopupMenuButton<String>(
      tooltip: 'Filter $label',
      initialValue: selected,
      color: cs.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.75)),
      ),
      onSelected: onSelected,
      itemBuilder: (_) => [
        for (final item in options)
          PopupMenuItem<String>(
            value: item,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    item,
                    style: tt.bodyMedium?.copyWith(
                      fontWeight: item == selected
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: item == selected ? cs.primary : cs.onSurface,
                    ),
                  ),
                ),
                if (item == selected)
                  Icon(Icons.check_rounded, size: 18, color: cs.primary),
              ],
            ),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: active
              ? cs.primary.withValues(alpha: 0.12)
              : cs.surfaceContainerLow,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: active
                ? cs.primary
                : cs.outlineVariant.withValues(alpha: 0.75),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: active ? cs.primary : cs.onSurfaceVariant,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: tt.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: active ? cs.primary : cs.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 2),
            Icon(
              Icons.arrow_drop_down_rounded,
              size: 16,
              color: active ? cs.primary : cs.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryBar extends StatelessWidget {
  final int totalIncome;
  final int totalExpense;
  final bool hidden;

  const _SummaryBar({
    required this.totalIncome,
    required this.totalExpense,
    required this.hidden,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final positiveColor = isDark
        ? const Color(0xFF4ADE80)
        : const Color(0xFF15803D);

    final difference = totalIncome - totalExpense;
    final netColor = difference > 0
        ? positiveColor
        : (difference < 0 ? cs.error : cs.onSurface);

    Widget summaryColumn(String title, String value, Color color) => Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Column(
          children: [
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                maxLines: 1,
                style: tt.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.7)),
      ),
      child: Row(
        children: [
          summaryColumn(
            'Pemasukan',
            hidden ? 'Rp •••••' : formatRupiahCompact(totalIncome),
            positiveColor,
          ),
          Container(
            width: 1,
            height: 28,
            color: cs.outlineVariant.withValues(alpha: 0.7),
          ),
          summaryColumn(
            'Pengeluaran',
            hidden ? 'Rp •••••' : formatRupiahCompact(totalExpense),
            cs.error,
          ),
          Container(
            width: 1,
            height: 28,
            color: cs.outlineVariant.withValues(alpha: 0.7),
          ),
          summaryColumn(
            'Selisih',
            hidden
                ? 'Rp •••••'
                : '${difference > 0 ? '+' : (difference < 0 ? '-' : '')}${formatRupiahCompact(difference.abs())}',
            netColor,
          ),
        ],
      ),
    );
  }
}
