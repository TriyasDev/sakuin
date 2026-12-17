import 'package:flutter/widgets.dart';

import 'transaction_provider.dart';

/// Membagikan [TransactionProvider] ke seluruh aplikasi tanpa package.
/// Dipasang sekali di atas MaterialApp (lihat main.dart).
class TransactionScope extends InheritedNotifier<TransactionProvider> {
  const TransactionScope({
    super.key,
    required TransactionProvider provider,
    required super.child,
  }) : super(notifier: provider);

  /// Ikut membangun ulang widget saat data berubah (untuk daftar/tampilan).
  static TransactionProvider of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<TransactionScope>();
    assert(
      scope != null,
      'TransactionScope tidak ditemukan di atas widget ini',
    );
    return scope!.notifier!;
  }

  /// Tidak ikut membangun ulang (untuk memanggil aksi seperti tambah/hapus).
  static TransactionProvider read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<TransactionScope>();
    assert(
      scope != null,
      'TransactionScope tidak ditemukan di atas widget ini',
    );
    return scope!.notifier!;
  }
}
