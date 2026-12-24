import 'package:flutter/material.dart';
import 'package:flutter_core_ui/flutter_core_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/ui/retroactive_lift_points_dialog.dart';
import '../../../domain/logic/camp_logic.dart';
import '../../../domain/models/camp_models.dart';
import '../../../domain/models/lift_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'lift_point_row_card.dart';

/// Top summary card on [LiftPointsScreen] showing today's date,
/// confirmation progress bar, live-sync explanation, and optional
/// 1-tap "Confirm all unverified" button.
class LiftPointsSummaryCard extends StatelessWidget {
  final int confirmedCount;
  final int totalCount;
  final String todayIso;
  final AppLocalizations l10n;
  final bool batchBusy;
  final VoidCallback? onConfirmAll;

  const LiftPointsSummaryCard({
    super.key,
    required this.confirmedCount,
    required this.totalCount,
    required this.todayIso,
    required this.l10n,
    this.batchBusy = false,
    this.onConfirmAll,
  });

  @override
  Widget build(BuildContext context) {
    final primary = AppTheme.accentPrimary(context);
    final onPrimary = AppTheme.onAccentPrimary(context);
    final muted = AppTheme.mutedText(context);
    final unverifiedCount = (totalCount - confirmedCount).clamp(0, totalCount);
    final allConfirmed = totalCount > 0 && unverifiedCount == 0;
    final progress = totalCount == 0 ? 0.0 : confirmedCount / totalCount;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                allConfirmed
                    ? Icons.verified_rounded
                    : Icons.confirmation_number_outlined,
                size: 20,
                color: allConfirmed ? AppTheme.emerald : primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  allConfirmed
                      ? l10n.allLiftsConfirmedTodayBanner(totalCount)
                      : l10n.liftPointsConfirmedProgress(
                          confirmedCount,
                          totalCount,
                        ),
                  key: const Key('lift_points_summary_title'),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: allConfirmed ? AppTheme.emerald : null,
                  ),
                ),
              ),
              Text(
                CampLogic.formatIsoDateDisplay(todayIso),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: AppTheme.surfaceAltColor(context),
              valueColor: AlwaysStoppedAnimation<Color>(
                allConfirmed ? AppTheme.emerald : primary,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.liftPointsScreenSubtitle,
            style: TextStyle(fontSize: 12.5, color: muted),
          ),
          if (unverifiedCount > 0 && onConfirmAll != null) ...[
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const Key('confirm_all_unverified_lifts_btn'),
              style: FilledButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: onPrimary,
                minimumSize: const Size(double.infinity, 44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                ),
              ),
              onPressed: batchBusy ? null : onConfirmAll,
              icon: batchBusy
                  ? SizedBox(
                      width: 17,
                      height: 17,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: onPrimary,
                      ),
                    )
                  : const Icon(Icons.done_all_rounded, size: 19),
              label: Text(l10n.confirmAllUnverifiedBtn(unverifiedCount)),
            ),
          ],
        ],
      ),
    );
  }
}

/// Confirmation dialog for resetting all Poiana Brașov lift points to defaults,
/// offering retroactive update when today's active camp has differing lifts.
Future<RetroactivePointsChoice> showResetLiftPointsDialog({
  required BuildContext context,
  required AppLocalizations l10n,
  required int affectedTodayCount,
  String? activeCampName,
}) async {
  final choice = await showDialog<RetroactivePointsChoice>(
    context: context,
    builder: (dCtx) => AlertDialog(
      title: Text(l10n.resetLiftPointsDialogTitle),
      content: Text(
        affectedTodayCount > 0 && activeCampName != null
            ? l10n.resetLiftPointsDialogWithEventsBody(
                affectedTodayCount,
                activeCampName,
              )
            : l10n.resetLiftPointsDialogBody,
      ),
      actions: [
        TextButton(
          onPressed: () =>
              Navigator.of(dCtx).pop(RetroactivePointsChoice.cancel),
          child: Text(l10n.cancel),
        ),
        if (affectedTodayCount > 0) ...[
          OutlinedButton(
            onPressed: () =>
                Navigator.of(dCtx).pop(RetroactivePointsChoice.futureOnly),
            child: Text(l10n.resetOnlyFutureBtn),
          ),
          FilledButton(
            key: const Key('confirm_reset_lifts_with_today_btn'),
            onPressed: () =>
                Navigator.of(dCtx).pop(RetroactivePointsChoice.updateToday),
            child: Text(l10n.resetAndUpdateTodayBtn),
          ),
        ] else
          FilledButton(
            key: const Key('confirm_reset_lifts_btn'),
            onPressed: () =>
                Navigator.of(dCtx).pop(RetroactivePointsChoice.futureOnly),
            child: Text(l10n.resetBtn),
          ),
      ],
    ),
  );
  return choice ?? RetroactivePointsChoice.cancel;
}

/// Grouped category section of lift point rows inside [LiftPointsScreen].
class LiftPointsCategorySection extends StatelessWidget {
  final String title;
  final List<LiftDefinition> lifts;
  final Map<String, int> draftPoints;
  final String todayIso;
  final List<LiftEvent> activeCampEvents;
  final String activeDay;
  final bool batchBusy;
  final Set<String> busyLiftIds;
  final AppLocalizations l10n;
  final void Function(LiftDefinition lift, int delta) onAdjustDraft;
  final ValueChanged<LiftDefinition> onConfirmOrSave;

  const LiftPointsCategorySection({
    super.key,
    required this.title,
    required this.lifts,
    required this.draftPoints,
    required this.todayIso,
    required this.activeCampEvents,
    required this.activeDay,
    required this.batchBusy,
    required this.busyLiftIds,
    required this.l10n,
    required this.onAdjustDraft,
    required this.onConfirmOrSave,
  });

  @override
  Widget build(BuildContext context) {
    if (lifts.isEmpty) return const SizedBox.shrink();
    final border = AppTheme.subtleBorder(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SettingsSectionHeader(title: title.toUpperCase()),
          Container(
            decoration: AppTheme.cardDecoration(context),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: List.generate(lifts.length, (idx) {
                final lift = lifts[idx];
                final displayPts = draftPoints[lift.id] ?? lift.defaultPoints;
                final hasDraft = draftPoints.containsKey(lift.id);
                final verifiedToday = lift.verifiedDay == todayIso;
                final usedToday = countTodaysCampLiftUsage(
                  events: activeCampEvents,
                  dayIso: activeDay,
                  liftId: lift.id,
                );
                final busy = batchBusy || busyLiftIds.contains(lift.id);
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (idx > 0) Divider(height: 1, color: border),
                    LiftPointRowCard(
                      lift: lift,
                      displayPoints: displayPts,
                      hasDraftChange: hasDraft,
                      verifiedToday: verifiedToday,
                      usedTodayCount: usedToday,
                      busy: busy,
                      l10n: l10n,
                      onDecrement: () => onAdjustDraft(lift, -1),
                      onIncrement: () => onAdjustDraft(lift, 1),
                      onConfirmOrSave: () => onConfirmOrSave(lift),
                    ),
                  ],
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}
