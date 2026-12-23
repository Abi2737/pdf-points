import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/models/camp_models.dart';
import '../../../l10n/generated/app_localizations.dart';

Future<bool> confirmDeactivateUserDialog(
  BuildContext context, {
  required AppUser user,
  required AppLocalizations l10n,
}) async {
  final name = user.fullName.isEmpty ? user.email : user.fullName;
  final ok = await showDialog<bool>(
    context: context,
    builder: (cCtx) => AlertDialog(
      title: Text(l10n.deactivateAccountTitle),
      content: Text(l10n.deactivateAccountBody(name)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(cCtx).pop(false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('confirm_deactivate_user_btn'),
          style: FilledButton.styleFrom(
            backgroundColor: AppTheme.amber,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.of(cCtx).pop(true),
          child: Text(l10n.deactivateBtn),
        ),
      ],
    ),
  );
  return ok == true;
}

Future<bool> confirmReactivateUserDialog(
  BuildContext context, {
  required AppUser user,
  required AppLocalizations l10n,
}) async {
  final name = user.fullName.isEmpty ? user.email : user.fullName;
  final ok = await showDialog<bool>(
    context: context,
    builder: (cCtx) => AlertDialog(
      title: Text(l10n.reactivateDialogTitle),
      content: Text(l10n.reactivateDialogBody(name, user.email)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(cCtx).pop(false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('confirm_reactivate_user_btn'),
          onPressed: () => Navigator.of(cCtx).pop(true),
          child: Text(l10n.reactivateConfirmBtn),
        ),
      ],
    ),
  );
  return ok == true;
}
