import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/ui/app_modal.dart';
import '../../../core/ui/validated_form_fields.dart';
import '../../../core/validation/form_validators.dart';
import '../../../domain/models/camp_models.dart';
import '../../../l10n/generated/app_localizations.dart';

Future<({bool confirmed, String? phone})?> showAssignStudentMissingPhoneDialog({
  required BuildContext context,
  required Participant participant,
  required bool isMoving,
  required String phoneFieldLabel,
  required String skipPhoneLabel,
  required AppLocalizations l10n,
}) async {
  final formKey = GlobalKey<FormState>();
  final phoneCtrl = TextEditingController();
  bool skipPhone = false;
  bool submittedOnce = false;

  return showDialog<({bool confirmed, String? phone})>(
    context: context,
    builder: (dCtx) {
      return ModalDisposeScope(
        onDispose: phoneCtrl.dispose,
        child: StatefulBuilder(
          builder: (dCtx, setDialogState) {
            final phoneErr = skipPhone
                ? null
                : FormValidators.validatePhone(
                    phoneCtrl.text,
                    required: true,
                    l10n: l10n,
                  );
            final canConfirm = skipPhone || phoneErr == null;
            return AlertDialog(
              title: Text('${l10n.phoneWord} · ${participant.fullName}'),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  autovalidateMode: AutovalidateMode.disabled,
                  child: Column(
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
                      PhoneWithSkipSection(
                        phoneFieldKey: const Key('assign_student_phone_input'),
                        skipCheckboxKey:
                            const Key('assign_student_skip_phone_cb'),
                        controller: phoneCtrl,
                        skipPhone: skipPhone,
                        phoneFieldLabel: phoneFieldLabel,
                        skipPhoneLabel: skipPhoneLabel,
                        l10n: l10n,
                        autofocus: true,
                        autovalidateMode: submittedOnce
                            ? AutovalidateMode.always
                            : AutovalidateMode.onUserInteraction,
                        textInputAction: TextInputAction.done,
                        onPhoneChanged: (_) => setDialogState(() {}),
                        onSkipChanged: (v) {
                          setDialogState(() => skipPhone = v);
                          if (v) {
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              formKey.currentState?.validate();
                            });
                          }
                        },
                      ),
                    ],
                  ),
                ),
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
                      ? () {
                          setDialogState(() => submittedOnce = true);
                          if (!(formKey.currentState?.validate() ?? false)) {
                            return;
                          }
                          Navigator.of(dCtx).pop((
                            confirmed: true,
                            phone: skipPhone
                                ? null
                                : FormValidators.normalizePhone(phoneCtrl.text),
                          ));
                        }
                      : null,
                  child: Text(isMoving ? l10n.move : l10n.addToGroupBtn),
                ),
              ],
            );
          },
        ),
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
