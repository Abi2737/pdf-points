import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/logic/camp_logic.dart';
import '../../../l10n/generated/app_localizations.dart';

class GroupDaySelector extends StatelessWidget {
  final List<String> skiDays;
  final String selectedDay;
  final AppLocalizations l10n;
  final ValueChanged<String> onSelectDay;

  const GroupDaySelector({
    super.key,
    required this.skiDays,
    required this.selectedDay,
    required this.l10n,
    required this.onSelectDay,
  });

  @override
  Widget build(BuildContext context) {
    final primary = AppTheme.accentPrimary(context);
    final onPrimary = AppTheme.onAccentPrimary(context);
    final surfaceAlt = AppTheme.surfaceAltColor(context);
    final muted = AppTheme.mutedText(context);

    return SizedBox(
      height: 34,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: skiDays.length,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (_, idx) {
          final day = skiDays[idx];
          final isSelected = day == selectedDay;
          return InkWell(
            borderRadius: BorderRadius.circular(9),
            onTap: () => onSelectDay(day),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected ? primary : surfaceAlt,
                borderRadius: BorderRadius.circular(9),
              ),
              alignment: Alignment.center,
              child: Text(
                '${l10n.skiDayShortLabel(idx + 1)} · ${CampLogic.formatShortDayMonth(day)}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? onPrimary : muted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
