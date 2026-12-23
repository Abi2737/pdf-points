import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../../domain/models/camp_models.dart';
import '../../../domain/repositories/camp_repository.dart';

Future<void> showEditStudentDetailsDialog(
  BuildContext context,
  WidgetRef ref,
  CampBundle liveBundle,
  Participant livePerson,
) async {
  final l10n = ref.read(l10nProvider);
  final phoneCtrl = TextEditingController(text: livePerson.phone ?? '');
  final commentCtrl = TextEditingController(text: livePerson.comment ?? '');

  final saved = await showDialog<bool>(
    context: context,
    builder: (dCtx) => AlertDialog(
      title: Text('${l10n.editStudentDetails} · ${livePerson.fullName}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('edit_student_phone_input'),
            controller: phoneCtrl,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              labelText: l10n.phoneOptional,
              prefixIcon: const Icon(Icons.phone_outlined),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('edit_student_comment_input'),
            controller: commentCtrl,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: l10n.commentLabel,
              prefixIcon: const Icon(Icons.notes_rounded),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dCtx).pop(false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('confirm_edit_student_btn'),
          onPressed: () => Navigator.of(dCtx).pop(true),
          child: Text(l10n.save),
        ),
      ],
    ),
  );

  if (saved == true) {
    final actor = ref.read(currentUserProvider).valueOrNull;
    await ref.read(groupLiftRepositoryProvider).updateParticipantDetails(
          campId: liveBundle.camp.id,
          participantId: livePerson.id,
          phone: phoneCtrl.text,
          comment: commentCtrl.text,
          actorUid: actor?.uid,
          actorName: actor?.fullName,
        );
  }
  phoneCtrl.dispose();
  commentCtrl.dispose();
}
