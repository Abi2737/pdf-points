import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/ui/app_modal.dart';
import '../../../core/ui/validated_form_fields.dart';
import '../../../core/validation/form_validators.dart';
import '../../../domain/models/camp_models.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Page 1 of [PersonLiftsSheet]: full-width WoltModalSheet page to edit a
/// student's phone number and notes without stacking an AlertDialog on top of
/// the bottom sheet.
WoltModalSheetPage buildEditStudentDetailsPage({
  required BuildContext modalContext,
  required ProviderContainer container,
  required String campId,
  required Participant person,
  required AppLocalizations l10n,
  required ValueNotifier<int> pageIndexNotifier,
  required TextEditingController phoneCtrl,
  required TextEditingController commentCtrl,
  required ValueNotifier<bool> savingNotifier,
}) {
  return WoltModalSheetPage(
    isTopBarLayerAlwaysVisible: true,
    hasSabGradient: false,
    leadingNavBarWidget: IconButton(
      key: const Key('edit_student_back_btn'),
      padding: const EdgeInsets.all(14),
      icon: const Icon(Icons.arrow_back_rounded),
      onPressed: () {
        FocusManager.instance.primaryFocus?.unfocus();
        pageIndexNotifier.value = 0;
      },
    ),
    topBarTitle: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          l10n.editStudentDetails,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(modalContext).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        Text(
          person.fullName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: AppTheme.accentPrimary(modalContext),
          ),
        ),
      ],
    ),
    trailingNavBarWidget: IconButton(
      padding: const EdgeInsets.all(14),
      icon: const Icon(Icons.close),
      onPressed: () => Navigator.of(modalContext).pop(),
    ),
    stickyActionBar: ListenableBuilder(
      listenable: Listenable.merge([savingNotifier, phoneCtrl]),
      builder: (ctx, _) {
        final saving = savingNotifier.value;
        final phoneErr = FormValidators.validatePhone(
          phoneCtrl.text,
          required: false,
          l10n: l10n,
        );
        final canSave = !saving && phoneErr == null;
        return AppModalFooterBar(
          child: FilledButton.icon(
            key: const Key('confirm_edit_student_btn'),
            onPressed: !canSave
                ? null
                : () async {
                    FocusManager.instance.primaryFocus?.unfocus();
                    savingNotifier.value = true;
                    try {
                      final actor =
                          container.read(currentUserProvider).valueOrNull;
                      await container
                          .read(groupLiftRepositoryProvider)
                          .updateParticipantDetails(
                            campId: campId,
                            participantId: person.id,
                            phone: FormValidators.normalizePhone(phoneCtrl.text),
                            comment: commentCtrl.text.trim(),
                            actorUid: actor?.uid,
                            actorName: actor?.fullName,
                          );
                      if (modalContext.mounted) {
                        pageIndexNotifier.value = 0;
                      }
                    } finally {
                      savingNotifier.value = false;
                    }
                  },
            icon: saving
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: AppTheme.onAccentPrimary(ctx),
                    ),
                  )
                : const Icon(Icons.check_rounded),
            label: Text(l10n.save),
          ),
        );
      },
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(
        16,
        14,
        16,
        AppModalFooterBar.contentBottomPadding,
      ),
      child: Form(
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PhoneFormField(
              fieldKey: const Key('edit_student_phone_input'),
              controller: phoneCtrl,
              l10n: l10n,
              required: false,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 12),
            StudentNoteFormField(
              fieldKey: const Key('edit_student_comment_input'),
              controller: commentCtrl,
              l10n: l10n,
              minLines: 3,
              maxLines: 4,
              textInputAction: TextInputAction.done,
            ),
          ],
        ),
      ),
    ),
  );
}
