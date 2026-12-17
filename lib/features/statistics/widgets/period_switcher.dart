import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../models/statistics_data.dart';

/// Saklar pil: Mingguan / Bulanan / Tahunan.
class PeriodSwitcher extends StatelessWidget {
  final StatsPeriod value;
  final ValueChanged<StatsPeriod> onChanged;

  const PeriodSwitcher({
    super.key,
    required this.value,
    required this.onChanged,
  });

  static const _labels = {
    StatsPeriod.weekly: 'Mingguan',
    StatsPeriod.monthly: 'Bulanan',
    StatsPeriod.yearly: 'Tahunan',
  };

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final index = StatsPeriod.values.indexOf(value);
    final count = StatsPeriod.values.length;

    Widget option(StatsPeriod period) {
      final active = period == value;
      return Expanded(
        child: Semantics(
          button: true,
          selected: active,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              if (active) return;
              HapticFeedback.selectionClick();
              onChanged(period);
            },
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedSize(
                    duration: transitionDuration,
                    curve: transitionCurve,
                    child: active
                        ? Padding(
                            padding: const EdgeInsets.only(right: 5),
                            child: Icon(
                              Icons.check_rounded,
                              size: 15,
                              color: cs.primary,
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                  AnimatedDefaultTextStyle(
                    duration: transitionDuration,
                    curve: transitionCurve,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: active ? cs.primary : cs.onSurfaceVariant,
                    ),
                    child: Text(_labels[period]!),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return RepaintBoundary(
      child: Container(
        height: 44,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: cs.surfaceContainerLow,
          borderRadius: BorderRadius.circular(14),
        ),
        child: LayoutBuilder(
          builder: (context, box) {
            final pillWidth = box.maxWidth / count;
            return Stack(
              children: [
                AnimatedPositioned(
                  duration: transitionDuration,
                  curve: transitionCurve,
                  left: index * pillWidth,
                  width: pillWidth,
                  top: 0,
                  bottom: 0,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: cs.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                Row(children: [for (final p in StatsPeriod.values) option(p)]),
              ],
            );
          },
        ),
      ),
    );
  }
}
