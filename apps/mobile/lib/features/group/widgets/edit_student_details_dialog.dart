import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/ui/app_modal.dart';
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

  final result = await showDialog<({String phone, String comment})>(
    context: context,
    builder: (dCtx) => ModalDisposeScope(
      onDispose: () {
        phoneCtrl.dispose();
        commentCtrl.dispose();
      },
      child: StatefulBuilder(
        builder: (dCtx, setDialogState) {
          final phoneErr = FormValidators.validatePhone(
            phoneCtrl.text,
            required: false,
            l10n: l10n,
          );
          return AlertDialog(
            title: Text('${l10n.editStudentDetails} · ${livePerson.fullName}'),
            content: SingleChildScrollView(
              child: Form(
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
                    StudentNoteFormField(
                      fieldKey: const Key('edit_student_comment_input'),
                      controller: commentCtrl,
                      l10n: l10n,
                      maxLines: 2,
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dCtx).pop(),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                key: const Key('confirm_edit_student_btn'),
                onPressed: phoneErr != null
                    ? null
                    : () {
                        setDialogState(() => submittedOnce = true);
                        if (!(formKey.currentState?.validate() ?? false)) return;
                        Navigator.of(dCtx).pop((
                          phone: FormValidators.normalizePhone(phoneCtrl.text),
                          comment: commentCtrl.text.trim(),
                        ));
                      },
                child: Text(l10n.save),
              ),
            ],
          );
        },
      ),
    ),
  );

  if (result != null) {
    final actor = ref.read(currentUserProvider).valueOrNull;
    await ref.read(groupLiftRepositoryProvider).updateParticipantDetails(
          campId: liveBundle.camp.id,
          participantId: livePerson.id,
          phone: result.phone,
          comment: result.comment,
          actorUid: actor?.uid,
          actorName: actor?.fullName,
        );
  }
}
