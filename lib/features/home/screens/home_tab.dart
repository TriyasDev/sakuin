import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/models/transaction_model.dart';
import '../../../core/theme/app_theme.dart';

class BerandaTab extends StatefulWidget {
  final String namaPengguna;
  final RingkasanKeuangan ringkasan;
  final List<TransaksiItem> daftarTransaksi;
  final VoidCallback onSeeAllPressed;
  final VoidCallback? onPeriodPressed;
  final VoidCallback? onNotificationPressed;

  const BerandaTab({
    super.key,
    required this.namaPengguna,
    required this.ringkasan,
    required this.daftarTransaksi,
    required this.onSeeAllPressed,
    this.onPeriodPressed,
    this.onNotificationPressed,
  });

  @override
  State<BerandaTab> createState() => _BerandaTabState();
}

class _BerandaTabState extends State<BerandaTab> with WidgetsBindingObserver {
  // Standar privasi Apple Wallet: saldo disamarkan secara default & otomatis
  // terkunci kembali saat aplikasi masuk ke latar belakang (background).
  bool _saldoTersembunyi = true;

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
      if (!_saldoTersembunyi && mounted) {
        setState(() => _saldoTersembunyi = true);
      }
    }
  }

  void _toggleVisibilitasSaldo() {
    HapticFeedback.selectionClick();
    setState(() => _saldoTersembunyi = !_saldoTersembunyi);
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
                  _HeaderBeranda(
                    namaPengguna: widget.namaPengguna,
                    periodeLabel: widget.ringkasan.periodeLabel,
                    onPeriodPressed: widget.onPeriodPressed,
                    onNotificationPressed: widget.onNotificationPressed,
                  ),
                  const SizedBox(height: 18),
                  _KartuRingkasanSaldo(
                    ringkasan: widget.ringkasan,
                    tersembunyi: _saldoTersembunyi,
                    onToggleSembunyi: _toggleVisibilitasSaldo,
                  ),
                  const SizedBox(height: 14),
                  _KartuAnggaranBulanan(
                    ringkasan: widget.ringkasan,
                    tersembunyi: _saldoTersembunyi,
                  ),
                  const SizedBox(height: 14),
                  _KartuTransaksiTerbaru(
                    transaksi: widget.daftarTransaksi,
                    tersembunyi: _saldoTersembunyi,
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
class _HeaderBeranda extends StatelessWidget {
  final String namaPengguna;
  final String periodeLabel;
  final VoidCallback? onPeriodPressed;
  final VoidCallback? onNotificationPressed;

  const _HeaderBeranda({
    required this.namaPengguna,
    required this.periodeLabel,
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
                  'Halo, $namaPengguna!',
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
                    periodeLabel,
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
class _KartuRingkasanSaldo extends StatelessWidget {
  final RingkasanKeuangan ringkasan;
  final bool tersembunyi;
  final VoidCallback onToggleSembunyi;

  const _KartuRingkasanSaldo({
    required this.ringkasan,
    required this.tersembunyi,
    required this.onToggleSembunyi,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final gelap = Theme.of(context).brightness == Brightness.dark;

    // Warna hijau semantik adaptif terhadap mode terang/gelap
    final warnaPositif = gelap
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
                  switchInCurve: kurvaApple,
                  switchOutCurve: kurvaApple,
                  layoutBuilder: (currentChild, previousChildren) => Stack(
                    alignment: Alignment.centerLeft,
                    children: [
                      ...previousChildren,
                      if (currentChild != null) currentChild,
                    ],
                  ),
                  child: FittedBox(
                    key: ValueKey(tersembunyi),
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      tersembunyi
                          ? 'Rp •••••••'
                          : formatRupiah(ringkasan.totalSaldo),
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
                label: tersembunyi ? 'Tampilkan saldo' : 'Sembunyikan saldo',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onToggleSembunyi,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      tersembunyi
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
                child: _KotakArusKas(
                  label: 'Pemasukan',
                  nominal: tersembunyi
                      ? 'Rp •••••'
                      : formatRupiah(ringkasan.totalPemasukan),
                  ikon: Icons.arrow_upward_rounded,
                  warnaAksen: warnaPositif,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _KotakArusKas(
                  label: 'Pengeluaran',
                  nominal: tersembunyi
                      ? 'Rp •••••'
                      : formatRupiah(ringkasan.totalPengeluaran),
                  ikon: Icons.arrow_downward_rounded,
                  warnaAksen: cs.error,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _KotakArusKas extends StatelessWidget {
  final String label;
  final String nominal;
  final IconData ikon;
  final Color warnaAksen;

  const _KotakArusKas({
    required this.label,
    required this.nominal,
    required this.ikon,
    required this.warnaAksen,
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
                  color: warnaAksen.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(ikon, size: 13, color: warnaAksen),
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
              nominal,
              maxLines: 1,
              style: tt.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
                color: warnaAksen,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 3. Kartu Indikator Anggaran (Anggaran Bulan Ini).
class _KartuAnggaranBulanan extends StatelessWidget {
  final RingkasanKeuangan ringkasan;
  final bool tersembunyi;

  const _KartuAnggaranBulanan({
    required this.ringkasan,
    required this.tersembunyi,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final melewatiBatas = ringkasan.anggaranTerpakai > ringkasan.batasAnggaran;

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
                      text: tersembunyi
                          ? 'Rp •••••'
                          : formatRupiah(ringkasan.sisaAnggaran),
                      style: tt.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: melewatiBatas ? cs.error : cs.onSurface,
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
              value: ringkasan.rasioAnggaran,
              minHeight: 8,
              backgroundColor: cs.surfaceContainerLow,
              valueColor: AlwaysStoppedAnimation<Color>(
                melewatiBatas ? cs.error : cs.primary,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            tersembunyi
                ? 'Terpakai ${ringkasan.persenTerpakai}% • Batas Rp •••••'
                : 'Terpakai ${ringkasan.persenTerpakai}% • Batas ${formatRupiah(ringkasan.batasAnggaran)}',
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// 4. Kartu Transaksi Terbaru (Grouped List di dalam Card).
class _KartuTransaksiTerbaru extends StatelessWidget {
  final List<TransaksiItem> transaksi;
  final bool tersembunyi;
  final VoidCallback onSeeAllPressed;

  const _KartuTransaksiTerbaru({
    required this.transaksi,
    required this.tersembunyi,
    required this.onSeeAllPressed,
  });

  static const _namaBulanSingkat = [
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

  static const _namaBulanPenuh = [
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

  String _formatWaktu(DateTime dt, String kategori) {
    final tgl = dt.day.toString().padLeft(2, '0');
    final bln = _namaBulanSingkat[dt.month - 1];
    final jam = dt.hour.toString().padLeft(2, '0');
    final mnt = dt.minute.toString().padLeft(2, '0');
    return '$tgl $bln • $jam:$mnt • $kategori';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final sekarang = DateTime.now();

    final Map<String, List<TransaksiItem>> kelompok = {};
    for (final item in transaksi) {
      final adalahBulanIni =
          item.waktu.year == sekarang.year &&
          item.waktu.month == sekarang.month;
      final labelGrup = adalahBulanIni
          ? 'Bulan Ini'
          : '${_namaBulanPenuh[item.waktu.month - 1]} ${item.waktu.year}';
      kelompok.putIfAbsent(labelGrup, () => []).add(item);
    }

    final entriGrup = kelompok.entries.toList();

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
          if (entriGrup.isEmpty)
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
            for (var i = 0; i < entriGrup.length; i++) ...[
              if (i > 0) ...[
                const SizedBox(height: 14),
                Divider(color: cs.outlineVariant.withValues(alpha: 0.6)),
                const SizedBox(height: 14),
              ],
              Text(
                entriGrup[i].key,
                style: tt.labelMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                  color: cs.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              for (var j = 0; j < entriGrup[i].value.length; j++) ...[
                if (j > 0) const SizedBox(height: 14),
                _BarisTransaksi(
                  item: entriGrup[i].value[j],
                  subTeks: _formatWaktu(
                    entriGrup[i].value[j].waktu,
                    entriGrup[i].value[j].kategori,
                  ),
                  tersembunyi: tersembunyi,
                ),
              ],
            ],
        ],
      ),
    );
  }
}

class _BarisTransaksi extends StatelessWidget {
  final TransaksiItem item;
  final String subTeks;
  final bool tersembunyi;

  const _BarisTransaksi({
    required this.item,
    required this.subTeks,
    required this.tersembunyi,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final gelap = Theme.of(context).brightness == Brightness.dark;
    final adalahPemasukan = item.jenis == JenisTransaksi.pemasukan;

    final warnaPemasukan = gelap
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
          child: Icon(item.ikon, size: 20, color: cs.primary),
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
              const SizedBox(height: 2),
              Text(
                subTeks,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Text(
          tersembunyi
              ? 'Rp •••••'
              : formatRupiah(
                  item.nominal,
                  denganTanda: true,
                  positif: adalahPemasukan,
                ),
          style: tt.bodyMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: adalahPemasukan ? warnaPemasukan : cs.onSurface,
          ),
        ),
      ],
    );
  }
}
