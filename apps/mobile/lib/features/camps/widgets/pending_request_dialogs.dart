import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/models/camp_models.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Shows a mandatory confirmation modal before rejecting a pending camp request.
/// Rejecting preserves the user's account and personal details so they can
/// re-enter a different camp code if needed.
Future<bool> confirmRejectPendingUserDialog(
  BuildContext context, {
  required AppUser pendingUser,
  required String campName,
  required AppLocalizations l10n,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l10n.rejectPendingDialogTitle),
      content: Text(
        l10n.rejectPendingDialogBody(
          pendingUser.fullName.isEmpty
              ? pendingUser.email
              : pendingUser.fullName,
          pendingUser.email,
          campName,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('confirm_reject_pending_btn'),
          style: FilledButton.styleFrom(
            backgroundColor: AppTheme.amber,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(l10n.rejectPendingConfirm),
        ),
      ],
    ),
  );
  return result == true;
}

/// Shows a mandatory confirmation modal before an Admin blocks an account
/// (e.g. a camp participant who registered by mistake).
Future<bool> confirmBlockPendingUserDialog(
  BuildContext context, {
  required AppUser pendingUser,
  required AppLocalizations l10n,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l10n.blockPendingDialogTitle),
      content: Text(
        l10n.blockPendingDialogBody(
          pendingUser.fullName.isEmpty
              ? pendingUser.email
              : pendingUser.fullName,
          pendingUser.email,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('confirm_block_pending_btn'),
          style: FilledButton.styleFrom(
            backgroundColor: AppTheme.crimson,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(l10n.blockPendingConfirm),
        ),
      ],
    ),
  );
  return result == true;
}

/// Shows a mandatory confirmation modal before an Admin unblocks a blocked account.
Future<bool> confirmUnblockUserDialog(
  BuildContext context, {
  required AppUser blockedUser,
  required AppLocalizations l10n,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l10n.unblockDialogTitle),
      content: Text(
        l10n.unblockDialogBody(
          blockedUser.fullName.isEmpty
              ? blockedUser.email
              : blockedUser.fullName,
          blockedUser.email,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('confirm_unblock_user_btn'),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(l10n.unblockConfirmBtn),
        ),
      ],
    ),
  );
  return result == true;
}

/// Shows a mandatory confirmation modal before an Admin deletes a blocked user's
/// Firestore profile (explicitly noting that Firebase Auth credentials remain).
Future<bool> confirmDeleteBlockedUserDialog(
  BuildContext context, {
  required AppUser blockedUser,
  required AppLocalizations l10n,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l10n.deleteBlockedDialogTitle),
      content: Text(
        l10n.deleteBlockedDialogBody(
          blockedUser.fullName.isEmpty
              ? blockedUser.email
              : blockedUser.fullName,
          blockedUser.email,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('confirm_delete_blocked_user_btn'),
          style: FilledButton.styleFrom(
            backgroundColor: AppTheme.crimson,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(l10n.deleteBlockedConfirmBtn),
        ),
      ],
    ),
  );
  return result == true;
}
