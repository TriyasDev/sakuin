import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Data satu tab di [NavBottom].
class NavBottomItem {
  final IconData icon; // tidak aktif (outlined)
  final IconData activeIcon; // aktif (filled)
  final String label;

  const NavBottomItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

/// Bottom navigation melayang berbentuk kapsul:
/// [tab 0] [tab 1] [ + ] [tab 2] [tab 3]
///
/// - Semua warna dari `colorScheme`, tanpa hardcode.
/// - Pil aktif bergeser dengan `durasiTransisi` & `kurvaTransisi`.
/// - Tombol + tidak mengganti tab, hanya memanggil [onAddPressed].
/// - Pasang di `Scaffold.bottomNavigationBar` dengan `extendBody: true`.
class NavBottom extends StatelessWidget {
  final List<NavBottomItem> items;
  final int currentIndex;
  final ValueChanged<int> onTabSelected;
  final VoidCallback onAddPressed;
  final String addTooltip;

  const NavBottom({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTabSelected,
    required this.onAddPressed,
    this.addTooltip = 'Tambah catatan',
  }) : assert(items.length == 4, 'NavBottom butuh tepat 4 tab');

  static const _height = 68.0;
  static const _inset = 6.0;
  static const _slotCount = 5; // 4 tab + tombol tengah
  static const _centerSlot = 2;

  // Tab 0,1 -> slot 0,1 | tab 2,3 -> slot 3,4
  static int _slotOf(int tab) => tab < _centerSlot ? tab : tab + 1;
  static int _tabOf(int slot) => slot < _centerSlot ? slot : slot - 1;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 24),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            // Tetap proporsional di tablet / landscape.
            constraints: const BoxConstraints(maxWidth: 480),
            child: RepaintBoundary(
              child: Container(
                height: _height,
                padding: const EdgeInsets.all(_inset),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(32),
                  boxShadow: [
                    BoxShadow(
                      color: cs.shadow.withValues(alpha: 0.08),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: LayoutBuilder(
                  builder: (context, box) {
                    final slotWidth = box.maxWidth / _slotCount;
                    return Stack(
                      children: [
                        AnimatedPositioned(
                          duration: durasiTransisi,
                          curve: kurvaTransisi,
                          left: _slotOf(currentIndex) * slotWidth,
                          width: slotWidth,
                          top: 0,
                          bottom: 0,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: cs.surface,
                              // 32 - inset 6 = 26, sudut sejajar dengan kapsul luar
                              borderRadius: BorderRadius.circular(26),
                              boxShadow: [
                                BoxShadow(
                                  color: cs.shadow.withValues(alpha: 0.07),
                                  blurRadius: 4,
                                  offset: const Offset(0, 1),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            for (var slot = 0; slot < _slotCount; slot++)
                              Expanded(
                                child: slot == _centerSlot
                                    ? _AddButton(
                                        tooltip: addTooltip,
                                        onPressed: onAddPressed,
                                      )
                                    : _TabButton(
                                        item: items[_tabOf(slot)],
                                        active: _tabOf(slot) == currentIndex,
                                        onTap: () {
                                          final tab = _tabOf(slot);
                                          if (tab == currentIndex) return;
                                          HapticFeedback.selectionClick();
                                          onTabSelected(tab);
                                        },
                                      ),
                              ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  final NavBottomItem item;
  final bool active;
  final VoidCallback onTap;

  const _TabButton({
    required this.item,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      selected: active,
      label: item.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: TweenAnimationBuilder<Color?>(
          tween: ColorTween(end: active ? cs.primary : cs.onSurfaceVariant),
          duration: durasiTransisi,
          curve: kurvaTransisi,
          builder: (context, color, _) => Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                transitionBuilder: (child, anim) => ScaleTransition(
                  scale: Tween(begin: 0.85, end: 1.0).animate(anim),
                  child: FadeTransition(opacity: anim, child: child),
                ),
                child: Icon(
                  active ? item.activeIcon : item.icon,
                  key: ValueKey(active),
                  size: 24,
                  color: color,
                ),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  item.label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.2,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tombol + squircle yang menonjol, mengecil sedikit saat ditekan.
class _AddButton extends StatefulWidget {
  final String tooltip;
  final VoidCallback onPressed;

  const _AddButton({required this.tooltip, required this.onPressed});

  @override
  State<_AddButton> createState() => _AddButtonState();
}

class _AddButtonState extends State<_AddButton> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Center(
      child: Tooltip(
        message: widget.tooltip,
        child: Semantics(
          button: true,
          label: widget.tooltip,
          excludeSemantics: true,
          child: GestureDetector(
            onTapDown: (_) => _setPressed(true),
            onTapUp: (_) => _setPressed(false),
            onTapCancel: () => _setPressed(false),
            onTap: () {
              HapticFeedback.lightImpact();
              widget.onPressed();
            },
            child: AnimatedScale(
              scale: _pressed ? 0.9 : 1.0,
              duration: const Duration(milliseconds: 120),
              curve: Curves.easeOut,
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: cs.primary,
                  borderRadius: BorderRadius.circular(18), // squircle
                ),
                child: Icon(Icons.add_rounded, size: 28, color: cs.onPrimary),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
