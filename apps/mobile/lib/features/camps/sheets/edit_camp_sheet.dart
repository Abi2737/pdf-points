import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/ui/alpine_dropdown_field.dart';
import '../../../core/ui/app_modal.dart';
import '../../../core/validation/form_validators.dart';
import '../../../domain/logic/camp_logic.dart';
import '../../../domain/models/camp_models.dart';
import '../camp_date_range_section.dart';
import '../widgets/camp_form_fields.dart';

Future<void> showEditCampSheet(
  BuildContext context,
  WidgetRef ref, {
  required Camp camp,
  required AppUser adminUser,
}) async {
  final l10n = ref.read(l10nProvider);
  final nameCtrl = TextEditingController(text: camp.name);
  final codeCtrl = TextEditingController(text: camp.joinCode);

  CampType campType = camp.campType;
  bool isLocked = camp.status == CampStatus.locked;
  final initialRange = CampLogic.extractCampDateRange(camp.skiDays);
  DateTime startDate = initialRange.startDate;
  DateTime endDate = initialRange.endDate;
  bool allowDirectInstructorJoin = camp.allowDirectInstructorJoin;
  bool obscureCode = true;
  String? saveError;

  final savingNotifier = ValueNotifier<bool>(false);
  final formTickNotifier = ValueNotifier<int>(0);

  await WoltModalSheet.show<void>(
    context: context,
    useRootNavigator: true,
    modalTypeBuilder: appModalTypeBuilder,
    onModalDismissedWithBarrierTap: () {
      Navigator.of(context, rootNavigator: true).pop();
    },
    pageListBuilder: (modalContext) => [
      WoltModalSheetPage(
        isTopBarLayerAlwaysVisible: true,
        hasSabGradient: false,
        topBarTitle: Text(
          l10n.editCampTitle,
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
          listenable: Listenable.merge([savingNotifier, formTickNotifier]),
          builder: (_, __) {
            final saving = savingNotifier.value;
            final codeError = FormValidators.validateCampInviteCode(
              codeCtrl.text,
              l10n: l10n,
            );
            final canSave = !saving &&
                nameCtrl.text.trim().isNotEmpty &&
                codeError == null &&
                !startDate.isAfter(endDate);
            return AppModalFooterBar(
              child: FilledButton.icon(
                key: const Key('save_camp_edits_btn'),
                onPressed: !canSave
                    ? null
                    : () async {
                        final newName = nameCtrl.text.trim();
                        if (newName.isEmpty) return;
                        final normalizedCode =
                            FormValidators.normalizeCampInviteCode(
                          codeCtrl.text,
                        );
                        final validationErr =
                            FormValidators.validateCampInviteCode(
                          normalizedCode,
                          l10n: l10n,
                        );
                        if (validationErr != null) {
                          saveError = validationErr;
                          formTickNotifier.value++;
                          return;
                        }
                        saveError = null;
                        savingNotifier.value = true;
                        formTickNotifier.value++;
                        try {
                          final skiDays = CampLogic.buildSkiDaysFromRange(
                            startDate,
                            endDate,
                          );
                          final inviteExpiry = CampLogic.defaultInviteExpiry(
                            skiDays,
                          );
                          final nextStatus = isLocked
                              ? CampStatus.locked
                              : CampStatus.active;
                          final updated = camp.copyWith(
                            name: newName,
                            campType: campType,
                            pricingCategory: campType == CampType.kids
                                ? PricingCategory.child
                                : PricingCategory.adult,
                            locationMode: campType == CampType.skiTouring
                                ? 'multi_location'
                                : 'poiana_brasov',
                            status: nextStatus,
                            skiDays: skiDays,
                            joinCode: normalizedCode,
                            allowDirectInstructorJoin:
                                allowDirectInstructorJoin,
                          );
                          await ref.read(campRepositoryProvider).updateCamp(
                                updatedCamp: updated,
                                previousJoinCode: camp.joinCode,
                                inviteExpiresAt: inviteExpiry,
                                adminUser: adminUser,
                              );
                          if (modalContext.mounted) {
                            Navigator.of(modalContext).pop();
                          }
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                behavior: SnackBarBehavior.floating,
                                content: Text(l10n.campUpdatedSnack),
                              ),
                            );
                          }
                        } catch (e) {
                          saveError = e.toString().replaceFirst(
                                'FormatException: ',
                                '',
                              );
                          formTickNotifier.value++;
                        } finally {
                          savingNotifier.value = false;
                        }
                      },
                icon: saving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.check_rounded),
                label: Text(l10n.save),
              ),
            );
          },
        ),
        child: ModalDisposeScope(
          onDispose: () {
            nameCtrl.dispose();
            codeCtrl.dispose();
            savingNotifier.dispose();
            formTickNotifier.dispose();
          },
          child: ValueListenableBuilder<int>(
            valueListenable: formTickNotifier,
            builder: (ctx, _, __) {
              final codeError = FormValidators.validateCampInviteCode(
                codeCtrl.text,
                l10n: l10n,
              );
              return Padding(
                padding: const EdgeInsets.fromLTRB(
                  16,
                  12,
                  16,
                  AppModalFooterBar.contentBottomPadding,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (saveError != null)
                      CampFormErrorBanner(
                        key: const Key('edit_camp_error_banner'),
                        message: saveError!,
                      ),
                    TextField(
                      key: const Key('edit_camp_name_input'),
                      controller: nameCtrl,
                      textCapitalization: TextCapitalization.sentences,
                      inputFormatters: const [
                        CapitalizeFirstLetterInputFormatter(),
                      ],
                      onChanged: (_) {
                        saveError = null;
                        formTickNotifier.value++;
                      },
                      decoration: InputDecoration(
                        labelText: l10n.campNameLabel,
                      ),
                    ),
                    const SizedBox(height: 12),
                    AlpineDropdownField<CampType>(
                      key: const Key('edit_camp_type_dropdown'),
                      value: campType,
                      labelText: l10n.campTypeLabel,
                      items: buildCampTypeDropdownItems(
                        l10n: l10n,
                        labelBuilder: campDetailTypeLabel,
                      ),
                      onChanged: (v) {
                        campType = v;
                        formTickNotifier.value++;
                      },
                    ),
                    const SizedBox(height: 14),
                    CampDateRangeSection(
                      startDate: startDate,
                      endDate: endDate,
                      l10n: l10n,
                      onChanged: (nextStart, nextEnd) {
                        startDate = nextStart;
                        endDate = nextEnd;
                        formTickNotifier.value++;
                      },
                    ),
                    const SizedBox(height: 14),
                    CampInviteCodeField(
                      fieldKey: const Key('edit_camp_code_input'),
                      toggleKey: const Key(
                        'toggle_edit_camp_code_visibility',
                      ),
                      clearKey: const Key('clear_edit_camp_code_btn'),
                      controller: codeCtrl,
                      obscureText: obscureCode,
                      errorText: codeError,
                      l10n: l10n,
                      onChanged: (_) {
                        saveError = null;
                        formTickNotifier.value++;
                      },
                      onToggleObscure: () {
                        obscureCode = !obscureCode;
                        formTickNotifier.value++;
                      },
                      onClear: () {
                        codeCtrl.clear();
                        saveError = null;
                        formTickNotifier.value++;
                      },
                    ),
                    const SizedBox(height: 12),
                    CampToggleCard(
                      switchKey: const Key('edit_camp_locked_switch'),
                      value: isLocked,
                      title: l10n.lockCampToggleTitle,
                      subtitle: l10n.lockCampToggleSubtitle,
                      onChanged: (v) {
                        isLocked = v;
                        formTickNotifier.value++;
                      },
                    ),
                    const SizedBox(height: 12),
                    CampToggleCard(
                      switchKey: const Key('edit_camp_direct_join_switch'),
                      value: allowDirectInstructorJoin,
                      title: l10n.directJoinToggleTitle,
                      subtitle: l10n.directJoinToggleSubtitle,
                      onChanged: (v) {
                        allowDirectInstructorJoin = v;
                        formTickNotifier.value++;
                      },
                    ),
                    if (adminUser.isAdmin) ...[
                      const SizedBox(height: 22),
                      const Divider(),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        key: const Key('delete_camp_btn'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.crimson,
                          side: const BorderSide(color: AppTheme.crimson),
                        ),
                        onPressed: () async {
                          final ok = await showDialog<bool>(
                            context: ctx,
                            builder: (cCtx) => AlertDialog(
                              title: Text(l10n.deleteCampDialogTitle),
                              content: Text(
                                l10n.deleteCampDialogBody(camp.name),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.of(cCtx).pop(false),
                                  child: Text(l10n.cancel),
                                ),
                                FilledButton(
                                  key: const Key('confirm_delete_camp_btn'),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppTheme.crimson,
                                  ),
                                  onPressed: () => Navigator.of(cCtx).pop(true),
                                  child: Text(l10n.delete),
                                ),
                              ],
                            ),
                          );
                          if (ok != true) return;

                          savingNotifier.value = true;
                          try {
                            await ref.read(campRepositoryProvider).deleteCamp(
                                  campId: camp.id,
                                  joinCode: camp.joinCode,
                                );
                            if (ref.read(activeCampIdProvider) == camp.id) {
                              ref.read(activeCampIdProvider.notifier).state =
                                  null;
                              await persistActiveCampId(null);
                            }
                            if (modalContext.mounted) {
                              Navigator.of(modalContext).pop();
                            }
                            if (context.mounted) {
                              context.go('/camps');
                            }
                          } finally {
                            savingNotifier.value = false;
                          }
                        },
                        icon: const Icon(Icons.delete_forever_rounded),
                        label: Text(l10n.deleteCampBtn),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ),
    ],
  );
}
