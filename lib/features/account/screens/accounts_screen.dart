import 'package:material_ui/material_ui.dart';

import '../../transaction/providers/transaction_scope.dart';
import '../widgets/account_form.dart';
import '../widgets/account_strip.dart';

/// Daftar semua akun, termasuk yang diarsipkan.
class AccountsScreen extends StatelessWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tx = TransactionScope.of(context);
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Akun')),
      body: SafeArea(
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
          itemCount: tx.allAccounts.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final a = tx.allAccounts[i];
            return ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: cs.outlineVariant),
              ),
              leading: AccountAvatar(account: a),
              title: Text(a.name),
              subtitle: Text(
                a.archived ? 'Diarsipkan' : a.currency.format(tx.balanceOf(a)),
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => showAccountForm(context, account: a),
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showAccountForm(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah akun'),
      ),
    );
  }
}
