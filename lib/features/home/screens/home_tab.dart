import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/models/transaction_model.dart';

class HomeTab extends StatefulWidget {
  final String userName;
  final FinanceSummary summary;
  final List<TransactionItem> transactions;
  final VoidCallback onSeeAllPressed;
  final VoidCallback? onPeriodPressed;
  final VoidCallback? onNotificationPressed;

  const HomeTab({
    super.key,
    required this.userName,
    required this.summary,
    required this.transactions,
    required this.onSeeAllPressed,
    this.onPeriodPressed,
    this.onNotificationPressed,
  });

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> with WidgetsBindingObserver {
  // Standar privasi Apple Wallet: saldo disamarkan secara default & otomatis
  // terkunci kembali saat aplikasi masuk ke latar belakang (background).
  bool _balanceHidden = true;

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
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      if (!_balanceHidden && mounted) {
        setState(() => _balanceHidden = true);
      }
    }
  }

  void _toggleBalanceVisibility() {
    HapticFeedback.selectionClick();
    setState(() => _balanceHidden = !_balanceHidden);
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.paddingOf(context).bottom + 112;

    return LayoutBuilder(
      builder: (context, constraints) {
        // Padding adaptif & batas lebar maksimum 480 agar simetris dengan NavBottom
        final padH = constraints.maxWidth < 360 ? 16.0 : 20.0;

        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          padding: EdgeInsets.fromLTRB(padH, 16, padH, bottomPadding),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _HomeHeader(
                    userName: widget.userName,
                    periodLabel: widget.summary.periodLabel,
                    onPeriodPressed: widget.onPeriodPressed,
                    onNotificationPressed: widget.onNotificationPressed,
                  ),
                  const SizedBox(height: 18),
                  _BalanceSummaryCard(
                    summary: widget.summary,
                    hidden: _balanceHidden,
                    onToggleHidden: _toggleBalanceVisibility,
                  ),
                  const SizedBox(height: 14),
                  _MonthlyBudgetCard(
                    summary: widget.summary,
                    hidden: _balanceHidden,
                  ),
                  const SizedBox(height: 14),
                  _RecentTransactionsCard(
                    transactions: widget.transactions,
                    hidden: _balanceHidden,
                    onSeeAllPressed: widget.onSeeAllPressed,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// 1. Header Bar: Sapaan dinamis di kiri, chip periode pill & ikon lonceng bersih di kanan.
class _HomeHeader extends StatelessWidget {
  final String userName;
  final String periodLabel;
  final VoidCallback? onPeriodPressed;
  final VoidCallback? onNotificationPressed;

  const _HomeHeader({
    required this.userName,
    required this.periodLabel,
    this.onPeriodPressed,
    this.onNotificationPressed,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Personal Finance',
                style: tt.labelMedium?.copyWith(
                  color: cs.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  'Halo, $userName!',
                  maxLines: 1,
                  style: tt.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                    color: cs.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Material(
          color: cs.surface,
          shape: StadiumBorder(
            side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.85)),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              onPeriodPressed?.call();
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    periodLabel,
                    style: tt.labelLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: cs.onSurface,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.arrow_drop_down_rounded,
                    size: 18,
                    color: cs.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        IconButton(
          tooltip: 'Notifikasi',
          onPressed: () {
            HapticFeedback.selectionClick();
            onNotificationPressed?.call();
          },
          icon: Icon(
            Icons.notifications_none_rounded,
            size: 24,
            color: cs.onSurface,
          ),
        ),
      ],
    );
  }
}

/// 2. Kartu Ringkasan Utama (Total Saldo + 2 Kotak Mini Simetris Pemasukan & Pengeluaran).
class _BalanceSummaryCard extends StatelessWidget {
  final FinanceSummary summary;
  final bool hidden;
  final VoidCallback onToggleHidden;

  const _BalanceSummaryCard({
    required this.summary,
    required this.hidden,
    required this.onToggleHidden,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Warna hijau semantik adaptif terhadap mode terang/gelap
    final positiveColor = isDark
        ? const Color(0xFF4ADE80)
        : const Color(0xFF15803D);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Total Saldo',
            style: tt.titleSmall?.copyWith(
              color: cs.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Flexible(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  switchInCurve: appleCurve,
                  switchOutCurve: appleCurve,
                  layoutBuilder: (currentChild, previousChildren) => Stack(
                    alignment: Alignment.centerLeft,
                    children: [...previousChildren, ?currentChild],
                  ),
                  child: FittedBox(
                    key: ValueKey(hidden),
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      hidden
                          ? 'Rp •••••••'
                          : formatRupiah(summary.totalBalance),
                      maxLines: 1,
                      style: tt.headlineMedium?.copyWith(
                        fontSize: 30,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.8,
                        color: cs.onSurface,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Semantics(
                button: true,
                label: hidden ? 'Tampilkan saldo' : 'Sembunyikan saldo',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onToggleHidden,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      hidden
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 22,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _CashFlowBox(
                  label: 'Pemasukan',
                  amount: hidden
                      ? 'Rp •••••'
                      : formatRupiah(summary.totalIncome),
                  icon: Icons.arrow_upward_rounded,
                  accentColor: positiveColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _CashFlowBox(
                  label: 'Pengeluaran',
                  amount: hidden
                      ? 'Rp •••••'
                      : formatRupiah(summary.totalExpense),
                  icon: Icons.arrow_downward_rounded,
                  accentColor: cs.error,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CashFlowBox extends StatelessWidget {
  final String label;
  final String amount;
  final IconData icon;
  final Color accentColor;

  const _CashFlowBox({
    required this.label,
    required this.amount,
    required this.icon,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.75)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 13, color: accentColor),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.labelMedium?.copyWith(
                    color: cs.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              amount,
              maxLines: 1,
              style: tt.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
                color: accentColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 3. Kartu Indikator Anggaran (Anggaran Bulan Ini).
class _MonthlyBudgetCard extends StatelessWidget {
  final FinanceSummary summary;
  final bool hidden;

  const _MonthlyBudgetCard({required this.summary, required this.hidden});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final overBudget = summary.budgetUsed > summary.budgetLimit;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.75)),
        boxShadow: [
          BoxShadow(
            color: cs.shadow.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Anggaran Bulan Ini',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text.rich(
                TextSpan(
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  children: [
                    const TextSpan(text: 'Sisa '),
                    TextSpan(
                      text: hidden
                          ? 'Rp •••••'
                          : formatRupiah(summary.budgetRemaining),
                      style: tt.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: overBudget ? cs.error : cs.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: summary.budgetRatio,
              minHeight: 8,
              backgroundColor: cs.surfaceContainerLow,
              valueColor: AlwaysStoppedAnimation<Color>(
                overBudget ? cs.error : cs.primary,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            hidden
                ? 'Terpakai ${summary.usedPercent}% • Batas Rp •••••'
                : 'Terpakai ${summary.usedPercent}% • Batas ${formatRupiah(summary.budgetLimit)}',
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// 4. Kartu Transaksi Terbaru (Grouped List di dalam Card).
class _RecentTransactionsCard extends StatelessWidget {
  final List<TransactionItem> transactions;
  final bool hidden;
  final VoidCallback onSeeAllPressed;

  const _RecentTransactionsCard({
    required this.transactions,
    required this.hidden,
    required this.onSeeAllPressed,
  });

  static const _monthNamesShort = [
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

  static const _monthNamesFull = [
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

  String _formatTime(DateTime dt, String category) {
    final day = dt.day.toString().padLeft(2, '0');
    final month = _monthNamesShort[dt.month - 1];
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$day $month • $hour:$minute • $category';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final now = DateTime.now();

    final Map<String, List<TransactionItem>> groups = {};
    for (final item in transactions) {
      final isThisMonth =
          item.time.year == now.year && item.time.month == now.month;
      final groupLabel = isThisMonth
          ? 'Bulan Ini'
          : '${_monthNamesFull[item.time.month - 1]} ${item.time.year}';
      groups.putIfAbsent(groupLabel, () => []).add(item);
    }

    final groupEntries = groups.entries.toList();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.75)),
        boxShadow: [
          BoxShadow(
            color: cs.shadow.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Transaksi Terbaru',
                style: tt.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: cs.onSurface,
                ),
              ),
              TextButton(
                onPressed: () {
                  HapticFeedback.selectionClick();
                  onSeeAllPressed();
                },
                child: const Text('Lihat Semua'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (groupEntries.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  'Belum ada transaksi tercatat.',
                  style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                ),
              ),
            )
          else
            for (var i = 0; i < groupEntries.length; i++) ...[
              if (i > 0) ...[
                const SizedBox(height: 14),
                Divider(color: cs.outlineVariant.withValues(alpha: 0.6)),
                const SizedBox(height: 14),
              ],
              Text(
                groupEntries[i].key,
                style: tt.labelMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                  color: cs.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              for (var j = 0; j < groupEntries[i].value.length; j++) ...[
                if (j > 0) const SizedBox(height: 14),
                _TransactionRow(
                  item: groupEntries[i].value[j],
                  subText: _formatTime(
                    groupEntries[i].value[j].time,
                    groupEntries[i].value[j].category,
                  ),
                  hidden: hidden,
                ),
              ],
            ],
        ],
      ),
    );
  }
}

class _TransactionRow extends StatelessWidget {
  final TransactionItem item;
  final String subText;
  final bool hidden;

  const _TransactionRow({
    required this.item,
    required this.subText,
    required this.hidden,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isIncome = item.type == TransactionType.income;

    final incomeColor = isDark
        ? const Color(0xFF4ADE80)
        : const Color(0xFF15803D);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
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
              const SizedBox(height: 2),
              Text(
                subText,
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
              : formatRupiah(item.amount, withSign: true, positive: isIncome),
          style: tt.bodyMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: isIncome ? incomeColor : cs.onSurface,
          ),
        ),
      ],
    );
  }
}
