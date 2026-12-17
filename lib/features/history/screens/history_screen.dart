import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/models/transaction_model.dart';
import '../../transaction/widgets/transaction_detail_sheet.dart';
import '../widgets/history_filter_bar.dart';
import '../widgets/history_header.dart';
import '../widgets/history_item_card.dart';


class HistoryScreen extends StatefulWidget {
  final List<TransactionItem>? initialTransactions;

  const HistoryScreen({super.key, this.initialTransactions});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen>
    with WidgetsBindingObserver {
  bool _amountsHidden = true;
  bool _searchMode = false;
  final _searchController = TextEditingController();
  String _query = '';

  DateTime _selectedMonth = DateTime(2026, 12);
  DateTimeRange? _customRange;

  TransactionType? _typeFilter;
  String _walletFilter = 'Semua';
  String _categoryFilter = 'Semua';
  HistorySort _sort = HistorySort.newest;

  late List<TransactionItem> _allTransactions;

  static const _walletOptions = ['Semua', 'BCA', 'GoPay', 'Tunai', 'Mandiri'];
  static const _categoryOptions = [
    'Semua',
    'Makanan',
    'Transport',
    'Belanja',
    'Tagihan',
    'Gaji',
    'Freelance',
    'Transfer',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _allTransactions = List<TransactionItem>.from(
      widget.initialTransactions ?? _dummyData(),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchController.clear();
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      if (!_amountsHidden && mounted) {
        setState(() => _amountsHidden = true);
      }
    }
  }

  static List<TransactionItem> _dummyData() => [
    TransactionItem(
      id: 'tx-101',
      title: 'Makan Siang Nasi Padang',
      note: 'Warung Padang Sederhana dekat kantor',
      category: 'Makanan',
      wallet: 'GoPay',
      icon: Icons.restaurant_rounded,
      amount: 35000,
      type: TransactionType.expense,
      time: DateTime(2026, 12, 11, 14, 8),
    ),
    TransactionItem(
      id: 'tx-102',
      title: 'Bensin Motor Pertamax',
      note: 'SPBU Dago',
      category: 'Transport',
      wallet: 'Tunai',
      icon: Icons.directions_car_rounded,
      amount: 25000,
      type: TransactionType.expense,
      time: DateTime(2026, 12, 11, 9, 15),
    ),
    TransactionItem(
      id: 'tx-103',
      title: 'Pindah Saldo ke GoPay',
      note: 'Top up saldo harian',
      category: 'Transfer',
      wallet: 'BCA',
      icon: Icons.swap_horiz_rounded,
      amount: 300000,
      type: TransactionType.transfer,
      time: DateTime(2026, 12, 10, 19, 30),
    ),
    TransactionItem(
      id: 'tx-104',
      title: 'Honor Desain UI Mobile',
      note: 'Termin kedua proyek klien',
      category: 'Freelance',
      wallet: 'BCA',
      icon: Icons.laptop_mac_rounded,
      amount: 1500000,
      type: TransactionType.income,
      time: DateTime(2026, 12, 8, 11, 20),
    ),
    TransactionItem(
      id: 'tx-105',
      title: 'Tagihan Internet & Listrik',
      note: 'Pembayaran rutin bulanan',
      category: 'Tagihan',
      wallet: 'BCA',
      icon: Icons.receipt_long_outlined,
      amount: 485000,
      type: TransactionType.expense,
      time: DateTime(2026, 12, 5, 8, 45),
    ),
    TransactionItem(
      id: 'tx-106',
      title: 'Gaji Bulanan',
      note: 'Gaji pokok Desember',
      category: 'Gaji',
      wallet: 'BCA',
      icon: Icons.work_outline_rounded,
      amount: 6800000,
      type: TransactionType.income,
      time: DateTime(2026, 12, 1, 9, 0),
    ),
    TransactionItem(
      id: 'tx-107',
      title: 'Belanja Kebutuhan Rumah',
      note: 'Supermarket akhir bulan',
      category: 'Belanja',
      wallet: 'Mandiri',
      icon: Icons.shopping_bag_outlined,
      amount: 420000,
      type: TransactionType.expense,
      time: DateTime(2026, 11, 28, 16, 45),
    ),
  ];

  List<TransactionItem> get _filteredTransactions {
    final q = _query.trim().toLowerCase();

    final result = _allTransactions.where((item) {
      if (_customRange != null) {
        final start = DateTime(
          _customRange!.start.year,
          _customRange!.start.month,
          _customRange!.start.day,
        );
        final end = DateTime(
          _customRange!.end.year,
          _customRange!.end.month,
          _customRange!.end.day,
          23,
          59,
          59,
        );
        if (item.time.isBefore(start) || item.time.isAfter(end)) {
          return false;
        }
      } else if (item.time.year != _selectedMonth.year ||
          item.time.month != _selectedMonth.month) {
        return false;
      }

      if (_typeFilter != null && item.type != _typeFilter) return false;
      if (_walletFilter != 'Semua' && item.wallet != _walletFilter) {
        return false;
      }
      if (_categoryFilter != 'Semua' && item.category != _categoryFilter) {
        return false;
      }

      if (q.isNotEmpty) {
        return item.title.toLowerCase().contains(q) ||
            item.note.toLowerCase().contains(q) ||
            item.category.toLowerCase().contains(q) ||
            item.wallet.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    result.sort(
      (a, b) => switch (_sort) {
        HistorySort.newest => b.time.compareTo(a.time),
        HistorySort.oldest => a.time.compareTo(b.time),
        HistorySort.highestAmount => b.amount.compareTo(a.amount),
        HistorySort.lowestAmount => a.amount.compareTo(b.amount),
      },
    );

    return result;
  }

  List<MapEntry<DateTime, List<TransactionItem>>> _groupByDate(
    List<TransactionItem> list,
  ) {
    final map = <DateTime, List<TransactionItem>>{};
    for (final item in list) {
      final day = DateTime(item.time.year, item.time.month, item.time.day);
      map.putIfAbsent(day, () => []).add(item);
    }
    return map.entries.toList();
  }

  Future<void> _pickDateRange() async {
    HapticFeedback.selectionClick();
    final now = DateTime.now();
    final result = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialDateRange: _customRange,
      helpText: 'Pilih Rentang Tanggal',
      saveText: 'Terapkan',
    );
    if (result != null && mounted) setState(() => _customRange = result);
  }

  void _duplicate(TransactionItem item) {
    HapticFeedback.lightImpact();
    final copy = item.copyWith(
      id: 'tx-${DateTime.now().microsecondsSinceEpoch}',
      time: DateTime.now(),
    );
    setState(() => _allTransactions.insert(0, copy));
    _snack('Catatan "${item.title}" diduplikat.');
  }

  void _delete(TransactionItem item) {
    HapticFeedback.mediumImpact();
    final idx = _allTransactions.indexWhere((e) => e.id == item.id);
    if (idx == -1) return;
    setState(() => _allTransactions.removeAt(idx));

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Catatan "${item.title}" dihapus.'),
          action: SnackBarAction(
            label: 'Urungkan',
            onPressed: () {
              if (mounted) setState(() => _allTransactions.insert(idx, item));
            },
          ),
        ),
      );
  }

  void _openSort() {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final cs = Theme.of(ctx).colorScheme;
        final options = [
          (HistorySort.newest, 'Terbaru', Icons.schedule_rounded),
          (HistorySort.oldest, 'Terlama', Icons.history_rounded),
          (
            HistorySort.highestAmount,
            'Nominal Terbesar',
            Icons.arrow_upward_rounded,
          ),
          (
            HistorySort.lowestAmount,
            'Nominal Terkecil',
            Icons.arrow_downward_rounded,
          ),
        ];
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Urutkan Transaksi',
                style: Theme.of(ctx).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              for (final (value, label, icon) in options)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  leading: Icon(
                    icon,
                    size: 20,
                    color: _sort == value ? cs.primary : cs.onSurfaceVariant,
                  ),
                  title: Text(label),
                  trailing: _sort == value
                      ? Icon(Icons.check_rounded, color: cs.primary)
                      : null,
                  onTap: () {
                    setState(() => _sort = value);
                    Navigator.of(ctx).pop();
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  void _openExport(int count) {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ekspor Riwayat ($count Transaksi)',
              style: Theme.of(ctx).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              leading: const Icon(Icons.table_chart_outlined),
              title: const Text('Ekspor ke CSV'),
              subtitle: const Text('Format spreadsheet (Excel / Sheets)'),
              onTap: () {
                Navigator.of(ctx).pop();
                _snack('Berkas CSV ($count transaksi) siap diunduh.');
              },
            ),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              leading: const Icon(Icons.picture_as_pdf_outlined),
              title: const Text('Ekspor ke PDF'),
              subtitle: const Text('Laporan ringkas siap cetak'),
              onTap: () {
                Navigator.of(ctx).pop();
                _snack('Laporan PDF ($count transaksi) siap diunduh.');
              },
            ),
          ],
        ),
      ),
    );
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(behavior: SnackBarBehavior.floating, content: Text(text)),
      );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final insideTabShell = Scaffold.maybeOf(context) != null;
    final bottomPad =
        MediaQuery.paddingOf(context).bottom + (insideTabShell ? 112 : 28);

    final filtered = _filteredTransactions;
    final totalIncome = filtered
        .where((e) => e.type == TransactionType.income)
        .fold(0, (s, e) => s + e.amount);
    final totalExpense = filtered
        .where((e) => e.type == TransactionType.expense)
        .fold(0, (s, e) => s + e.amount);
    final dateGroups = _groupByDate(filtered);

    final content = LayoutBuilder(
      builder: (context, constraints) {
        final padH = constraints.maxWidth < 360 ? 16.0 : 20.0;

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(padH, 16, padH, 12),
                  sliver: SliverToBoxAdapter(
                    child: HistoryHeader(
                      showBackButton:
                          !insideTabShell && Navigator.canPop(context),
                      searchMode: _searchMode,
                      searchController: _searchController,
                      amountsHidden: _amountsHidden,
                      hasActiveSort: _sort != HistorySort.newest,
                      onTogglePrivacy: () {
                        HapticFeedback.selectionClick();
                        setState(
                          () => _amountsHidden = !_amountsHidden,
                        );
                      },
                      onToggleSearch: () {
                        HapticFeedback.selectionClick();
                        setState(() {
                          _searchMode = !_searchMode;
                          if (!_searchMode) {
                            _searchController.clear();
                            _query = '';
                          }
                        });
                      },
                      onSearchChanged: (v) => setState(() => _query = v),
                      onSortPressed: _openSort,
                      onExportPressed: () => _openExport(filtered.length),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(padH, 0, padH, 14),
                  sliver: SliverToBoxAdapter(
                    child: HistoryFilterSection(
                      selectedMonth: _selectedMonth,
                      customRange: _customRange,
                      onPreviousMonth: () {
                        HapticFeedback.selectionClick();
                        setState(() {
                          _customRange = null;
                          _selectedMonth = DateTime(
                            _selectedMonth.year,
                            _selectedMonth.month - 1,
                          );
                        });
                      },
                      onNextMonth: () {
                        HapticFeedback.selectionClick();
                        setState(() {
                          _customRange = null;
                          _selectedMonth = DateTime(
                            _selectedMonth.year,
                            _selectedMonth.month + 1,
                          );
                        });
                      },
                      onCustomRangePressed: _pickDateRange,
                      onResetRange: () => setState(() => _customRange = null),
                      typeFilter: _typeFilter,
                      walletFilter: _walletFilter,
                      categoryFilter: _categoryFilter,
                      walletOptions: _walletOptions,
                      categoryOptions: _categoryOptions,
                      onTypeChanged: (j) {
                        HapticFeedback.selectionClick();
                        setState(() => _typeFilter = j);
                      },
                      onWalletChanged: (d) {
                        HapticFeedback.selectionClick();
                        setState(() => _walletFilter = d);
                      },
                      onCategoryChanged: (k) {
                        HapticFeedback.selectionClick();
                        setState(() => _categoryFilter = k);
                      },
                      totalIncome: totalIncome,
                      totalExpense: totalExpense,
                      amountsHidden: _amountsHidden,
                    ),
                  ),
                ),
                if (dateGroups.isEmpty)
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(padH, 12, padH, bottomPad),
                    sliver: SliverToBoxAdapter(
                      child: HistoryEmptyState(
                        hasActiveFilter:
                            _typeFilter != null ||
                            _walletFilter != 'Semua' ||
                            _categoryFilter != 'Semua' ||
                            _query.isNotEmpty ||
                            _customRange != null,
                        onResetPressed: () {
                          HapticFeedback.selectionClick();
                          setState(() {
                            _typeFilter = null;
                            _walletFilter = 'Semua';
                            _categoryFilter = 'Semua';
                            _query = '';
                            _searchController.clear();
                            _searchMode = false;
                            _customRange = null;
                          });
                        },
                      ),
                    ),
                  )
                else ...[
                  for (final group in dateGroups) ...[
                    SliverPersistentHeader(
                      pinned: true,
                      delegate: StickyDateHeaderDelegate(
                        date: group.key,
                        dailyTransactions: group.value,
                        padHorizontal: padH,
                        hidden: _amountsHidden,
                        backgroundColor: cs.surface,
                      ),
                    ),
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(padH, 4, padH, 12),
                      sliver: SliverList.separated(
                        itemCount: group.value.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (_, index) {
                          final item = group.value[index];
                          return HistoryItemCard(
                            item: item,
                            hidden: _amountsHidden,
                            onTap: () => showTransactionDetailSheet(
                              context,
                              item: item,
                              onSave: (updated) {
                                setState(() {
                                  final i = _allTransactions.indexWhere(
                                    (e) => e.id == item.id,
                                  );
                                  if (i != -1) _allTransactions[i] = updated;
                                });
                                _snack('Perubahan transaksi disimpan.');
                              },
                              onDelete: () => _delete(item),
                            ),
                            onDuplicate: () => _duplicate(item),
                            onDelete: () => _delete(item),
                          );
                        },
                      ),
                    ),
                  ],
                  SliverToBoxAdapter(child: SizedBox(height: bottomPad)),
                ],
              ],
            ),
          ),
        );
      },
    );

    if (insideTabShell) return content;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(body: SafeArea(bottom: false, child: content)),
    );
  }
}
