import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/models/transaction_model.dart';
import '../../../features/home/screens/home_tab.dart';
import '../../../shared/widgets/nav_bottom.dart';
import '../../../features/transaction/widgets/add_transaction_sheet.dart';
import '../../../features/profile/screens/profile_screen.dart';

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
  static const _dummyRingkasan = RingkasanKeuangan(
    periodeLabel: 'Des 2026',
    totalSaldo: 4250000,
    totalPemasukan: 6800000,
    totalPengeluaran: 2550000,
    batasAnggaran: 4000000,
    anggaranTerpakai: 2550000,
  );

  static final _dummyTransaksi = <TransaksiItem>[
    TransaksiItem(
      id: 'tx-1',
      judul: 'Makan Siang',
      kategori: 'Makanan',
      ikon: Icons.ramen_dining_outlined,
      nominal: 35000,
      jenis: JenisTransaksi.pengeluaran,
      waktu: DateTime(2026, 12, 11, 14, 8),
    ),
    TransaksiItem(
      id: 'tx-2',
      judul: 'Bensin Motor',
      kategori: 'Transport',
      ikon: Icons.directions_car_outlined,
      nominal: 25000,
      jenis: JenisTransaksi.pengeluaran,
      waktu: DateTime(2026, 12, 11, 9, 15),
    ),
    TransaksiItem(
      id: 'tx-3',
      judul: 'Belanja Bulanan',
      kategori: 'Belanja',
      ikon: Icons.shopping_bag_outlined,
      nominal: 420000,
      jenis: JenisTransaksi.pengeluaran,
      waktu: DateTime(2026, 11, 28, 16, 45),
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

  String get _namaDariEmail {
    final bagian = widget.email.split('@').first.trim();
    if (bagian.isEmpty) return 'Budi';
    final kataPertama = bagian.split(RegExp(r'[._-]')).first;
    return kataPertama[0].toUpperCase() + kataPertama.substring(1);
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
    showAddTransactionSheet(
      context,
      onScanReceiptPressed: _scanReceipt,
      onSave: (draft) {
        final type = draft.type == TransactionType.expense
            ? 'Pengeluaran'
            : 'Pemasukan';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '$type Rp ${formatThousands(draft.amount)} • ${draft.category.label} tersimpan',
            ),
          ),
        );
      },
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
                BerandaTab(
                  namaPengguna: _namaDariEmail,
                  ringkasan: _dummyRingkasan,
                  daftarTransaksi: _dummyTransaksi,
                  onSeeAllPressed: () => _selectTab(1),
                ),
                _visited.contains(1)
                    ? _PlaceholderPage(title: _tabs[1].label)
                    : const SizedBox.shrink(),
                _visited.contains(2)
                    ? _PlaceholderPage(title: _tabs[2].label)
                    : const SizedBox.shrink(),
                _visited.contains(3)
                    ? ProfileScreen(
                        email: widget.email,
                        namaPengguna: _namaDariEmail,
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

class _PlaceholderPage extends StatelessWidget {
  final String title;

  const _PlaceholderPage({required this.title});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bottom = MediaQuery.paddingOf(context).bottom + 16;

    return ListView(
      padding: EdgeInsets.fromLTRB(24, 24, 24, bottom),
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 28,
            height: 1.15,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.7,
            color: cs.onSurface,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Halaman $title akan dibuat di sini.',
          style: TextStyle(fontSize: 14.5, color: cs.onSurfaceVariant),
        ),
      ],
    );
  }
}
