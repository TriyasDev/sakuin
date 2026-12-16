import 'package:material_ui/material_ui.dart';

import '../../../shared/models/transaction_model.dart';

const _namaBulanSingkat = [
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

const _namaHari = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

class StickyHeaderTanggalDelegate extends SliverPersistentHeaderDelegate {
  final DateTime tanggal;
  final List<TransaksiItem> transaksiHarian;
  final double padHorizontal;
  final bool tersembunyi;
  final Color warnaLatar;

  const StickyHeaderTanggalDelegate({
    required this.tanggal,
    required this.transaksiHarian,
    required this.padHorizontal,
    required this.tersembunyi,
    required this.warnaLatar,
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
    final gelap = Theme.of(context).brightness == Brightness.dark;
    final warnaPositif = gelap
        ? const Color(0xFF4ADE80)
        : const Color(0xFF15803D);

    int bersihHarian = 0;
    for (final tx in transaksiHarian) {
      if (tx.jenis == JenisTransaksi.pemasukan) bersihHarian += tx.nominal;
      if (tx.jenis == JenisTransaksi.pengeluaran) bersihHarian -= tx.nominal;
    }

    final tanda = bersihHarian > 0 ? '+' : (bersihHarian < 0 ? '-' : '');
    final teksBersih = tersembunyi
        ? 'Rp •••••'
        : '$tanda${formatRupiah(bersihHarian.abs())}';

    return Container(
      color: warnaLatar.withValues(alpha: 0.96),
      padding: EdgeInsets.symmetric(horizontal: padHorizontal),
      alignment: Alignment.center,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '${_namaHari[tanggal.weekday - 1]}, ${tanggal.day} ${_namaBulanSingkat[tanggal.month - 1]} ${tanggal.year}',
            style: tt.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: cs.onSurfaceVariant,
            ),
          ),
          Text(
            teksBersih,
            style: tt.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: bersihHarian > 0 ? warnaPositif : cs.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(covariant StickyHeaderTanggalDelegate oldDelegate) {
    return oldDelegate.tanggal != tanggal ||
        oldDelegate.tersembunyi != tersembunyi ||
        oldDelegate.warnaLatar != warnaLatar ||
        oldDelegate.transaksiHarian.length != transaksiHarian.length;
  }
}

class HistoryItemCard extends StatelessWidget {
  final TransaksiItem item;
  final bool tersembunyi;
  final VoidCallback onTap;
  final VoidCallback onDuplikat;
  final VoidCallback onHapus;

  const HistoryItemCard({
    super.key,
    required this.item,
    required this.tersembunyi,
    required this.onTap,
    required this.onDuplikat,
    required this.onHapus,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final gelap = Theme.of(context).brightness == Brightness.dark;
    final warnaPositif = gelap
        ? const Color(0xFF4ADE80)
        : const Color(0xFF15803D);

    final (prefix, warnaNominal, warnaIkon) = switch (item.jenis) {
      JenisTransaksi.pemasukan => ('+', warnaPositif, warnaPositif),
      JenisTransaksi.pengeluaran => ('-', cs.error, cs.primary),
      JenisTransaksi.transfer => ('', cs.primary, cs.onSurfaceVariant),
    };

    final jam = item.waktu.hour.toString().padLeft(2, '0');
    final menit = item.waktu.minute.toString().padLeft(2, '0');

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
          onDuplikat();
          return false;
        }
        return true;
      },
      onDismissed: (_) => onHapus(),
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
                  child: Icon(item.ikon, size: 20, color: warnaIkon),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.judul,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tt.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: cs.onSurface,
                        ),
                      ),
                      if (item.catatan.isNotEmpty) ...[
                        const SizedBox(height: 1),
                        Text(
                          item.catatan,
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
                              item.dompet,
                              style: tt.labelSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              '${item.kategori} • $jam:$menit',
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
                  tersembunyi
                      ? 'Rp •••••'
                      : '$prefix${formatRupiah(item.nominal)}',
                  style: tt.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: warnaNominal,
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
  final bool adaFilterAktif;
  final VoidCallback onResetPressed;

  const HistoryEmptyState({
    super.key,
    required this.adaFilterAktif,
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
              adaFilterAktif
                  ? Icons.search_off_rounded
                  : Icons.receipt_long_outlined,
              size: 26,
              color: cs.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            adaFilterAktif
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
            adaFilterAktif
                ? 'Coba ubah kata kunci pencarian, periode waktu, atau reset filter yang sedang aktif.'
                : 'Catat pemasukan, pengeluaran, atau transfer pertamamu lewat tombol + di bawah.',
            textAlign: TextAlign.center,
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
          if (adaFilterAktif) ...[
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
