import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../auth/screens/login_screen.dart';


class ProfileScreen extends StatefulWidget {
  final String? email;
  final String? userName;
  final String badgeLabel;
  final String appVersion;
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
    this.userName,
    this.badgeLabel = 'Pengguna Personal',
    this.appVersion = '1.2.0',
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

  String get _displayEmail {
    final e = widget.email?.trim() ?? '';
    return e.isEmpty ? 'budi@email.com' : e;
  }

  String get _displayName {
    final explicit = widget.userName?.trim() ?? '';
    if (explicit.isNotEmpty) return explicit;

    final namePart = _displayEmail.split('@').first.trim();
    if (namePart.isEmpty) return 'Budi';
    final firstWord = namePart.split(RegExp(r'[._-]')).first;
    return firstWord[0].toUpperCase() + firstWord.substring(1);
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

  void _showComingSoon(String feature) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Halaman $feature sedang disiapkan.'),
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
    final insideTabShell = Scaffold.maybeOf(context) != null;
    final bottomPadding =
        MediaQuery.paddingOf(context).bottom + (insideTabShell ? 112 : 28);

    final mainContent = LayoutBuilder(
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
                  _ProfileHeader(
                    showBackButton: !insideTabShell && Navigator.canPop(context),
                    onNotificationPressed: widget.onNotificationPressed ??
                        () => _showComingSoon('Notifikasi'),
                  ),
                  const SizedBox(height: 18),
                  _AccountCard(
                    userName: _displayName,
                    email: _displayEmail,
                    badgeLabel: widget.badgeLabel,
                    onEditProfilePressed: widget.onEditProfilePressed ??
                        () => _showComingSoon('Edit Profil'),
                  ),
                  const SizedBox(height: 16),
                  _MenuGroupCard(
                    groupTitle: 'Keuangan & Data',
                    items: [
                      _ProfileMenuItem(
                        icon: Icons.sell_outlined,
                        title: 'Kategori Transaksi',
                        subtitle: 'Kelola kategori pemasukan & pengeluaran',
                        onTap: widget.onCategoriesPressed ??
                            () => _showComingSoon('Kategori Transaksi'),
                      ),
                      _ProfileMenuItem(
                        icon: Icons.track_changes_outlined,
                        title: 'Target Anggaran',
                        subtitle: 'Atur batas pengeluaran bulanan',
                        onTap: widget.onBudgetTargetPressed ??
                            () => _showComingSoon('Target Anggaran'),
                      ),
                      _ProfileMenuItem(
                        icon: Icons.description_outlined,
                        title: 'Impor & Ekspor Data',
                        subtitle: 'Unggah CSV, PDF, TXT atau unduh laporan',
                        onTap: widget.onImportExportPressed ??
                            () => _showComingSoon('Impor & Ekspor Data'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ValueListenableBuilder<ThemeMode>(
                    valueListenable: themeModeNotifier,
                    builder: (context, currentMode, _) {
                      return _MenuGroupCard(
                        groupTitle: 'Preferensi & Aplikasi',
                        items: [
                          _ProfileMenuItem(
                            icon: Icons.palette_outlined,
                            title: 'Tema Tampilan',
                            subtitle: 'Pilih mode terang, gelap, atau sistem',
                            trailing: _ThemeModeDropdown(
                              themeMode: currentMode,
                              onChanged: (newMode) {
                                themeModeNotifier.value = newMode;
                              },
                            ),
                          ),
                          _ProfileMenuItem(
                            icon: Icons.fingerprint_rounded,
                            title: 'Kunci Sidik Jari',
                            subtitle: 'Amankan data dengan biometrik',
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(
                                () => _biometricEnabled = !_biometricEnabled,
                              );
                            },
                            trailing: Switch.adaptive(
                              value: _biometricEnabled,
                              activeTrackColor: cs.primary,
                              onChanged: (value) {
                                HapticFeedback.selectionClick();
                                setState(() => _biometricEnabled = value);
                              },
                            ),
                          ),
                          _ProfileMenuItem(
                            icon: Icons.help_outline_rounded,
                            title: 'Tentang & Bantuan',
                            subtitle:
                                'Pusat bantuan dan versi aplikasi ${widget.appVersion}',
                            onTap: widget.onHelpPressed ??
                                () => _showComingSoon('Tentang & Bantuan'),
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
                      icon: Icon(Icons.logout_rounded, size: 20, color: cs.error),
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
    if (insideTabShell) {
      return mainContent;
    }

    // Jika dibuka standalone (Navigator.push), bungkus dengan Scaffold sendiri
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(body: SafeArea(bottom: false, child: mainContent)),
    );
  }
}

// ───────────────────────── Bagian-bagian halaman ─────────────────────────

class _ProfileHeader extends StatelessWidget {
  final bool showBackButton;
  final VoidCallback onNotificationPressed;

  const _ProfileHeader({
    required this.showBackButton,
    required this.onNotificationPressed,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Row(
      children: [
        if (showBackButton)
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

class _AccountCard extends StatelessWidget {
  final String userName;
  final String email;
  final String badgeLabel;
  final VoidCallback onEditProfilePressed;

  const _AccountCard({
    required this.userName,
    required this.email,
    required this.badgeLabel,
    required this.onEditProfilePressed,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final initial = userName.isEmpty ? '?' : userName[0].toUpperCase();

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
              initial,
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
                  userName,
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
                    badgeLabel,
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
class _MenuGroupCard extends StatelessWidget {
  final String groupTitle;
  final List<_ProfileMenuItem> items;

  const _MenuGroupCard({required this.groupTitle, required this.items});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
          child: Text(
            groupTitle,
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

class _ProfileMenuItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;

  const _ProfileMenuItem({
    required this.icon,
    required this.title,
    required this.subtitle,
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
              child: Icon(icon, size: 18, color: cs.onSurfaceVariant),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: cs.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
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
class _ThemeModeDropdown extends StatelessWidget {
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onChanged;

  const _ThemeModeDropdown({required this.themeMode, required this.onChanged});

  static const _label = {
    ThemeMode.system: 'Sistem',
    ThemeMode.light: 'Terang',
    ThemeMode.dark: 'Gelap',
  };

  void _select(BuildContext context, ThemeMode? updated) {
    if (updated == null || updated == themeMode) return;
    final box = context.findRenderObject() as RenderBox?;
    final reveal = ThemeReveal.of(context);
    if (box != null && reveal != null) {
      reveal.switchModeWithCircle(
        newMode: updated,
        origin: box.localToGlobal(box.size.center(Offset.zero)),
      );
    } else {
      onChanged(updated);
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
        onChanged: (m) => _select(context, m),
        items: [
          for (final m in ThemeMode.values)
            DropdownMenuItem(value: m, child: Text(_label[m]!)),
        ],
      ),
    );
  }
}
