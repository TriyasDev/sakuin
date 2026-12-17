import 'package:material_ui/material_ui.dart';

import '../../../shared/models/transaction_model.dart';


const _monthNamesShort = [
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

const _dayNames = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

class StickyDateHeaderDelegate extends SliverPersistentHeaderDelegate {
  final DateTime date;
  final List<TransactionItem> dailyTransactions;
  final double padHorizontal;
  final bool hidden;
  final Color backgroundColor;

  const StickyDateHeaderDelegate({
    required this.date,
    required this.dailyTransactions,
    required this.padHorizontal,
    required this.hidden,
    required this.backgroundColor,
  });

  @override
  double get minExtent => 36;

  @override
  double get maxExtent => 36;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final positiveColor = isDark
        ? const Color(0xFF4ADE80)
        : const Color(0xFF15803D);

    int dailyNet = 0;
    for (final tx in dailyTransactions) {
      if (tx.type == TransactionType.income) dailyNet += tx.amount;
      if (tx.type == TransactionType.expense) dailyNet -= tx.amount;
    }

    final sign = dailyNet > 0 ? '+' : (dailyNet < 0 ? '-' : '');
    final netText = hidden
        ? 'Rp •••••'
        : '$sign${formatRupiah(dailyNet.abs())}';

    return Container(
      color: backgroundColor.withValues(alpha: 0.96),
      padding: EdgeInsets.symmetric(horizontal: padHorizontal),
      alignment: Alignment.center,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '${_dayNames[date.weekday - 1]}, ${date.day} ${_monthNamesShort[date.month - 1]} ${date.year}',
            style: tt.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: cs.onSurfaceVariant,
            ),
          ),
          Text(
            netText,
            style: tt.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: dailyNet > 0 ? positiveColor : cs.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(covariant StickyDateHeaderDelegate oldDelegate) {
    return oldDelegate.date != date ||
        oldDelegate.hidden != hidden ||
        oldDelegate.backgroundColor != backgroundColor ||
        oldDelegate.dailyTransactions.length != dailyTransactions.length;
  }
}

class HistoryItemCard extends StatelessWidget {
  final TransactionItem item;
  final bool hidden;
  final VoidCallback onTap;
  final VoidCallback onDuplicate;
  final VoidCallback onDelete;

  const HistoryItemCard({
    super.key,
    required this.item,
    required this.hidden,
    required this.onTap,
    required this.onDuplicate,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final positiveColor = isDark
        ? const Color(0xFF4ADE80)
        : const Color(0xFF15803D);

    final (prefix, amountColor, iconColor) = switch (item.type) {
      TransactionType.income => ('+', positiveColor, positiveColor),
      TransactionType.expense => ('-', cs.error, cs.primary),
      TransactionType.transfer => ('', cs.primary, cs.onSurfaceVariant),
    };

    final hour = item.time.hour.toString().padLeft(2, '0');
    final minute = item.time.minute.toString().padLeft(2, '0');

    return Dismissible(
      key: ValueKey(item.id),
      background: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        alignment: Alignment.centerLeft,
        decoration: BoxDecoration(
          color: cs.primary.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.copy_rounded, size: 18, color: cs.primary),
            const SizedBox(width: 6),
            Text(
              'Duplikat',
              style: tt.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: cs.primary,
              ),
            ),
          ],
        ),
      ),
      secondaryBackground: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        alignment: Alignment.centerRight,
        decoration: BoxDecoration(
          color: cs.error.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Hapus',
              style: tt.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: cs.error,
              ),
            ),
            const SizedBox(width: 6),
            Icon(Icons.delete_outline_rounded, size: 19, color: cs.error),
          ],
        ),
      ),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          onDuplicate();
          return false;
        }
        return true;
      },
      onDismissed: (_) => onDelete(),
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
                  child: Icon(item.icon, size: 20, color: iconColor),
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
                      if (item.note.isNotEmpty) ...[
                        const SizedBox(height: 1),
                        Text(
                          item.note,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: tt.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: cs.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              item.wallet,
                              style: tt.labelSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              '${item.category} • $hour:$minute',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: tt.labelSmall?.copyWith(
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  hidden
                      ? 'Rp •••••'
                      : '$prefix${formatRupiah(item.amount)}',
                  style: tt.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: amountColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class HistoryEmptyState extends StatelessWidget {
  final bool hasActiveFilter;
  final VoidCallback onResetPressed;

  const HistoryEmptyState({
    super.key,
    required this.hasActiveFilter,
    required this.onResetPressed,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.7)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: cs.surface,
              shape: BoxShape.circle,
            ),
            child: Icon(
              hasActiveFilter
                  ? Icons.search_off_rounded
                  : Icons.receipt_long_outlined,
              size: 26,
              color: cs.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            hasActiveFilter
                ? 'Transaksi Tidak Ditemukan'
                : 'Belum Ada Riwayat Transaksi',
            textAlign: TextAlign.center,
            style: tt.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: cs.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            hasActiveFilter
                ? 'Coba ubah kata kunci pencarian, periode waktu, atau reset filter yang sedang aktif.'
                : 'Catat pemasukan, pengeluaran, atau transfer pertamamu lewat tombol + di bawah.',
            textAlign: TextAlign.center,
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
          if (hasActiveFilter) ...[
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: onResetPressed,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Reset Semua Filter'),
            ),
          ],
        ],
      ),
    );
  }
}
