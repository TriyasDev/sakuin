import 'package:material_ui/material_ui.dart';

import '../../../shared/models/transaction_model.dart';

class HistoryFilterSection extends StatelessWidget {
  final DateTime bulanTerpilih;
  final DateTimeRange? rentangKustom;
  final VoidCallback onBulanSebelumnya;
  final VoidCallback onBulanBerikutnya;
  final VoidCallback onCustomRangePressed;
  final VoidCallback onResetRange;

  final JenisTransaksi? filterJenis;
  final String filterDompet;
  final String filterKategori;
  final List<String> daftarDompet;
  final List<String> daftarKategori;
  final ValueChanged<JenisTransaksi?> onJenisChanged;
  final ValueChanged<String> onDompetChanged;
  final ValueChanged<String> onKategoriChanged;

  final int totalMasuk;
  final int totalKeluar;
  final bool nominalTersembunyi;

  const HistoryFilterSection({
    super.key,
    required this.bulanTerpilih,
    required this.rentangKustom,
    required this.onBulanSebelumnya,
    required this.onBulanBerikutnya,
    required this.onCustomRangePressed,
    required this.onResetRange,
    required this.filterJenis,
    required this.filterDompet,
    required this.filterKategori,
    required this.daftarDompet,
    required this.daftarKategori,
    required this.onJenisChanged,
    required this.onDompetChanged,
    required this.onKategoriChanged,
    required this.totalMasuk,
    required this.totalKeluar,
    required this.nominalTersembunyi,
  });

  static const _bulanSingkat = [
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

  static const _bulanPenuh = [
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
    final labelPeriode = rentangKustom != null
        ? '${rentangKustom!.start.day} ${_bulanSingkat[rentangKustom!.start.month - 1]} – '
              '${rentangKustom!.end.day} ${_bulanSingkat[rentangKustom!.end.month - 1]}'
        : '${_bulanPenuh[bulanTerpilih.month - 1]} ${bulanTerpilih.year}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PeriodeRow(
          labelPeriode: labelPeriode,
          adaRentangKustom: rentangKustom != null,
          onPrev: onBulanSebelumnya,
          onNext: onBulanBerikutnya,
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
                aktif: filterJenis == null,
                onTap: () => onJenisChanged(null),
              ),
              const SizedBox(width: 6),
              _FilterPill(
                label: 'Keluar',
                aktif: filterJenis == JenisTransaksi.pengeluaran,
                onTap: () => onJenisChanged(JenisTransaksi.pengeluaran),
              ),
              const SizedBox(width: 6),
              _FilterPill(
                label: 'Masuk',
                aktif: filterJenis == JenisTransaksi.pemasukan,
                onTap: () => onJenisChanged(JenisTransaksi.pemasukan),
              ),
              const SizedBox(width: 6),
              _FilterPill(
                label: 'Transfer',
                aktif: filterJenis == JenisTransaksi.transfer,
                onTap: () => onJenisChanged(JenisTransaksi.transfer),
              ),
              const SizedBox(width: 6),
              _DropdownPill(
                ikon: Icons.account_balance_wallet_outlined,
                label: filterDompet == 'Semua' ? 'Dompet' : filterDompet,
                aktif: filterDompet != 'Semua',
                pilihan: daftarDompet,
                terpilih: filterDompet,
                onSelected: onDompetChanged,
              ),
              const SizedBox(width: 6),
              _DropdownPill(
                ikon: Icons.sell_outlined,
                label: filterKategori == 'Semua' ? 'Kategori' : filterKategori,
                aktif: filterKategori != 'Semua',
                pilihan: daftarKategori,
                terpilih: filterKategori,
                onSelected: onKategoriChanged,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _SummaryBar(
          totalMasuk: totalMasuk,
          totalKeluar: totalKeluar,
          tersembunyi: nominalTersembunyi,
        ),
      ],
    );
  }
}

class _PeriodeRow extends StatelessWidget {
  final String labelPeriode;
  final bool adaRentangKustom;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onRangeTap;
  final VoidCallback onRangeLongPress;

  const _PeriodeRow({
    required this.labelPeriode,
    required this.adaRentangKustom,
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
                    labelPeriode,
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
          color: adaRentangKustom
              ? cs.primary.withValues(alpha: 0.12)
              : cs.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: adaRentangKustom
                  ? cs.primary
                  : cs.outlineVariant.withValues(alpha: 0.7),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onRangeTap,
            onLongPress: adaRentangKustom ? onRangeLongPress : null,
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
                      color: adaRentangKustom
                          ? cs.primary
                          : cs.onSurfaceVariant,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Rentang',
                      style: tt.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: adaRentangKustom ? cs.primary : cs.onSurface,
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
  final bool aktif;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.aktif,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Material(
      color: aktif ? cs.primary : cs.surfaceContainerLow,
      shape: StadiumBorder(
        side: BorderSide(
          color: aktif ? cs.primary : cs.outlineVariant.withValues(alpha: 0.75),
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
              color: aktif ? cs.onPrimary : cs.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

class _DropdownPill extends StatelessWidget {
  final IconData ikon;
  final String label;
  final bool aktif;
  final List<String> pilihan;
  final String terpilih;
  final ValueChanged<String> onSelected;

  const _DropdownPill({
    required this.ikon,
    required this.label,
    required this.aktif,
    required this.pilihan,
    required this.terpilih,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return PopupMenuButton<String>(
      tooltip: 'Filter $label',
      initialValue: terpilih,
      color: cs.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.75)),
      ),
      onSelected: onSelected,
      itemBuilder: (_) => [
        for (final item in pilihan)
          PopupMenuItem<String>(
            value: item,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    item,
                    style: tt.bodyMedium?.copyWith(
                      fontWeight: item == terpilih
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: item == terpilih ? cs.primary : cs.onSurface,
                    ),
                  ),
                ),
                if (item == terpilih)
                  Icon(Icons.check_rounded, size: 18, color: cs.primary),
              ],
            ),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: aktif
              ? cs.primary.withValues(alpha: 0.12)
              : cs.surfaceContainerLow,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: aktif
                ? cs.primary
                : cs.outlineVariant.withValues(alpha: 0.75),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              ikon,
              size: 14,
              color: aktif ? cs.primary : cs.onSurfaceVariant,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: tt.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: aktif ? cs.primary : cs.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 2),
            Icon(
              Icons.arrow_drop_down_rounded,
              size: 16,
              color: aktif ? cs.primary : cs.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryBar extends StatelessWidget {
  final int totalMasuk;
  final int totalKeluar;
  final bool tersembunyi;

  const _SummaryBar({
    required this.totalMasuk,
    required this.totalKeluar,
    required this.tersembunyi,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final gelap = Theme.of(context).brightness == Brightness.dark;
    final warnaPositif = gelap
        ? const Color(0xFF4ADE80)
        : const Color(0xFF15803D);

    final selisih = totalMasuk - totalKeluar;
    final warnaNet = selisih > 0
        ? warnaPositif
        : (selisih < 0 ? cs.error : cs.onSurface);

    Widget kolom(String judul, String nilai, Color warna) => Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Column(
          children: [
            Text(
              judul,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                nilai,
                maxLines: 1,
                style: tt.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                  color: warna,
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
          kolom(
            'Pemasukan',
            tersembunyi ? 'Rp •••••' : formatRupiahRingkas(totalMasuk),
            warnaPositif,
          ),
          Container(
            width: 1,
            height: 28,
            color: cs.outlineVariant.withValues(alpha: 0.7),
          ),
          kolom(
            'Pengeluaran',
            tersembunyi ? 'Rp •••••' : formatRupiahRingkas(totalKeluar),
            cs.error,
          ),
          Container(
            width: 1,
            height: 28,
            color: cs.outlineVariant.withValues(alpha: 0.7),
          ),
          kolom(
            'Selisih',
            tersembunyi
                ? 'Rp •••••'
                : '${selisih > 0 ? '+' : (selisih < 0 ? '-' : '')}${formatRupiahRingkas(selisih.abs())}',
            warnaNet,
          ),
        ],
      ),
    );
  }
}
