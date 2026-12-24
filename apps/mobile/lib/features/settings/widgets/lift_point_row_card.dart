import 'package:flutter/material.dart';

import '../../../core/constants/poiana_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/models/camp_models.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Single lift row inside [LiftPointsScreen]: shows lift icon, name,
/// daily verification status ("Unverified today" / "Confirmed by X"),
/// optional today's camp usage count, inline `- [pts] +` stepper, and
/// instant Confirm / Save action.
class LiftPointRowCard extends StatelessWidget {
  final LiftDefinition lift;
  final int displayPoints;
  final bool hasDraftChange;
  final bool verifiedToday;
  final int usedTodayCount;
  final bool busy;
  final AppLocalizations l10n;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final VoidCallback onConfirmOrSave;

  const LiftPointRowCard({
    super.key,
    required this.lift,
    required this.displayPoints,
    required this.hasDraftChange,
    required this.verifiedToday,
    required this.usedTodayCount,
    required this.busy,
    required this.l10n,
    required this.onDecrement,
    required this.onIncrement,
    required this.onConfirmOrSave,
  });

  @override
  Widget build(BuildContext context) {
    final primary = AppTheme.accentPrimary(context);
    final onPrimary = AppTheme.onAccentPrimary(context);
    final surfaceAlt = AppTheme.surfaceAltColor(context);
    final muted = AppTheme.mutedText(context);
    final iconPath = kLiftIcons[lift.type] ?? kLiftIcons.values.first;

    final statusColor = verifiedToday ? AppTheme.emerald : AppTheme.amber;
    final verifiedBy = lift.verifiedByName?.trim();
    final statusText = verifiedToday
        ? (verifiedBy != null && verifiedBy.isNotEmpty
            ? l10n.liftConfirmedByLabel(verifiedBy)
            : l10n.liftConfirmedTodayLabel)
        : l10n.liftUnverifiedTodayBadge;

    return Container(
      key: Key('lift_point_row_${lift.id}'),
      color: hasDraftChange ? primary.withValues(alpha: 0.06) : null,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: verifiedToday
                      ? AppTheme.emerald.withValues(alpha: 0.12)
                      : surfaceAlt,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Image.asset(
                  iconPath,
                  width: 21,
                  height: 21,
                  color: verifiedToday ? AppTheme.emerald : primary,
                  errorBuilder: (_, __, ___) => Icon(
                    Icons.tram_rounded,
                    size: 19,
                    color: verifiedToday ? AppTheme.emerald : primary,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lift.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Wrap(
                      spacing: 6,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              verifiedToday
                                  ? Icons.verified_rounded
                                  : Icons.schedule_rounded,
                              size: 13,
                              color: statusColor,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                statusText,
                                key: Key('lift_status_${lift.id}'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: statusColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (usedTodayCount > 0)
                          Text(
                            '· ${l10n.liftUsedTodayCount(usedTodayCount)}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: muted,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _StepperIconButton(
                key: Key('lift_pts_minus_${lift.id}'),
                icon: Icons.remove_rounded,
                enabled: !busy && displayPoints > 1,
                onTap: onDecrement,
              ),
              Container(
                constraints: const BoxConstraints(minWidth: 54),
                margin: const EdgeInsets.symmetric(horizontal: 5),
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: hasDraftChange
                      ? primary.withValues(alpha: 0.14)
                      : surfaceAlt,
                  borderRadius: BorderRadius.circular(10),
                  border: hasDraftChange
                      ? Border.all(color: primary.withValues(alpha: 0.5))
                      : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  '$displayPoints ${l10n.ptsUnit}',
                  key: Key('lift_pts_value_${lift.id}'),
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: hasDraftChange ? primary : null,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              _StepperIconButton(
                key: Key('lift_pts_plus_${lift.id}'),
                icon: Icons.add_rounded,
                enabled: !busy && displayPoints < 30,
                onTap: onIncrement,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: busy
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.2),
                        )
                      : hasDraftChange
                          ? FilledButton(
                              key: Key('lift_pts_save_${lift.id}'),
                              style: FilledButton.styleFrom(
                                backgroundColor: primary,
                                foregroundColor: onPrimary,
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              onPressed: onConfirmOrSave,
                              child: Text(
                                l10n.save,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            )
                          : !verifiedToday
                              ? OutlinedButton.icon(
                                  key: Key('lift_pts_confirm_${lift.id}'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppTheme.emerald,
                                    side: BorderSide(
                                      color: AppTheme.emerald
                                          .withValues(alpha: 0.55),
                                    ),
                                    visualDensity: VisualDensity.compact,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 8,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  onPressed: onConfirmOrSave,
                                  icon: const Icon(
                                    Icons.check_rounded,
                                    size: 16,
                                  ),
                                  label: Text(
                                    l10n.confirmBtn,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                )
                              : Padding(
                                  key: Key('lift_pts_verified_${lift.id}'),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                  child: const Icon(
                                    Icons.check_circle_rounded,
                                    color: AppTheme.emerald,
                                    size: 22,
                                  ),
                                ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StepperIconButton extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  const _StepperIconButton({
    super.key,
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final surfaceAlt = AppTheme.surfaceAltColor(context);
    final primary = AppTheme.accentPrimary(context);

    return Material(
      color: surfaceAlt,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: enabled ? onTap : null,
        child: SizedBox(
          width: 34,
          height: 34,
          child: Icon(
            icon,
            size: 18,
            color: enabled ? primary : primary.withValues(alpha: 0.3),
          ),
        ),
      ),
    );
  }
}
