import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

import '../../../core/constants/poiana_constants.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/ui/alpine_dropdown_field.dart';
import '../../../core/ui/app_modal.dart';
import '../../../core/validation/form_validators.dart';
import '../../../domain/logic/camp_logic.dart';
import '../../../domain/models/camp_models.dart';
import '../camp_date_range_section.dart';
import '../widgets/camp_form_fields.dart';

/// Reusable WoltModalSheet to manually create a new camp (Admin & Camp Managers).
Future<void> showCreateCampManuallySheet(
  BuildContext context,
  WidgetRef ref, {
  required AppUser creator,
}) async {
  final l10n = ref.read(l10nProvider);
  final nameCtrl = TextEditingController();
  final codeCtrl = TextEditingController();

  CampType campType = CampType.adultSki;
  final defaultRange = CampLogic.defaultNewCampDateRange();
  DateTime startDate = defaultRange.startDate;
  DateTime endDate = defaultRange.endDate;
  bool allowDirectInstructorJoin = false;
  bool obscureCode = true;
  bool codeTouched = false;
  String? saveError;
  final savingNotifier = ValueNotifier<bool>(false);
  final tickNotifier = ValueNotifier<int>(0);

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
          l10n.createNewCampTitle,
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
          listenable: Listenable.merge([savingNotifier, tickNotifier]),
          builder: (_, __) {
            final saving = savingNotifier.value;
            final codeErr = FormValidators.validateCampInviteCode(
              codeCtrl.text,
              l10n: l10n,
            );
            final canCreate = !saving &&
                nameCtrl.text.trim().isNotEmpty &&
                codeErr == null &&
                !startDate.isAfter(endDate);
            return AppModalFooterBar(
              child: FilledButton.icon(
                key: const Key('confirm_create_manual_camp_btn'),
                onPressed: !canCreate
                    ? null
                    : () async {
                        final code = FormValidators.normalizeCampInviteCode(
                          codeCtrl.text,
                        );
                        final validationErr =
                            FormValidators.validateCampInviteCode(
                          code,
                          l10n: l10n,
                        );
                        if (validationErr != null) {
                          saveError = validationErr;
                          tickNotifier.value++;
                          return;
                        }
                        saveError = null;
                        savingNotifier.value = true;
                        tickNotifier.value++;
                        try {
                          final name = nameCtrl.text.trim();
                          final slug = slugifyCampName(name);
                          final skiDays = CampLogic.buildSkiDaysFromRange(
                            startDate,
                            endDate,
                          );
                          final inviteExpiry = CampLogic.defaultInviteExpiry(
                            skiDays,
                          );
                          final campId =
                              'camp-$slug-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}';

                          final camp = Camp(
                            id: campId,
                            name: name,
                            campCode: slug,
                            joinCode: code,
                            campType: campType,
                            pricingCategory: campType == CampType.kids
                                ? PricingCategory.child
                                : PricingCategory.adult,
                            locationMode: campType == CampType.skiTouring
                                ? 'multi_location'
                                : 'poiana_brasov',
                            skiDays: skiDays,
                            lifts: kPoianaDefaultLifts,
                            pricing: const CampPricingConfig(),
                            instructorIds: [creator.uid],
                            managerIds: [creator.uid],
                            allowDirectInstructorJoin:
                                allowDirectInstructorJoin,
                          );

                          await ref
                              .read(campRepositoryProvider)
                              .createManualCamp(
                                camp: camp,
                                inviteExpiresAt: inviteExpiry,
                                creator: creator,
                              );
                          if (modalContext.mounted) {
                            Navigator.of(modalContext).pop();
                          }
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                behavior: SnackBarBehavior.floating,
                                content: Text(l10n.campCreatedHiddenSnack),
                              ),
                            );
                          }
                        } catch (e) {
                          saveError = e.toString().replaceFirst(
                                'FormatException: ',
                                '',
                              );
                          tickNotifier.value++;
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
                label: Text(l10n.createCampBtn),
              ),
            );
          },
        ),
        child: ModalDisposeScope(
          onDispose: () {
            nameCtrl.dispose();
            codeCtrl.dispose();
            savingNotifier.dispose();
            tickNotifier.dispose();
          },
          child: ValueListenableBuilder<int>(
            valueListenable: tickNotifier,
            builder: (ctx, _, __) {
              final showCodeError = codeTouched || codeCtrl.text.isNotEmpty;
              final codeErr = showCodeError
                  ? FormValidators.validateCampInviteCode(
                      codeCtrl.text,
                      l10n: l10n,
                    )
                  : null;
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
                        key: const Key('create_camp_error_banner'),
                        message: saveError!,
                      ),
                    TextField(
                      key: const Key('create_camp_name_input'),
                      controller: nameCtrl,
                      autofocus: true,
                      textCapitalization: TextCapitalization.sentences,
                      inputFormatters: const [
                        CapitalizeFirstLetterInputFormatter(),
                      ],
                      onChanged: (v) {
                        saveError = null;
                        if (!codeTouched) {
                          final suggested = slugifyCampName(v);
                          codeCtrl.text = suggested.length > 32
                              ? suggested.substring(0, 32)
                              : suggested;
                        }
                        tickNotifier.value++;
                      },
                      decoration: InputDecoration(
                        labelText: l10n.campNameHintLabel,
                      ),
                    ),
                    const SizedBox(height: 12),
                    AlpineDropdownField<CampType>(
                      key: const Key('create_camp_type_dropdown'),
                      value: campType,
                      labelText: l10n.campTypeLabel,
                      items: buildCampTypeDropdownItems(
                        l10n: l10n,
                        labelBuilder: campTypeDisplayLabel,
                      ),
                      onChanged: (v) {
                        campType = v;
                        tickNotifier.value++;
                      },
                    ),
                    const SizedBox(height: 12),
                    CampInviteCodeField(
                      fieldKey: const Key('create_camp_code_input'),
                      toggleKey: const Key(
                        'toggle_create_camp_code_visibility',
                      ),
                      clearKey: const Key('clear_create_camp_code_btn'),
                      controller: codeCtrl,
                      obscureText: obscureCode,
                      errorText: codeErr,
                      l10n: l10n,
                      onChanged: (_) {
                        codeTouched = true;
                        saveError = null;
                        tickNotifier.value++;
                      },
                      onToggleObscure: () {
                        obscureCode = !obscureCode;
                        tickNotifier.value++;
                      },
                      onClear: () {
                        codeCtrl.clear();
                        codeTouched = true;
                        saveError = null;
                        tickNotifier.value++;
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
                        tickNotifier.value++;
                      },
                    ),
                    const SizedBox(height: 12),
                    CampToggleCard(
                      switchKey: const Key('create_camp_direct_join_switch'),
                      value: allowDirectInstructorJoin,
                      title: l10n.directJoinToggleTitle,
                      subtitle: l10n.directJoinToggleSubtitle,
                      onChanged: (v) {
                        allowDirectInstructorJoin = v;
                        tickNotifier.value++;
                      },
                    ),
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
