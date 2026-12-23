import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/ui/app_modal.dart';
import '../../../core/ui/validated_form_fields.dart';
import '../../../core/validation/form_validators.dart';
import '../../../domain/models/camp_models.dart';
import '../../../domain/repositories/camp_repository.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Page 1 of [AddStudentSheet]: create a missing camp student marked
/// `addedByInstructor: true`, sharing the same person-name and phone
/// validation rules as Register / Edit Profile.
WoltModalSheetPage buildAddMissingStudentPage({
  required BuildContext modalContext,
  required WidgetRef ref,
  required CampBundle bundle,
  required SkiGroup group,
  required AppLocalizations l10n,
  required String phoneFieldLabel,
  required String skipPhoneLabel,
  required ValueNotifier<int> pageIndexNotifier,
  required TextEditingController firstNameCtrl,
  required TextEditingController lastNameCtrl,
  required TextEditingController phoneCtrl,
  required TextEditingController commentCtrl,
  required ValueNotifier<bool> skipPhoneNotifier,
  required ValueNotifier<bool> savingNewNotifier,
  required ValueNotifier<bool> submittedOnceNotifier,
}) {
  return WoltModalSheetPage(
    isTopBarLayerAlwaysVisible: true,
    hasSabGradient: false,
    leadingNavBarWidget: IconButton(
      padding: const EdgeInsets.all(14),
      icon: const Icon(Icons.arrow_back_rounded),
      onPressed: () => pageIndexNotifier.value = 0,
    ),
    topBarTitle: Text(
      l10n.newCampStudentTitle,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(modalContext).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
    ),
    trailingNavBarWidget: IconButton(
      padding: const EdgeInsets.all(14),
      icon: const Icon(Icons.close),
      onPressed: () => Navigator.of(modalContext).pop(),
    ),
    stickyActionBar: ListenableBuilder(
      listenable: Listenable.merge([
        savingNewNotifier,
        firstNameCtrl,
        lastNameCtrl,
        phoneCtrl,
        skipPhoneNotifier,
      ]),
      builder: (_, __) {
        final busy = savingNewNotifier.value;
        final skip = skipPhoneNotifier.value;
        final firstErr = FormValidators.validatePersonName(
          firstNameCtrl.text,
          isFirstName: true,
          l10n: l10n,
        );
        final lastErr = FormValidators.validatePersonName(
          lastNameCtrl.text,
          isFirstName: false,
          l10n: l10n,
        );
        final phoneErr = skip
            ? null
            : FormValidators.validatePhone(
                phoneCtrl.text,
                required: true,
                l10n: l10n,
              );
        final canSave =
            !busy && firstErr == null && lastErr == null && phoneErr == null;
        return AppModalFooterBar(
          child: FilledButton.icon(
            key: const Key('save_missing_student_btn'),
            onPressed: !canSave
                ? null
                : () async {
                    submittedOnceNotifier.value = true;
                    savingNewNotifier.value = true;
                    try {
                      final currentUser =
                          ref.read(currentUserProvider).valueOrNull;
                      await ref
                          .read(groupLiftRepositoryProvider)
                          .addParticipantByInstructor(
                            campId: bundle.camp.id,
                            firstName: FormValidators.normalizeName(
                              firstNameCtrl.text,
                            ),
                            lastName: FormValidators.normalizeName(
                              lastNameCtrl.text,
                            ),
                            phone: skip
                                ? ''
                                : FormValidators.normalizePhone(
                                    phoneCtrl.text,
                                  ),
                            comment: commentCtrl.text.trim(),
                            groupId: group.id,
                            groupName: group.name,
                            actorUid:
                                currentUser?.uid ?? group.instructorUid,
                            actorName:
                                currentUser?.fullName ?? group.instructorName,
                          );
                      if (modalContext.mounted) {
                        Navigator.of(modalContext).pop();
                      }
                    } finally {
                      savingNewNotifier.value = false;
                    }
                  },
            icon: const Icon(Icons.check_rounded),
            label: Text(l10n.save),
          ),
        );
      },
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(
        16,
        12,
        16,
        AppModalFooterBar.contentBottomPadding,
      ),
      child: ListenableBuilder(
        listenable: Listenable.merge([
          skipPhoneNotifier,
          submittedOnceNotifier,
        ]),
        builder: (_, __) {
          final skip = skipPhoneNotifier.value;
          final validateMode = submittedOnceNotifier.value
              ? AutovalidateMode.always
              : AutovalidateMode.onUserInteraction;
          return Form(
            autovalidateMode: AutovalidateMode.disabled,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.amber.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    l10n.addedByInstructorNotice(l10n.addedByInstructorBadge),
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.amber,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                PersonNameFieldsRow(
                  firstNameKey: const Key('new_student_first_name'),
                  lastNameKey: const Key('new_student_last_name'),
                  firstNameController: firstNameCtrl,
                  lastNameController: lastNameCtrl,
                  l10n: l10n,
                  autofocusFirstName: firstNameCtrl.text.trim().isEmpty,
                  autovalidateMode: validateMode,
                ),
                const SizedBox(height: 10),
                PhoneWithSkipSection(
                  phoneFieldKey: const Key('new_student_phone'),
                  skipCheckboxKey: const Key('new_student_skip_phone_cb'),
                  controller: phoneCtrl,
                  skipPhone: skip,
                  phoneFieldLabel: phoneFieldLabel,
                  skipPhoneLabel: skipPhoneLabel,
                  l10n: l10n,
                  autovalidateMode: validateMode,
                  onPhoneChanged: (_) {},
                  onSkipChanged: (v) => skipPhoneNotifier.value = v,
                ),
                const SizedBox(height: 6),
                TextFormField(
                  key: const Key('new_student_comment'),
                  controller: commentCtrl,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    labelText: l10n.commentLabel,
                    prefixIcon: const Icon(Icons.notes_rounded),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    ),
  );
}
