import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/ui/app_modal.dart';
import '../../../core/validation/form_validators.dart';
import '../../../domain/models/camp_models.dart';
import '../../../domain/repositories/camp_repository.dart';

/// WoltModalSheet allowing an instructor without a group yet to create their own group
/// (name + optional group photo), preserving the v1 workflow.
class CreateGroupSheet {
  static Future<void> show({
    required BuildContext context,
    required WidgetRef ref,
    required CampBundle bundle,
    required AppUser user,
  }) async {
    final l10n = ref.read(l10nProvider);
    final nameCtrl = TextEditingController(
      text: FormValidators.normalizeName(user.firstName),
    );
    final photoBytesNotifier = ValueNotifier<Uint8List?>(null);
    final busyNotifier = ValueNotifier<bool>(false);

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
            l10n.createMyGroup,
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
            listenable: Listenable.merge([busyNotifier, nameCtrl]),
            builder: (_, __) {
              final busy = busyNotifier.value;
              final normalized = FormValidators.normalizeName(nameCtrl.text);
              final canSubmit = !busy && normalized.length >= 2;
              return AppModalFooterBar(
                child: FilledButton.icon(
                  key: const Key('confirm_create_group_btn'),
                  onPressed: !canSubmit
                      ? null
                      : () async {
                          busyNotifier.value = true;
                          try {
                            await ref
                                .read(groupLiftRepositoryProvider)
                                .createSkiGroup(
                                  campId: bundle.camp.id,
                                  name: FormValidators.normalizeName(
                                    nameCtrl.text,
                                  ),
                                  instructorUid: user.uid,
                                  instructorName: user.fullName,
                                  photoBytes: photoBytesNotifier.value,
                                );
                            if (modalContext.mounted) {
                              Navigator.of(modalContext).pop();
                            }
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
          child: ModalDisposeScope(
            onDispose: () {
              nameCtrl.dispose();
              photoBytesNotifier.dispose();
              busyNotifier.dispose();
            },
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
                      key: const Key('create_group_name_input'),
                      controller: nameCtrl,
                      autofocus: true,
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
                                photoBytesNotifier.value =
                                    await picked.readAsBytes();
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
          ),
        ),
      ],
    );
  }
}
