import 'package:flutter/material.dart';
import 'package:flutter_core_ui/flutter_core_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/ui/app_modal.dart';
import '../../../core/ui/validated_form_fields.dart';
import '../../../core/validation/form_validators.dart';
import '../../../domain/models/camp_models.dart';
import '../../../domain/repositories/auth_repository.dart';
import '../../../l10n/generated/app_localizations.dart';

Future<bool> showEditProfileSheet(
  BuildContext context, {
  required AppUser user,
  required AuthRepository repo,
  required AppLocalizations l10n,
}) async {
  final formKey = GlobalKey<FormState>();
  final firstCtrl = TextEditingController(
    text: FormValidators.normalizeName(user.firstName),
  );
  final lastCtrl = TextEditingController(
    text: FormValidators.normalizeName(user.lastName),
  );
  final phoneCtrl = TextEditingController(text: user.phone ?? '');
  var saving = false;
  var submittedOnce = false;
  String? errorMsg;

  AppSnackBar.instance.clear();
  final updated = await showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetCtx) {
      return ModalDisposeScope(
        onDispose: () {
          firstCtrl.dispose();
          lastCtrl.dispose();
          phoneCtrl.dispose();
        },
        child: StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            return SafeArea(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  18,
                  4,
                  18,
                  MediaQuery.of(sheetCtx).viewInsets.bottom + 20,
                ),
                child: Form(
                key: formKey,
                autovalidateMode: AutovalidateMode.disabled,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.editProfileTitle,
                      style: Theme.of(sheetCtx)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.editProfilePhoneNote,
                      style: Theme.of(sheetCtx).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 14),
                    PersonNameFieldsRow(
                      firstNameKey: const Key('edit_profile_first_name_input'),
                      lastNameKey: const Key('edit_profile_last_name_input'),
                      firstNameController: firstCtrl,
                      lastNameController: lastCtrl,
                      l10n: l10n,
                      autovalidateMode: submittedOnce
                          ? AutovalidateMode.always
                          : AutovalidateMode.onUserInteraction,
                      onFirstNameChanged: (_) => setSheetState(() {}),
                      onLastNameChanged: (_) => setSheetState(() {}),
                    ),
                    const SizedBox(height: 12),
                    PhoneFormField(
                      fieldKey: const Key('edit_profile_phone_input'),
                      controller: phoneCtrl,
                      l10n: l10n,
                      required: true,
                      autovalidateMode: submittedOnce
                          ? AutovalidateMode.always
                          : AutovalidateMode.onUserInteraction,
                      textInputAction: TextInputAction.done,
                      onChanged: (_) => setSheetState(() {}),
                    ),
                    if (errorMsg != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        errorMsg!,
                        style: const TextStyle(
                          color: AppTheme.crimson,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      key: const Key('save_edit_profile_btn'),
                      onPressed: saving
                          ? null
                          : () async {
                              setSheetState(() {
                                submittedOnce = true;
                                errorMsg = null;
                              });
                              if (!formKey.currentState!.validate()) return;
                              setSheetState(() => saving = true);
                              try {
                                await repo.updateSelfProfile(
                                  firstName: FormValidators.normalizeName(
                                    firstCtrl.text,
                                  ),
                                  lastName: FormValidators.normalizeName(
                                    lastCtrl.text,
                                  ),
                                  phone: FormValidators.normalizePhone(
                                    phoneCtrl.text,
                                  ),
                                );
                                if (sheetCtx.mounted) {
                                  Navigator.of(sheetCtx).pop(true);
                                }
                              } on FormatException catch (e) {
                                setSheetState(() {
                                  errorMsg = e.message == 'PHONE_ALREADY_IN_USE'
                                      ? l10n.authErrPhoneInUse
                                      : e.message;
                                  saving = false;
                                });
                              } catch (e) {
                                setSheetState(() {
                                  errorMsg = '$e';
                                  saving = false;
                                });
                              }
                            },
                      icon: saving
                          ? SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppTheme.onAccentPrimary(sheetCtx),
                              ),
                            )
                          : const Icon(Icons.check_rounded),
                      label: Text(l10n.save),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
        ),
      );
    },
  );

  return updated == true;
}
