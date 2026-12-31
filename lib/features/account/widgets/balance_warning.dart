import 'package:material_ui/material_ui.dart';

import '../../../shared/models/account_model.dart';
import '../../../shared/models/transaction_model.dart';
import '../../transaction/providers/transaction_scope.dart';

/// Peringatan (tidak memblokir) jika saldo akun akan menjadi minus.
class BalanceWarning extends StatelessWidget {
  final Account? account;
  final TransactionType type;
  final TextEditingController amount;
  final String? editingId; // transaksi yang sedang diedit

  const BalanceWarning({
    super.key,
    required this.account,
    required this.type,
    required this.amount,
    this.editingId,
  });

  @override
  Widget build(BuildContext context) {
    final current = account;
    final items = TransactionScope.of(context).items;

    return ListenableBuilder(
      listenable: amount,
      builder: (context, _) {
        if (current == null || type == TransactionType.income) {
          return const SizedBox.shrink();
        }
        final value = current.currency.parse(amount.text);
        final others = [
          for (final t in items)
            if (t.id != editingId) t,
        ];
        if (value <= 0 || current.balance(others) - value >= 0) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsets.only(top: 6, left: 14),
          child: Text(
            'Saldo ${current.name} akan minus',
            style: TextStyle(
              fontSize: 12.5,
              color: Theme.of(context).colorScheme.error,
            ),
          ),
        );
      },
    );
  }
}
