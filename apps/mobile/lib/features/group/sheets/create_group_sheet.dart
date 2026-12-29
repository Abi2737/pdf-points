import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_core_ui/flutter_core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/ui/app_modal.dart';
import '../../../core/validation/form_validators.dart';
import '../../../domain/models/camp_models.dart';
import '../../../domain/repositories/camp_repository.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../widgets/create_group_camp_step.dart';

/// WoltModalSheet allowing an instructor without a group yet to create their own group
/// (name + optional group photo), optionally preceded by Step 1 (choose LIVE camp)
/// when launched from "My Group" with no active camp selected.
class CreateGroupSheet {
  static Future<void> show({
    required BuildContext context,
    required WidgetRef ref,
    required CampBundle bundle,
    required AppUser user,
  }) =>
      _open(
        context: context,
        ref: ref,
        user: user,
        camps: [bundle.camp],
        initialCamp: bundle.camp,
        includeCampStep: false,
      );

  /// 2-step flow launched from "My Group":
  /// - Step 1: Select LIVE camp ([defaultCamp] preselected when only one is LIVE).
  /// - Step 2: Enter group name + optional photo, then activate that camp.
  static Future<void> showWithCampPicker({
    required BuildContext context,
    required WidgetRef ref,
    required List<Camp> camps,
    required AppUser user,
    Camp? defaultCamp,
  }) {
    if (camps.isEmpty) return Future.value();
    return _open(
      context: context,
      ref: ref,
      user: user,
      camps: camps,
      initialCamp: defaultCamp,
      includeCampStep: true,
    );
  }

  static Future<void> _open({
    required BuildContext context,
    required WidgetRef ref,
    required AppUser user,
    required List<Camp> camps,
    required Camp? initialCamp,
    required bool includeCampStep,
  }) async {
    final l10n = ref.read(l10nProvider);
    final pageIndexNotifier = ValueNotifier<int>(0);
    final selectedCampNotifier = ValueNotifier<Camp?>(initialCamp);
    final nameCtrl = TextEditingController(
      text: FormValidators.normalizeName(user.firstName),
    );
    final photoBytesNotifier = ValueNotifier<Uint8List?>(null);
    final busyNotifier = ValueNotifier<bool>(false);

    try {
      AppSnackBar.instance.clear();
      await WoltModalSheet.show<void>(
        context: context,
        useRootNavigator: true,
        pageIndexNotifier: pageIndexNotifier,
        modalTypeBuilder: appModalTypeBuilder,
        onModalDismissedWithBarrierTap: () {
          Navigator.of(context, rootNavigator: true).pop();
        },
        pageListBuilder: (modalContext) => [
          if (includeCampStep)
            _buildCampPickerPage(
              modalContext: modalContext,
              camps: camps,
              selectedCampNotifier: selectedCampNotifier,
              pageIndexNotifier: pageIndexNotifier,
              l10n: l10n,
            ),
          _buildDetailsPage(
            modalContext: modalContext,
            ref: ref,
            user: user,
            includeCampStep: includeCampStep,
            selectedCampNotifier: selectedCampNotifier,
            pageIndexNotifier: pageIndexNotifier,
            nameCtrl: nameCtrl,
            photoBytesNotifier: photoBytesNotifier,
            busyNotifier: busyNotifier,
            l10n: l10n,
          ),
        ],
      );
    } finally {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        pageIndexNotifier.dispose();
        selectedCampNotifier.dispose();
        nameCtrl.dispose();
        photoBytesNotifier.dispose();
        busyNotifier.dispose();
      });
    }
  }

  static WoltModalSheetPage _buildCampPickerPage({
    required BuildContext modalContext,
    required List<Camp> camps,
    required ValueNotifier<Camp?> selectedCampNotifier,
    required ValueNotifier<int> pageIndexNotifier,
    required AppLocalizations l10n,
  }) {
    return WoltModalSheetPage(
      isTopBarLayerAlwaysVisible: true,
      hasSabGradient: false,
      topBarTitle: Text(
        l10n.createGroupChooseCampTitle,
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
      stickyActionBar: ValueListenableBuilder<Camp?>(
        valueListenable: selectedCampNotifier,
        builder: (_, selected, __) => AppModalFooterBar(
          child: FilledButton.icon(
            key: const Key('create_group_continue_btn'),
            onPressed:
                selected == null ? null : () => pageIndexNotifier.value = 1,
            icon: const Icon(Icons.arrow_forward_rounded),
            label: Text(l10n.createGroupStepContinue),
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          16,
          12,
          16,
          AppModalFooterBar.contentBottomPadding,
        ),
        child: ValueListenableBuilder<Camp?>(
          valueListenable: selectedCampNotifier,
          builder: (_, selected, __) => CreateGroupCampStep(
            camps: camps,
            selectedCamp: selected,
            l10n: l10n,
            onSelect: (c) => selectedCampNotifier.value = c,
          ),
        ),
      ),
    );
  }

  static WoltModalSheetPage _buildDetailsPage({
    required BuildContext modalContext,
    required WidgetRef ref,
    required AppUser user,
    required bool includeCampStep,
    required ValueNotifier<Camp?> selectedCampNotifier,
    required ValueNotifier<int> pageIndexNotifier,
    required TextEditingController nameCtrl,
    required ValueNotifier<Uint8List?> photoBytesNotifier,
    required ValueNotifier<bool> busyNotifier,
    required AppLocalizations l10n,
  }) {
    return WoltModalSheetPage(
      isTopBarLayerAlwaysVisible: true,
      hasSabGradient: false,
      leadingNavBarWidget: includeCampStep
          ? IconButton(
              padding: const EdgeInsets.all(14),
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () => pageIndexNotifier.value = 0,
            )
          : null,
      topBarTitle: ValueListenableBuilder<Camp?>(
        valueListenable: selectedCampNotifier,
        builder: (_, camp, __) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.createMyGroup,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(modalContext).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            if (includeCampStep && camp != null)
              Text(
                camp.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.sprucePrimary,
                ),
              ),
          ],
        ),
      ),
      trailingNavBarWidget: IconButton(
        padding: const EdgeInsets.all(14),
        icon: const Icon(Icons.close),
        onPressed: () => Navigator.of(modalContext).pop(),
      ),
      stickyActionBar: ListenableBuilder(
        listenable:
            Listenable.merge([busyNotifier, nameCtrl, selectedCampNotifier]),
        builder: (_, __) {
          final busy = busyNotifier.value;
          final targetCamp = selectedCampNotifier.value;
          final normalized = FormValidators.normalizeName(nameCtrl.text);
          final canSubmit =
              !busy && targetCamp != null && normalized.length >= 2;
          return AppModalFooterBar(
            child: FilledButton.icon(
              key: const Key('confirm_create_group_btn'),
              onPressed: !canSubmit
                  ? null
                  : () async {
                      busyNotifier.value = true;
                      try {
                        final needsEnroll = (user.isAdmin ||
                                targetCamp.managerIds.contains(user.uid)) &&
                            !targetCamp.instructorIds.contains(user.uid);
                        await ref
                            .read(groupLiftRepositoryProvider)
                            .createSkiGroup(
                              campId: targetCamp.id,
                              name: FormValidators.normalizeName(nameCtrl.text),
                              instructorUid: user.uid,
                              instructorName: user.fullName,
                              photoBytes: photoBytesNotifier.value,
                              instructorUser: user,
                              ensureEnrolled: needsEnroll,
                            );
                        if (includeCampStep) {
                          await selectActiveCamp(ref, targetCamp);
                        }
                        if (modalContext.mounted) {
                          Navigator.of(modalContext).pop();
                        }
                      } catch (e) {
                        AppSnackBar.instance.showError('$e');
                      } finally {
                        busyNotifier.value = false;
                      }
                    },
              icon: busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check_rounded),
              label: Text(l10n.createMyGroup),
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
        child: Form(
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('create_group_name_field'),
                controller: nameCtrl,
                autofocus: !includeCampStep,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: l10n.groupNameLabel,
                  errorMaxLines: 2,
                ),
                validator: (v) {
                  final trimmed = FormValidators.normalizeName(v ?? '');
                  if (trimmed.length < 2) return l10n.valMin2Letters;
                  return null;
                },
              ),
              const SizedBox(height: 14),
              ValueListenableBuilder<Uint8List?>(
                valueListenable: photoBytesNotifier,
                builder: (_, bytes, __) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (bytes != null) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.memory(
                          bytes,
                          height: 140,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    OutlinedButton.icon(
                      onPressed: () async {
                        final picker = ImagePicker();
                        final picked = await picker.pickImage(
                          source: ImageSource.gallery,
                          maxWidth: 1024,
                          imageQuality: 80,
                        );
                        if (picked != null) {
                          photoBytesNotifier.value = await picked.readAsBytes();
                        }
                      },
                      icon: const Icon(Icons.add_a_photo_outlined),
                      label: Text(l10n.groupPhotoLabel),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
