import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/models/account_model.dart';
import '../../../shared/models/transaction_model.dart';
import '../../../shared/widgets/nav_bottom.dart';
import '../../budget/models/budget_model.dart';
import '../../budget/screens/budget_screen.dart';
import '../../history/screens/history_screen.dart';
import '../../profile/screens/profile_screen.dart';
import '../../statistics/screens/statistics_screen.dart';
import '../../transaction/models/transaction_suggestion.dart';
import '../../transaction/providers/transaction_provider.dart';
import '../../transaction/providers/transaction_scope.dart';
import '../../transaction/repositories/receipt_storage.dart';
import '../../transaction/widgets/add_transaction_sheet.dart';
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

  static const _months = [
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

  int _index = 0;
  final _visited = <int>{0};

  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
    value: 1,
  );
  late final Animation<double> _opacity = CurvedAnimation(
    parent: _fade,
    curve: Curves.easeOut,
  );

  FinanceSummary _summarize(
    List<TransactionItem> items,
    List<Account> accounts,
    BudgetPlan plan,
  ) {
    final now = DateTime.now();
    var balance = 0, income = 0, expense = 0;

    for (final item in items) {
      final thisMonth =
          item.time.year == now.year && item.time.month == now.month;
      if (item.type == TransactionType.income) {
        balance += item.idrAmount;
        if (thisMonth) income += item.idrAmount;
      } else if (item.type == TransactionType.expense) {
        balance -= item.idrAmount;
        if (thisMonth) expense += item.idrAmount;
      }
    }

    return FinanceSummary(
      periodLabel: '${_months[now.month - 1]} ${now.year}',
      totalBalance: accounts.isEmpty
          ? balance
          : accounts.fold<int>(0, (sum, a) => sum + a.idrValue(items)),
      totalIncome: income,
      totalExpense: expense,
      budgetLimit: plan.totalLimit,
      budgetUsed: plan.totalSpent(items),
    );
  }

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
      suggestionsFor: (type, query) => tx.suggestionsFor(type, query: query),
      onQuickAdd: (s) => _quickAdd(tx, s),
      onSave: (draft) => _saveDraft(tx, draft),
    );
  }

  Future<void> _saveDraft(
    TransactionProvider tx,
    TransactionDraft draft,
  ) async {
    final photo = draft.receiptPath;
    final receipt = photo == null ? null : await ReceiptStorage.save(photo);
    await tx.create(
      type: draft.type,
      amount: draft.amount,
      receipt: receipt,
      title: draft.note.isEmpty ? draft.category.label : draft.note,
      category: draft.category.label,
      time: draft.timestamp,
      note: draft.note,
      wallet: draft.wallet,
      toAccountId: draft.toAccountId,
      toAmount: draft.toAmount,
      party: draft.party,
      baseAmount: draft.baseAmount,
    );
    if (!mounted) return;
    final money = tx.currencyOfName(draft.wallet).format(draft.amount);
    _showSaved(
      photo != null && receipt == null
          ? 'Tersimpan, tetapi foto nota gagal disimpan'
          : '${draft.category.label} $money tersimpan',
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
    final money = tx.currencyOfName(item.wallet).format(item.amount);
    _showSaved(
      '${item.title} • $money tersimpan',
      onEdit: () => _openDetail(item),
    );
  }

  void _showSaved(
    String message, {
    VoidCallback? onEdit,
    String actionLabel = 'Edit',
  }) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(message),
          action: onEdit == null
              ? null
              : SnackBarAction(label: actionLabel, onPressed: onEdit),
        ),
      );
  }

  void _openDetail(TransactionItem item) {
    final tx = TransactionScope.read(context);
    showTransactionDetailSheet(
      context,
      item: item,
      onSave: tx.update,
      onDelete: () {
        tx.remove(item.id);
        _showSaved(
          'Catatan "${item.title}" dihapus',
          actionLabel: 'Urungkan',
          onEdit: () => tx.restore(item),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final tx = TransactionScope.of(context);
    final items = [...tx.items]..sort((a, b) => b.time.compareTo(a.time));

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        extendBody: true,
        resizeToAvoidBottomInset: false,
        body: SafeArea(
          bottom: false,
          child: FadeTransition(
            opacity: _opacity,
            child: IndexedStack(
              index: _index,
              children: [
                HomeTab(
                  userName: _nameFromEmail,
                  summary: _summarize(items, tx.accounts, tx.budget),
                  transactions: items.take(3).toList(),
                  suggestions: tx.suggestionsFor(TransactionType.expense),
                  onQuickAdd: (s) => _quickAdd(tx, s),
                  onTransactionPressed: _openDetail,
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
                        onBudgetTargetPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const BudgetScreen(),
                          ),
                        ),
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
