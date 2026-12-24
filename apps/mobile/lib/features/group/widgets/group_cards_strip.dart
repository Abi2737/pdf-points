import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/models/camp_models.dart';
import '../../../domain/models/lift_models.dart';
import '../../../l10n/generated/app_localizations.dart';

class GroupCardsStrip extends StatelessWidget {
  final List<CardBalanceInfo> cardBalances;
  final int groupStudentsCount;
  final String totalDayLabel;
  final int groupDayTotal;
  final AppLocalizations l10n;

  const GroupCardsStrip({
    super.key,
    required this.cardBalances,
    required this.groupStudentsCount,
    required this.totalDayLabel,
    required this.groupDayTotal,
    required this.l10n,
  });

  @override
  Widget build(BuildContext context) {
    final primary = AppTheme.accentPrimary(context);
    final onPrimary = AppTheme.onAccentPrimary(context);
    final muted = AppTheme.mutedText(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: cardBalances.isNotEmpty
              ? Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: cardBalances.map((info) {
                    final typeLabel =
                        info.card.cardType == PricingCategory.child ? 'C' : 'A';
                    final accent = info.isLow ? AppTheme.amber : primary;
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(
                          alpha: info.isLow ? 0.14 : 0.10,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: accent,
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Text(
                              typeLabel,
                              style: TextStyle(
                                color: info.isLow ? Colors.white : onPrimary,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              '${info.card.serialNumber}: ',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: muted,
                              ),
                            ),
                          ),
                          Text(
                            '${info.estimatedRemaining} ${l10n.ptsUnit}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: accent,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          if (info.isLow) ...[
                            const SizedBox(width: 4),
                            Icon(
                              Icons.warning_amber_rounded,
                              size: 14,
                              color: accent,
                            ),
                          ],
                        ],
                      ),
                    );
                  }).toList(),
                )
              : Row(
                  children: [
                    Icon(Icons.groups_outlined, size: 16, color: muted),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        l10n.studentsInGroupCount(groupStudentsCount),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              totalDayLabel.toUpperCase(),
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
                color: muted,
              ),
            ),
            Text(
              '$groupDayTotal ${l10n.ptsUnit}',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: primary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
