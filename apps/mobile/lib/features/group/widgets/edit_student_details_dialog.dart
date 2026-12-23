import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/ui/validated_form_fields.dart';
import '../../../core/validation/form_validators.dart';
import '../../../domain/models/camp_models.dart';
import '../../../domain/repositories/camp_repository.dart';

Future<void> showEditStudentDetailsDialog(
  BuildContext context,
  WidgetRef ref,
  CampBundle liveBundle,
  Participant livePerson,
) async {
  final l10n = ref.read(l10nProvider);
  final formKey = GlobalKey<FormState>();
  final phoneCtrl = TextEditingController(text: livePerson.phone ?? '');
  final commentCtrl = TextEditingController(text: livePerson.comment ?? '');
  bool submittedOnce = false;

  final saved = await showDialog<bool>(
    context: context,
    builder: (dCtx) => StatefulBuilder(
      builder: (dCtx, setDialogState) {
        final phoneErr = FormValidators.validatePhone(
          phoneCtrl.text,
          required: false,
          l10n: l10n,
        );
        return AlertDialog(
          title: Text('${l10n.editStudentDetails} · ${livePerson.fullName}'),
          content: Form(
            key: formKey,
            autovalidateMode: AutovalidateMode.disabled,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                PhoneFormField(
                  fieldKey: const Key('edit_student_phone_input'),
                  controller: phoneCtrl,
                  l10n: l10n,
                  required: false,
                  autovalidateMode: submittedOnce
                      ? AutovalidateMode.always
                      : AutovalidateMode.onUserInteraction,
                  onChanged: (_) => setDialogState(() {}),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('edit_student_comment_input'),
                  controller: commentCtrl,
                  maxLines: 2,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    labelText: l10n.commentLabel,
                    prefixIcon: const Icon(Icons.notes_rounded),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dCtx).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              key: const Key('confirm_edit_student_btn'),
              onPressed: phoneErr != null
                  ? null
                  : () {
                      setDialogState(() => submittedOnce = true);
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      Navigator.of(dCtx).pop(true);
                    },
              child: Text(l10n.save),
            ),
          ],
        );
      },
    ),
  );

  if (saved == true) {
    final actor = ref.read(currentUserProvider).valueOrNull;
    await ref.read(groupLiftRepositoryProvider).updateParticipantDetails(
          campId: liveBundle.camp.id,
          participantId: livePerson.id,
          phone: FormValidators.normalizePhone(phoneCtrl.text),
          comment: commentCtrl.text.trim(),
          actorUid: actor?.uid,
          actorName: actor?.fullName,
        );
  }
  phoneCtrl.dispose();
  commentCtrl.dispose();
}
