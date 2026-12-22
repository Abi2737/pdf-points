import 'package:flutter/material.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/alpine_dropdown_field.dart';
import '../../domain/logic/camp_logic.dart';
import '../../domain/models/camp_models.dart';

/// Shared Alpine Glass Crisp icon for each [CampType].
IconData campTypeIcon(CampType type) {
  switch (type) {
    case CampType.adultSki:
      return Icons.downhill_skiing_rounded;
    case CampType.adultSnowboard:
      return Icons.snowboarding_rounded;
    case CampType.adultMixed:
      return Icons.terrain_rounded;
    case CampType.adolescents:
      return Icons.groups_rounded;
    case CampType.kids:
      return Icons.child_care_rounded;
    case CampType.skiTouring:
      return Icons.hiking_rounded;
  }
}

/// Shared Alpine Glass Crisp dropdown items for [CampType].
List<AlpineDropdownItem<CampType>> buildCampTypeDropdownItems({
  required bool isRo,
  required String Function(CampType, bool) labelBuilder,
}) {
  return CampType.values
      .map(
        (t) => AlpineDropdownItem<CampType>(
          value: t,
          label: labelBuilder(t, isRo),
          icon: campTypeIcon(t),
        ),
      )
      .toList();
}

/// Reusable Start Date / End Date picker section implementing v1's exact camp
/// date logic (changing Start date auto-shifts End date to +4 days; End date
/// picker enforces `firstDate: startDate`), styled in Alpine Glass Crisp.
class CampDateRangeSection extends StatelessWidget {
  final DateTime startDate;
  final DateTime endDate;
  final AppLang lang;
  final void Function(DateTime startDate, DateTime endDate) onChanged;

  const CampDateRangeSection({
    super.key,
    required this.startDate,
    required this.endDate,
    required this.lang,
    required this.onChanged,
  });

  String _shortDayMonth(String iso) {
    final parts = iso.split('-');
    if (parts.length != 3) return iso;
    return '${parts[2]}-${parts[1]}';
  }

  @override
  Widget build(BuildContext context) {
    final isRo = lang == AppLang.ro;
    final primary = AppTheme.accentPrimary(context);
    final muted = AppTheme.mutedText(context);
    final border = AppTheme.subtleBorder(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fillColor = isDark ? AppTheme.darkSurfaceAlt : AppTheme.snowCanvas;

    final skiDays = CampLogic.buildSkiDaysFromRange(startDate, endDate);
    final skiSummary = skiDays.length == 1
        ? (isRo
            ? '1 zi de schi (${_shortDayMonth(skiDays.first)})'
            : '1 ski day (${_shortDayMonth(skiDays.first)})')
        : (isRo
            ? '${skiDays.length} zile de schi (${_shortDayMonth(skiDays.first)} → ${_shortDayMonth(skiDays.last)})'
            : '${skiDays.length} ski days (${_shortDayMonth(skiDays.first)} → ${_shortDayMonth(skiDays.last)})');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          decoration: BoxDecoration(
            color: fillColor,
            borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
            border: Border.all(
              color: isDark
                  ? border
                  : const Color(0x22194D49),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _DatePickerRow(
                key: const Key('camp_start_date_row'),
                icon: Icons.calendar_today_rounded,
                label: isRo ? 'Data de început' : 'Start date',
                valueText: CampLogic.formatCampDate(startDate, lang),
                primary: primary,
                muted: muted,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppTheme.radiusSmall),
                ),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: startDate,
                    firstDate: DateTime(2023),
                    lastDate: DateTime(2032),
                  );
                  if (picked != null) {
                    final norm = DateTime(picked.year, picked.month, picked.day);
                    onChanged(norm, CampLogic.computeEndDateForStart(norm));
                  }
                },
              ),
              Divider(height: 1, thickness: 1, color: border),
              _DatePickerRow(
                key: const Key('camp_end_date_row'),
                icon: Icons.event_available_rounded,
                label: isRo ? 'Data de final' : 'End date',
                valueText: CampLogic.formatCampDate(endDate, lang),
                primary: primary,
                muted: muted,
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(AppTheme.radiusSmall),
                ),
                onTap: () async {
                  final effectiveInitial =
                      endDate.isBefore(startDate) ? startDate : endDate;
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: effectiveInitial,
                    firstDate: startDate,
                    lastDate: DateTime(2032),
                  );
                  if (picked != null) {
                    final norm = DateTime(picked.year, picked.month, picked.day);
                    onChanged(startDate, norm);
                  }
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              Icon(Icons.downhill_skiing_rounded, size: 13.5, color: muted),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  skiSummary,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: muted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DatePickerRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String valueText;
  final Color primary;
  final Color muted;
  final BorderRadius borderRadius;
  final VoidCallback onTap;

  const _DatePickerRow({
    super.key,
    required this.icon,
    required this.label,
    required this.valueText,
    required this.primary,
    required this.muted,
    required this.borderRadius,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: borderRadius,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: primary.withValues(alpha: 0.11),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 16, color: primary),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: muted,
                ),
              ),
            ),
            Text(
              valueText,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: Theme.of(context).colorScheme.onSurface,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(width: 6),
            Icon(Icons.chevron_right_rounded, size: 18, color: muted),
          ],
        ),
      ),
    );
  }
}
