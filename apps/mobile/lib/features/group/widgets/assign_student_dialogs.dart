import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/models/camp_models.dart';
import '../../../l10n/generated/app_localizations.dart';

Future<({bool confirmed, String? phone})?> showAssignStudentMissingPhoneDialog({
  required BuildContext context,
  required Participant participant,
  required bool isMoving,
  required String phoneFieldLabel,
  required String skipPhoneLabel,
  required AppLocalizations l10n,
}) {
  return showDialog<({bool confirmed, String? phone})>(
    context: context,
    builder: (dCtx) {
      final phoneCtrl = TextEditingController();
      bool skipPhone = false;
      return StatefulBuilder(
        builder: (dCtx, setDialogState) {
          final canConfirm = phoneCtrl.text.trim().isNotEmpty || skipPhone;
          return AlertDialog(
            title: Text('${l10n.phoneWord} · ${participant.fullName}'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (isMoving) ...[
                  Container(
                    padding: const EdgeInsets.all(8),
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: AppTheme.amber.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      l10n.moveFromGroupBody(
                        participant.fullName,
                        participant.currentGroupName!,
                      ),
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.amber,
                      ),
                    ),
                  ),
                ],
                Text(
                  l10n.missingPhonePromptBody,
                  style: Theme.of(dCtx).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('assign_student_phone_input'),
                  controller: phoneCtrl,
                  autofocus: true,
                  keyboardType: TextInputType.phone,
                  onChanged: (val) {
                    setDialogState(() {
                      if (val.trim().isNotEmpty && skipPhone) {
                        skipPhone = false;
                      }
                    });
                  },
                  decoration: InputDecoration(
                    labelText: phoneFieldLabel,
                    prefixIcon: const Icon(Icons.phone_outlined),
                  ),
                ),
                const SizedBox(height: 6),
                CheckboxListTile(
                  key: const Key('assign_student_skip_phone_cb'),
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: skipPhone,
                  onChanged: (v) {
                    setDialogState(() {
                      skipPhone = v ?? false;
                    });
                  },
                  title: Text(
                    skipPhoneLabel,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dCtx).pop(
                  (confirmed: false, phone: null),
                ),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                key: const Key('confirm_assign_student_phone_btn'),
                onPressed: canConfirm
                    ? () => Navigator.of(dCtx).pop((
                          confirmed: true,
                          phone: skipPhone ? null : phoneCtrl.text.trim(),
                        ))
                    : null,
                child: Text(isMoving ? l10n.move : l10n.addToGroupBtn),
              ),
            ],
          );
        },
      );
    },
  );
}

Future<bool?> showMoveStudentGroupDialog({
  required BuildContext context,
  required Participant participant,
  required AppLocalizations l10n,
}) {
  return showDialog<bool>(
    context: context,
    builder: (dCtx) => AlertDialog(
      title: Text(l10n.moveFromGroupTitle),
      content: Text(
        l10n.moveFromGroupBody(
          participant.fullName,
          participant.currentGroupName!,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dCtx).pop(false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dCtx).pop(true),
          child: Text(l10n.move),
        ),
      ],
    ),
  );
}
