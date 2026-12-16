import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/models/transaction_model.dart';
import '../../transaction/widgets/transaction_detail_sheet.dart';
import '../widgets/history_filter_bar.dart';
import '../widgets/history_header.dart';
import '../widgets/history_item_card.dart';

class HistoryScreen extends StatefulWidget {
  final List<TransaksiItem>? initialTransactions;

  const HistoryScreen({super.key, this.initialTransactions});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen>
    with WidgetsBindingObserver {
  bool _nominalTersembunyi = true;
  bool _modeCari = false;
  final _cariC = TextEditingController();
  String _kataKunci = '';

  DateTime _bulanTerpilih = DateTime(2026, 12);
  DateTimeRange? _rentangKustom;

  JenisTransaksi? _filterJenis;
  String _filterDompet = 'Semua';
  String _filterKategori = 'Semua';
  UrutanRiwayat _urutan = UrutanRiwayat.terbaru;

  late List<TransaksiItem> _semuaTransaksi;

  static const _daftarDompet = ['Semua', 'BCA', 'GoPay', 'Tunai', 'Mandiri'];
  static const _daftarKategori = [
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
    _semuaTransaksi = List<TransaksiItem>.from(
      widget.initialTransactions ?? _dummyData(),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cariC.clear();
    _cariC.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      if (!_nominalTersembunyi && mounted) {
        setState(() => _nominalTersembunyi = true);
      }
    }
  }

  static List<TransaksiItem> _dummyData() => [
    TransaksiItem(
      id: 'tx-101',
      judul: 'Makan Siang Nasi Padang',
      catatan: 'Warung Padang Sederhana dekat kantor',
      kategori: 'Makanan',
      dompet: 'GoPay',
      ikon: Icons.restaurant_rounded,
      nominal: 35000,
      jenis: JenisTransaksi.pengeluaran,
      waktu: DateTime(2026, 12, 11, 14, 8),
    ),
    TransaksiItem(
      id: 'tx-102',
      judul: 'Bensin Motor Pertamax',
      catatan: 'SPBU Dago',
      kategori: 'Transport',
      dompet: 'Tunai',
      ikon: Icons.directions_car_rounded,
      nominal: 25000,
      jenis: JenisTransaksi.pengeluaran,
      waktu: DateTime(2026, 12, 11, 9, 15),
    ),
    TransaksiItem(
      id: 'tx-103',
      judul: 'Pindah Saldo ke GoPay',
      catatan: 'Top up saldo harian',
      kategori: 'Transfer',
      dompet: 'BCA',
      ikon: Icons.swap_horiz_rounded,
      nominal: 300000,
      jenis: JenisTransaksi.transfer,
      waktu: DateTime(2026, 12, 10, 19, 30),
    ),
    TransaksiItem(
      id: 'tx-104',
      judul: 'Honor Desain UI Mobile',
      catatan: 'Termin kedua proyek klien',
      kategori: 'Freelance',
      dompet: 'BCA',
      ikon: Icons.laptop_mac_rounded,
      nominal: 1500000,
      jenis: JenisTransaksi.pemasukan,
      waktu: DateTime(2026, 12, 8, 11, 20),
    ),
    TransaksiItem(
      id: 'tx-105',
      judul: 'Tagihan Internet & Listrik',
      catatan: 'Pembayaran rutin bulanan',
      kategori: 'Tagihan',
      dompet: 'BCA',
      ikon: Icons.receipt_long_outlined,
      nominal: 485000,
      jenis: JenisTransaksi.pengeluaran,
      waktu: DateTime(2026, 12, 5, 8, 45),
    ),
    TransaksiItem(
      id: 'tx-106',
      judul: 'Gaji Bulanan',
      catatan: 'Gaji pokok Desember',
      kategori: 'Gaji',
      dompet: 'BCA',
      ikon: Icons.work_outline_rounded,
      nominal: 6800000,
      jenis: JenisTransaksi.pemasukan,
      waktu: DateTime(2026, 12, 1, 9, 0),
    ),
    TransaksiItem(
      id: 'tx-107',
      judul: 'Belanja Kebutuhan Rumah',
      catatan: 'Supermarket akhir bulan',
      kategori: 'Belanja',
      dompet: 'Mandiri',
      ikon: Icons.shopping_bag_outlined,
      nominal: 420000,
      jenis: JenisTransaksi.pengeluaran,
      waktu: DateTime(2026, 11, 28, 16, 45),
    ),
  ];

  List<TransaksiItem> get _transaksiTersaring {
    final q = _kataKunci.trim().toLowerCase();

    final hasil = _semuaTransaksi.where((item) {
      if (_rentangKustom != null) {
        final awal = DateTime(
          _rentangKustom!.start.year,
          _rentangKustom!.start.month,
          _rentangKustom!.start.day,
        );
        final akhir = DateTime(
          _rentangKustom!.end.year,
          _rentangKustom!.end.month,
          _rentangKustom!.end.day,
          23,
          59,
          59,
        );
        if (item.waktu.isBefore(awal) || item.waktu.isAfter(akhir)) {
          return false;
        }
      } else if (item.waktu.year != _bulanTerpilih.year ||
          item.waktu.month != _bulanTerpilih.month) {
        return false;
      }

      if (_filterJenis != null && item.jenis != _filterJenis) return false;
      if (_filterDompet != 'Semua' && item.dompet != _filterDompet) {
        return false;
      }
      if (_filterKategori != 'Semua' && item.kategori != _filterKategori) {
        return false;
      }

      if (q.isNotEmpty) {
        return item.judul.toLowerCase().contains(q) ||
            item.catatan.toLowerCase().contains(q) ||
            item.kategori.toLowerCase().contains(q) ||
            item.dompet.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    hasil.sort(
      (a, b) => switch (_urutan) {
        UrutanRiwayat.terbaru => b.waktu.compareTo(a.waktu),
        UrutanRiwayat.terlama => a.waktu.compareTo(b.waktu),
        UrutanRiwayat.nominalTerbesar => b.nominal.compareTo(a.nominal),
        UrutanRiwayat.nominalTerkecil => a.nominal.compareTo(b.nominal),
      },
    );

    return hasil;
  }

  List<MapEntry<DateTime, List<TransaksiItem>>> _kelompokkanTanggal(
    List<TransaksiItem> list,
  ) {
    final map = <DateTime, List<TransaksiItem>>{};
    for (final item in list) {
      final tgl = DateTime(item.waktu.year, item.waktu.month, item.waktu.day);
      map.putIfAbsent(tgl, () => []).add(item);
    }
    return map.entries.toList();
  }

  Future<void> _pilihRentangTanggal() async {
    HapticFeedback.selectionClick();
    final now = DateTime.now();
    final hasil = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialDateRange: _rentangKustom,
      helpText: 'Pilih Rentang Tanggal',
      saveText: 'Terapkan',
    );
    if (hasil != null && mounted) setState(() => _rentangKustom = hasil);
  }

  void _duplikat(TransaksiItem item) {
    HapticFeedback.lightImpact();
    final salinan = item.copyWith(
      id: 'tx-${DateTime.now().microsecondsSinceEpoch}',
      waktu: DateTime.now(),
    );
    setState(() => _semuaTransaksi.insert(0, salinan));
    _snack('Catatan "${item.judul}" diduplikat.');
  }

  void _hapus(TransaksiItem item) {
    HapticFeedback.mediumImpact();
    final idx = _semuaTransaksi.indexWhere((e) => e.id == item.id);
    if (idx == -1) return;
    setState(() => _semuaTransaksi.removeAt(idx));

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Catatan "${item.judul}" dihapus.'),
          action: SnackBarAction(
            label: 'Urungkan',
            onPressed: () {
              if (mounted) setState(() => _semuaTransaksi.insert(idx, item));
            },
          ),
        ),
      );
  }

  void _bukaSort() {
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
        final opsi = [
          (UrutanRiwayat.terbaru, 'Terbaru', Icons.schedule_rounded),
          (UrutanRiwayat.terlama, 'Terlama', Icons.history_rounded),
          (
            UrutanRiwayat.nominalTerbesar,
            'Nominal Terbesar',
            Icons.arrow_upward_rounded,
          ),
          (
            UrutanRiwayat.nominalTerkecil,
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
              for (final (nilai, label, ikon) in opsi)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  leading: Icon(
                    ikon,
                    size: 20,
                    color: _urutan == nilai ? cs.primary : cs.onSurfaceVariant,
                  ),
                  title: Text(label),
                  trailing: _urutan == nilai
                      ? Icon(Icons.check_rounded, color: cs.primary)
                      : null,
                  onTap: () {
                    setState(() => _urutan = nilai);
                    Navigator.of(ctx).pop();
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  void _bukaExport(int jumlah) {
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
              'Ekspor Riwayat ($jumlah Transaksi)',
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
                _snack('Berkas CSV ($jumlah transaksi) siap diunduh.');
              },
            ),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              leading: const Icon(Icons.picture_as_pdf_outlined),
              title: const Text('Ekspor ke PDF'),
              subtitle: const Text('Laporan ringkas siap cetak'),
              onTap: () {
                Navigator.of(ctx).pop();
                _snack('Laporan PDF ($jumlah transaksi) siap diunduh.');
              },
            ),
          ],
        ),
      ),
    );
  }

  void _snack(String teks) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(behavior: SnackBarBehavior.floating, content: Text(teks)),
      );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final dalamTabShell = Scaffold.maybeOf(context) != null;
    final bottomPad =
        MediaQuery.paddingOf(context).bottom + (dalamTabShell ? 112 : 28);

    final daftar = _transaksiTersaring;
    final totalMasuk = daftar
        .where((e) => e.jenis == JenisTransaksi.pemasukan)
        .fold(0, (s, e) => s + e.nominal);
    final totalKeluar = daftar
        .where((e) => e.jenis == JenisTransaksi.pengeluaran)
        .fold(0, (s, e) => s + e.nominal);
    final grupTanggal = _kelompokkanTanggal(daftar);

    final konten = LayoutBuilder(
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
                      tampilkanTombolKembali:
                          !dalamTabShell && Navigator.canPop(context),
                      modeCari: _modeCari,
                      cariController: _cariC,
                      nominalTersembunyi: _nominalTersembunyi,
                      adaSortAktif: _urutan != UrutanRiwayat.terbaru,
                      onTogglePrivasi: () {
                        HapticFeedback.selectionClick();
                        setState(
                          () => _nominalTersembunyi = !_nominalTersembunyi,
                        );
                      },
                      onToggleCari: () {
                        HapticFeedback.selectionClick();
                        setState(() {
                          _modeCari = !_modeCari;
                          if (!_modeCari) {
                            _cariC.clear();
                            _kataKunci = '';
                          }
                        });
                      },
                      onCariChanged: (v) => setState(() => _kataKunci = v),
                      onSortPressed: _bukaSort,
                      onExportPressed: () => _bukaExport(daftar.length),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(padH, 0, padH, 14),
                  sliver: SliverToBoxAdapter(
                    child: HistoryFilterSection(
                      bulanTerpilih: _bulanTerpilih,
                      rentangKustom: _rentangKustom,
                      onBulanSebelumnya: () {
                        HapticFeedback.selectionClick();
                        setState(() {
                          _rentangKustom = null;
                          _bulanTerpilih = DateTime(
                            _bulanTerpilih.year,
                            _bulanTerpilih.month - 1,
                          );
                        });
                      },
                      onBulanBerikutnya: () {
                        HapticFeedback.selectionClick();
                        setState(() {
                          _rentangKustom = null;
                          _bulanTerpilih = DateTime(
                            _bulanTerpilih.year,
                            _bulanTerpilih.month + 1,
                          );
                        });
                      },
                      onCustomRangePressed: _pilihRentangTanggal,
                      onResetRange: () => setState(() => _rentangKustom = null),
                      filterJenis: _filterJenis,
                      filterDompet: _filterDompet,
                      filterKategori: _filterKategori,
                      daftarDompet: _daftarDompet,
                      daftarKategori: _daftarKategori,
                      onJenisChanged: (j) {
                        HapticFeedback.selectionClick();
                        setState(() => _filterJenis = j);
                      },
                      onDompetChanged: (d) {
                        HapticFeedback.selectionClick();
                        setState(() => _filterDompet = d);
                      },
                      onKategoriChanged: (k) {
                        HapticFeedback.selectionClick();
                        setState(() => _filterKategori = k);
                      },
                      totalMasuk: totalMasuk,
                      totalKeluar: totalKeluar,
                      nominalTersembunyi: _nominalTersembunyi,
                    ),
                  ),
                ),
                if (grupTanggal.isEmpty)
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(padH, 12, padH, bottomPad),
                    sliver: SliverToBoxAdapter(
                      child: HistoryEmptyState(
                        adaFilterAktif:
                            _filterJenis != null ||
                            _filterDompet != 'Semua' ||
                            _filterKategori != 'Semua' ||
                            _kataKunci.isNotEmpty ||
                            _rentangKustom != null,
                        onResetPressed: () {
                          HapticFeedback.selectionClick();
                          setState(() {
                            _filterJenis = null;
                            _filterDompet = 'Semua';
                            _filterKategori = 'Semua';
                            _kataKunci = '';
                            _cariC.clear();
                            _modeCari = false;
                            _rentangKustom = null;
                          });
                        },
                      ),
                    ),
                  )
                else ...[
                  for (final grup in grupTanggal) ...[
                    SliverPersistentHeader(
                      pinned: true,
                      delegate: StickyHeaderTanggalDelegate(
                        tanggal: grup.key,
                        transaksiHarian: grup.value,
                        padHorizontal: padH,
                        tersembunyi: _nominalTersembunyi,
                        warnaLatar: cs.surface,
                      ),
                    ),
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(padH, 4, padH, 12),
                      sliver: SliverList.separated(
                        itemCount: grup.value.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (_, index) {
                          final item = grup.value[index];
                          return HistoryItemCard(
                            item: item,
                            tersembunyi: _nominalTersembunyi,
                            onTap: () => showTransactionDetailSheet(
                              context,
                              item: item,
                              onSimpan: (baru) {
                                setState(() {
                                  final i = _semuaTransaksi.indexWhere(
                                    (e) => e.id == item.id,
                                  );
                                  if (i != -1) _semuaTransaksi[i] = baru;
                                });
                                _snack('Perubahan transaksi disimpan.');
                              },
                              onHapus: () => _hapus(item),
                            ),
                            onDuplikat: () => _duplikat(item),
                            onHapus: () => _hapus(item),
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

    if (dalamTabShell) return konten;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(body: SafeArea(bottom: false, child: konten)),
    );
  }
}
