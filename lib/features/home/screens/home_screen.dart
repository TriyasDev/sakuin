import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/models/transaction_model.dart';
import '../../../shared/widgets/nav_bottom.dart';
import '../../history/screens/history_screen.dart';
import '../../profile/screens/profile_screen.dart';
import '../../transaction/widgets/add_transaction_sheet.dart';
import '../../statistics/screens/statistics_screen.dart';
import '../../transaction/models/transaction_suggestion.dart';
import '../../transaction/providers/transaction_provider.dart';
import '../../transaction/providers/transaction_scope.dart';
import '../../transaction/widgets/transaction_detail_sheet.dart';
import 'home_tab.dart';

class HomeScreen extends StatefulWidget {
  final String email;
  const HomeScreen({super.key, required this.email});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  static const _tabs = [
    NavBottomItem(
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      label: 'Beranda',
    ),
    NavBottomItem(
      icon: Icons.receipt_long_outlined,
      activeIcon: Icons.receipt_long_rounded,
      label: 'Riwayat',
    ),
    NavBottomItem(
      icon: Icons.insert_chart_outlined,
      activeIcon: Icons.insert_chart_rounded,
      label: 'Statistik',
    ),
    NavBottomItem(
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
      label: 'Profil',
    ),
  ];

  // Dummy data rapi — tinggal ganti dengan State Management / Repository nanti
  static const _dummySummary = FinanceSummary(
    periodLabel: 'Des 2026',
    totalBalance: 4250000,
    totalIncome: 6800000,
    totalExpense: 2550000,
    budgetLimit: 4000000,
    budgetUsed: 2550000,
  );

  static final _dummyTransactions = <TransactionItem>[
    TransactionItem(
      id: 'tx-1',
      title: 'Makan Siang',
      category: 'Makanan',
      icon: Icons.ramen_dining_outlined,
      amount: 35000,
      type: TransactionType.expense,
      time: DateTime(2026, 12, 11, 14, 8),
    ),
    TransactionItem(
      id: 'tx-2',
      title: 'Bensin Motor',
      category: 'Transport',
      icon: Icons.directions_car_outlined,
      amount: 25000,
      type: TransactionType.expense,
      time: DateTime(2026, 12, 11, 9, 15),
    ),
    TransactionItem(
      id: 'tx-3',
      title: 'Belanja Bulanan',
      category: 'Belanja',
      icon: Icons.shopping_bag_outlined,
      amount: 420000,
      type: TransactionType.expense,
      time: DateTime(2026, 11, 28, 16, 45),
    ),
  ];

  int _index = 0;

  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
    value: 1,
  );
  late final Animation<double> _opacity = CurvedAnimation(
    parent: _fade,
    curve: Curves.easeOut,
  );

  final _visited = <int>{0};

  String get _nameFromEmail {
    final namePart = widget.email.split('@').first.trim();
    if (namePart.isEmpty) return 'Budi';
    final firstWord = namePart.split(RegExp(r'[._-]')).first;
    return firstWord[0].toUpperCase() + firstWord.substring(1);
  }

  @override
  void dispose() {
    _fade.dispose();
    super.dispose();
  }

  void _selectTab(int i) {
    if (i == _index) return;
    setState(() {
      _index = i;
      _visited.add(i);
    });
    _fade.forward(from: 0);
  }

  void _openAddSheet() {
    final tx = TransactionScope.read(context);
    showAddTransactionSheet(
      context,
      onScanReceiptPressed: _scanReceipt,
      suggestionsFor: (type, query) => tx.suggestionsFor(type, query: query),
      onQuickAdd: (s) => _quickAdd(tx, s),
      onSave: (draft) => _saveDraft(tx, draft),
    );
  }

  Future<void> _saveDraft(
    TransactionProvider tx,
    TransactionDraft draft,
  ) async {
    await tx.create(
      type: draft.type,
      amount: draft.amount,
      title: draft.note.isEmpty ? draft.category.label : draft.note,
      category: draft.category.label,
      time: draft.timestamp,
    );
    if (!mounted) return;
    _showSaved(
      '${draft.category.label} Rp ${formatThousands(draft.amount)} tersimpan',
    );
  }

  Future<void> _quickAdd(
    TransactionProvider tx,
    TransactionSuggestion s,
  ) async {
    final item = await tx.create(
      type: s.type,
      amount: s.amount,
      title: s.label,
      category: s.category,
      wallet: s.wallet,
    );
    if (!mounted) return;
    _showSaved(
      '${item.title} • ${formatRupiah(item.amount)} tersimpan',
      onEdit: () => showTransactionDetailSheet(
        context,
        item: item,
        onSave: tx.update,
        onDelete: () => tx.remove(item.id),
      ),
    );
  }

  void _showSaved(String message, {VoidCallback? onEdit}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(message),
          action: onEdit == null
              ? null
              : SnackBarAction(label: 'Edit', onPressed: onEdit),
        ),
      );
  }

  // DEMO sementara: pura-pura hasil scan agar tampilan "terisi" bisa dicoba.
  // Nanti ganti dengan kamera + pembacaan nota sungguhan.
  Future<ReceiptScan?> _scanReceipt() async {
    return const ReceiptScan(amount: 35000);
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        extendBody: true,
        body: SafeArea(
          bottom: false,
          child: FadeTransition(
            opacity: _opacity,
            child: IndexedStack(
              index: _index,
              children: [
                HomeTab(
                  userName: _nameFromEmail,
                  summary: _dummySummary,
                  transactions: _dummyTransactions,
                  onSeeAllPressed: () => _selectTab(1),
                ),
                _visited.contains(1)
                    ? const HistoryScreen()
                    : const SizedBox.shrink(),
                _visited.contains(2)
                    ? const StatisticsScreen()
                    : const SizedBox.shrink(),
                _visited.contains(3)
                    ? ProfileScreen(
                        email: widget.email,
                        userName: _nameFromEmail,
                      )
                    : const SizedBox.shrink(),
              ],
            ),
          ),
        ),
        bottomNavigationBar: NavBottom(
          items: _tabs,
          currentIndex: _index,
          onTabSelected: _selectTab,
          onAddPressed: _openAddSheet,
        ),
      ),
    );
  }
}
