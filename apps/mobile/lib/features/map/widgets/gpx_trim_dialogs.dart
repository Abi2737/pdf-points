import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/generated/app_localizations.dart';

enum GpxBackAction {
  continueEditing,
  keepAsDraft,
  discard,
}

/// Shows the confirmation dialog when the user presses Back or Close on
/// `GpxTrimSheet` before saving.
Future<GpxBackAction> showGpxBackGuardDialog({
  required BuildContext context,
  required AppLocalizations l10n,
  required bool isReTrim,
}) async {
  final res = await showDialog<GpxBackAction>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l10n.gpxBackDialogTitle),
      content: Text(
        isReTrim ? l10n.gpxBackDialogBodyReTrim : l10n.gpxBackDialogBodyDraft,
      ),
      actionsAlignment: MainAxisAlignment.end,
      actionsOverflowButtonSpacing: 8,
      actions: [
        TextButton(
          key: const Key('gpx_back_delete_btn'),
          style: TextButton.styleFrom(foregroundColor: AppTheme.crimson),
          onPressed: () => Navigator.of(ctx).pop(GpxBackAction.discard),
          child: Text(
            isReTrim
                ? l10n.gpxBackDiscardChangesBtn
                : l10n.discardGpxConfirmBtn,
          ),
        ),
        OutlinedButton(
          key: const Key('gpx_back_continue_btn'),
          onPressed: () => Navigator.of(ctx).pop(GpxBackAction.continueEditing),
          child: Text(l10n.gpxBackContinueBtn),
        ),
        if (!isReTrim)
          FilledButton(
            key: const Key('gpx_back_keep_draft_btn'),
            onPressed: () => Navigator.of(ctx).pop(GpxBackAction.keepAsDraft),
            child: Text(l10n.gpxBackKeepDraftBtn),
          ),
      ],
    ),
  );
  return res ?? GpxBackAction.continueEditing;
}

/// Confirms permanently discarding an unsaved GPX draft.
Future<bool> showConfirmDiscardGpxDialog({
  required BuildContext context,
  required AppLocalizations l10n,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l10n.discardGpxDialogTitle),
      content: Text(l10n.discardGpxDialogBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('confirm_discard_gpx_btn'),
          style: FilledButton.styleFrom(backgroundColor: AppTheme.crimson),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(l10n.discardGpxConfirmBtn),
        ),
      ],
    ),
  );
  return confirmed == true;
}

/// Confirms deleting an already saved GPX track.
Future<bool> showConfirmDeleteSavedGpxDialog({
  required BuildContext context,
  required AppLocalizations l10n,
  required String trackName,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l10n.gpxHistoryDeleteTitle),
      content: Text(l10n.gpxHistoryDeleteBody(trackName)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('confirm_delete_saved_gpx_btn'),
          style: FilledButton.styleFrom(backgroundColor: AppTheme.crimson),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(l10n.delete),
        ),
      ],
    ),
  );
  return confirmed == true;
}
