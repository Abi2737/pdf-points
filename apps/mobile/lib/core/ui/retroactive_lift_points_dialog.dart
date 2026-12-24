import 'package:flutter/material.dart';

import '../../domain/models/lift_models.dart';
import '../../l10n/generated/app_localizations.dart';

enum RetroactivePointsChoice { cancel, futureOnly, updateToday }

/// Counts active, non-deleted points-mode lift events on [dayIso] for [liftId]
/// whose stored `points` differ from [newPoints].
int countTodaysCampLiftEventsToUpdate({
  required List<LiftEvent> events,
  required String dayIso,
  required String liftId,
  required int newPoints,
}) {
  return events
      .where(
        (e) =>
            !e.deleted &&
            e.day == dayIso &&
            e.pricingMode == LiftPricingMode.points &&
            e.liftId == liftId &&
            e.points != newPoints,
      )
      .length;
}

/// Counts active, non-deleted points-mode lift events on [dayIso] across all
/// lifts in [targetPointsByLiftId] whose stored `points` differ from the target.
int countTodaysCampLiftEventsBatch({
  required List<LiftEvent> events,
  required String dayIso,
  required Map<String, int> targetPointsByLiftId,
}) {
  return events.where((e) {
    if (e.deleted ||
        e.day != dayIso ||
        e.pricingMode != LiftPricingMode.points) {
      return false;
    }
    final target = targetPointsByLiftId[e.liftId];
    return target != null && e.points != target;
  }).length;
}

/// Counts all non-deleted points-mode lift events on [dayIso] for [liftId].
int countTodaysCampLiftUsage({
  required List<LiftEvent> events,
  required String dayIso,
  required String liftId,
}) {
  return events
      .where(
        (e) =>
            !e.deleted &&
            e.day == dayIso &&
            e.pricingMode == LiftPricingMode.points &&
            e.liftId == liftId,
      )
      .length;
}

/// Confirmation dialog shown before updating a lift's points when today's
/// active camp already has lift events logged for that lift.
Future<RetroactivePointsChoice> showRetroactiveLiftPointsDialog({
  required BuildContext context,
  required AppLocalizations l10n,
  required String liftName,
  required String campName,
  required int affectedCount,
  required int oldPoints,
  required int newPoints,
}) async {
  final choice = await showDialog<RetroactivePointsChoice>(
    context: context,
    builder: (dCtx) => AlertDialog(
      title: Text(l10n.retroactiveUpdateTitle),
      content: Text(
        l10n.retroactiveUpdateBody(
          affectedCount,
          liftName,
          campName,
          oldPoints,
          newPoints,
          l10n.ptsUnit,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () =>
              Navigator.of(dCtx).pop(RetroactivePointsChoice.cancel),
          child: Text(l10n.cancel),
        ),
        OutlinedButton(
          key: const Key('retroactive_future_only_btn'),
          onPressed: () =>
              Navigator.of(dCtx).pop(RetroactivePointsChoice.futureOnly),
          child: Text(l10n.retroactiveOnlyFutureBtn),
        ),
        FilledButton(
          key: const Key('retroactive_update_today_btn'),
          onPressed: () =>
              Navigator.of(dCtx).pop(RetroactivePointsChoice.updateToday),
          child: Text(l10n.retroactiveUpdateBothBtn(affectedCount)),
        ),
      ],
    ),
  );
  return choice ?? RetroactivePointsChoice.cancel;
}
