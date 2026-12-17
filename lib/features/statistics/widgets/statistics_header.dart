import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/statistics_data.dart';
import 'period_switcher.dart';

/// Judul "Statistik", pemilih bulan/tahun, dan saklar periode.
class StatisticsHeader extends StatelessWidget {
  final DateTime month;
  final List<DateTime> availableMonths;
  final ValueChanged<DateTime> onMonthChanged;
  final StatsPeriod period;
  final ValueChanged<StatsPeriod> onPeriodChanged;

  const StatisticsHeader({
    super.key,
    required this.month,
    required this.availableMonths,
    required this.onMonthChanged,
    required this.period,
    required this.onPeriodChanged,
  });

  static const _monthNames = [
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

  static String _label(DateTime m) => '${_monthNames[m.month - 1]} ${m.year}';

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Statistik',
                style: tt.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                  color: cs.onSurface,
                ),
              ),
            ),
            const SizedBox(width: 12),
            PopupMenuButton<DateTime>(
              tooltip: 'Pilih bulan',
              initialValue: month,
              color: cs.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: cs.outlineVariant.withValues(alpha: 0.75),
                ),
              ),
              onOpened: HapticFeedback.selectionClick,
              onSelected: onMonthChanged,
              itemBuilder: (_) => [
                for (final m in availableMonths)
                  PopupMenuItem<DateTime>(
                    value: m,
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _label(m),
                            style: tt.bodyMedium?.copyWith(
                              fontWeight: m == month
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: m == month ? cs.primary : cs.onSurface,
                            ),
                          ),
                        ),
                        if (m == month)
                          Icon(Icons.check_rounded, size: 18, color: cs.primary),
                      ],
                    ),
                  ),
              ],
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
                decoration: BoxDecoration(
                  color: cs.surface,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: cs.outlineVariant.withValues(alpha: 0.85),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _label(month),
                      style: tt.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: cs.onSurface,
                      ),
                    ),
                    Icon(
                      Icons.arrow_drop_down_rounded,
                      size: 20,
                      color: cs.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        PeriodSwitcher(value: period, onChanged: onPeriodChanged),
      ],
    );
  }
}
