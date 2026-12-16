import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../features/auth/screens/login_screen.dart';

class ProfileScreen extends StatefulWidget {
  final String? email;
  final String? namaPengguna;
  final String labelBadge;
  final String versiAplikasi;
  final VoidCallback? onEditProfilePressed;
  final VoidCallback? onLogoutPressed;
  final VoidCallback? onNotificationPressed;
  final VoidCallback? onCategoriesPressed;
  final VoidCallback? onBudgetTargetPressed;
  final VoidCallback? onImportExportPressed;
  final VoidCallback? onHelpPressed;

  const ProfileScreen({
    super.key,
    this.email,
    this.namaPengguna,
    this.labelBadge = 'Pengguna Personal',
    this.versiAplikasi = '1.2.0',
    this.onEditProfilePressed,
    this.onLogoutPressed,
    this.onNotificationPressed,
    this.onCategoriesPressed,
    this.onBudgetTargetPressed,
    this.onImportExportPressed,
    this.onHelpPressed,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // State lokal biometrik dikelola langsung di dalam ProfileScreen
  bool _biometricEnabled = false;

  String get _emailTampil {
    final e = widget.email?.trim() ?? '';
    return e.isEmpty ? 'budi@email.com' : e;
  }

  String get _namaTampil {
    final eksplisit = widget.namaPengguna?.trim() ?? '';
    if (eksplisit.isNotEmpty) return eksplisit;

    final bagian = _emailTampil.split('@').first.trim();
    if (bagian.isEmpty) return 'Budi';
    final kataPertama = bagian.split(RegExp(r'[._-]')).first;
    return kataPertama[0].toUpperCase() + kataPertama.substring(1);
  }

  void _handleLogout() {
    if (widget.onLogoutPressed != null) {
      widget.onLogoutPressed!();
      return;
    }
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  void _infoSementara(String fitur) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Halaman $fitur sedang disiapkan.'),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final dark = Theme.of(context).brightness == Brightness.dark;

    // Deteksi otomatis: apakah ProfileScreen dirender di dalam Scaffold (tab HomeScreen)
    // atau berdiri sendiri sebagai halaman penuh (Navigator.push).
    final dalamTabShell = Scaffold.maybeOf(context) != null;
    final bottomPadding =
        MediaQuery.paddingOf(context).bottom + (dalamTabShell ? 112 : 28);

    final kontenUtama = LayoutBuilder(
      builder: (context, constraints) {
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
                  _HeaderProfil(
                    tampilkanTombolKembali:
                        !dalamTabShell && Navigator.canPop(context),
                    onNotificationPressed:
                        widget.onNotificationPressed ??
                        () => _infoSementara('Notifikasi'),
                  ),
                  const SizedBox(height: 18),
                  _KartuAkun(
                    namaPengguna: _namaTampil,
                    email: _emailTampil,
                    labelBadge: widget.labelBadge,
                    onEditProfilePressed:
                        widget.onEditProfilePressed ??
                        () => _infoSementara('Edit Profil'),
                  ),
                  const SizedBox(height: 16),
                  _KartuGrupMenu(
                    judulGrup: 'Keuangan & Data',
                    items: [
                      _ItemMenuProfil(
                        ikon: Icons.sell_outlined,
                        judul: 'Kategori Transaksi',
                        subJudul: 'Kelola kategori pemasukan & pengeluaran',
                        onTap:
                            widget.onCategoriesPressed ??
                            () => _infoSementara('Kategori Transaksi'),
                      ),
                      _ItemMenuProfil(
                        ikon: Icons.track_changes_outlined,
                        judul: 'Target Anggaran',
                        subJudul: 'Atur batas pengeluaran bulanan',
                        onTap:
                            widget.onBudgetTargetPressed ??
                            () => _infoSementara('Target Anggaran'),
                      ),
                      _ItemMenuProfil(
                        ikon: Icons.description_outlined,
                        judul: 'Impor & Ekspor Data',
                        subJudul: 'Unggah CSV, PDF, TXT atau unduh laporan',
                        onTap:
                            widget.onImportExportPressed ??
                            () => _infoSementara('Impor & Ekspor Data'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ValueListenableBuilder<ThemeMode>(
                    valueListenable: pengaturMode,
                    builder: (context, modeSaatIni, _) {
                      return _KartuGrupMenu(
                        judulGrup: 'Preferensi & Aplikasi',
                        items: [
                          _ItemMenuProfil(
                            ikon: Icons.palette_outlined,
                            judul: 'Tema Tampilan',
                            subJudul: 'Pilih mode terang, gelap, atau sistem',
                            trailing: _DropdownModeTema(
                              themeMode: modeSaatIni,
                              onChanged: (modeBaru) {
                                pengaturMode.value = modeBaru;
                              },
                            ),
                          ),
                          _ItemMenuProfil(
                            ikon: Icons.fingerprint_rounded,
                            judul: 'Kunci Sidik Jari',
                            subJudul: 'Amankan data dengan biometrik',
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(
                                () => _biometricEnabled = !_biometricEnabled,
                              );
                            },
                            trailing: Switch.adaptive(
                              value: _biometricEnabled,
                              activeTrackColor: cs.primary,
                              onChanged: (nilai) {
                                HapticFeedback.selectionClick();
                                setState(() => _biometricEnabled = nilai);
                              },
                            ),
                          ),
                          _ItemMenuProfil(
                            ikon: Icons.help_outline_rounded,
                            judul: 'Tentang & Bantuan',
                            subJudul:
                                'Pusat bantuan dan versi aplikasi ${widget.versiAplikasi}',
                            onTap:
                                widget.onHelpPressed ??
                                () => _infoSementara('Tentang & Bantuan'),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 18),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        _handleLogout();
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: cs.error,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 10,
                        ),
                      ),
                      icon: Icon(
                        Icons.logout_rounded,
                        size: 20,
                        color: cs.error,
                      ),
                      label: Text(
                        'Keluar',
                        style: tt.labelLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: cs.error,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    // Jika berada di dalam tab HomeScreen, kembalikan langsung konten body-nya
    if (dalamTabShell) {
      return kontenUtama;
    }

    // Jika dibuka standalone (Navigator.push), bungkus dengan Scaffold sendiri
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(body: SafeArea(bottom: false, child: kontenUtama)),
    );
  }
}

// ───────────────────────── Bagian-bagian halaman ─────────────────────────

class _HeaderProfil extends StatelessWidget {
  final bool tampilkanTombolKembali;
  final VoidCallback onNotificationPressed;

  const _HeaderProfil({
    required this.tampilkanTombolKembali,
    required this.onNotificationPressed,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Row(
      children: [
        if (tampilkanTombolKembali)
          IconButton(
            tooltip: 'Kembali',
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back_rounded, size: 22),
            color: cs.onSurface,
            visualDensity: VisualDensity.compact,
          ),
        Expanded(
          child: Text(
            'Profil',
            style: TextStyle(
              fontSize: 24,
              height: 1.15,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
              color: cs.onSurface,
            ),
          ),
        ),
        IconButton(
          tooltip: 'Notifikasi',
          onPressed: onNotificationPressed,
          icon: const Icon(Icons.notifications_none_rounded, size: 22),
          color: cs.onSurfaceVariant,
          visualDensity: VisualDensity.compact,
        ),
      ],
    );
  }
}

class _KartuAkun extends StatelessWidget {
  final String namaPengguna;
  final String email;
  final String labelBadge;
  final VoidCallback onEditProfilePressed;

  const _KartuAkun({
    required this.namaPengguna,
    required this.email,
    required this.labelBadge,
    required this.onEditProfilePressed,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final inisial = namaPengguna.isEmpty ? '?' : namaPengguna[0].toUpperCase();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: cs.primary,
              shape: BoxShape.circle,
            ),
            child: Text(
              inisial,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: cs.onPrimary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  namaPengguna,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    labelBadge,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: cs.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Edit profil',
            onPressed: onEditProfilePressed,
            icon: const Icon(Icons.edit_outlined, size: 20),
            color: cs.onSurfaceVariant,
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}

/// Judul grup + kartu berisi daftar menu yang dipisah garis tipis.
class _KartuGrupMenu extends StatelessWidget {
  final String judulGrup;
  final List<_ItemMenuProfil> items;

  const _KartuGrupMenu({required this.judulGrup, required this.items});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
          child: Text(
            judulGrup,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: cs.onSurfaceVariant,
            ),
          ),
        ),
        Material(
          color: cs.surfaceContainerLow,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) const Divider(indent: 62, endIndent: 14),
                items[i],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ItemMenuProfil extends StatelessWidget {
  final IconData ikon;
  final String judul;
  final String subJudul;
  final VoidCallback? onTap;
  final Widget? trailing;

  const _ItemMenuProfil({
    required this.ikon,
    required this.judul,
    required this.subJudul,
    this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: cs.surface,
                shape: BoxShape.circle,
              ),
              child: Icon(ikon, size: 18, color: cs.onSurfaceVariant),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    judul,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: cs.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subJudul,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.3,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 8),
              trailing!,
            ] else if (onTap != null)
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: cs.onSurfaceVariant,
              ),
          ],
        ),
      ),
    );
  }
}

/// Pilihan Sistem / Terang / Gelap. Saat mode terang/gelap berubah,
/// efek lingkaran dimulai dari posisi dropdown ini.
class _DropdownModeTema extends StatelessWidget {
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onChanged;

  const _DropdownModeTema({required this.themeMode, required this.onChanged});

  static const _label = {
    ThemeMode.system: 'Sistem',
    ThemeMode.light: 'Terang',
    ThemeMode.dark: 'Gelap',
  };

  void _pilih(BuildContext context, ThemeMode? baru) {
    if (baru == null || baru == themeMode) return;
    final kotak = context.findRenderObject() as RenderBox?;
    final pengungkap = PengungkapTema.of(context);
    if (kotak != null && pengungkap != null) {
      pengungkap.gantiModeDenganLingkaran(
        modeBaru: baru,
        titikAsal: kotak.localToGlobal(kotak.size.center(Offset.zero)),
      );
    } else {
      onChanged(baru);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return DropdownButtonHideUnderline(
      child: DropdownButton<ThemeMode>(
        value: themeMode,
        isDense: true,
        borderRadius: BorderRadius.circular(12),
        dropdownColor: cs.surface,
        icon: Icon(
          Icons.keyboard_arrow_down_rounded,
          size: 20,
          color: cs.onSurfaceVariant,
        ),
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: cs.primary,
        ),
        onChanged: (m) => _pilih(context, m),
        items: [
          for (final m in ThemeMode.values)
            DropdownMenuItem(value: m, child: Text(_label[m]!)),
        ],
      ),
    );
  }
}
