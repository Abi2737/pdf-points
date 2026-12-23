import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/ui/app_modal.dart';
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
    String groupName = user.firstName;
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
          stickyActionBar: ValueListenableBuilder<bool>(
            valueListenable: busyNotifier,
            builder: (_, busy, __) => AppModalFooterBar(
              child: FilledButton.icon(
                key: const Key('confirm_create_group_btn'),
                onPressed: busy
                    ? null
                    : () async {
                        final name = groupName.trim();
                        if (name.isEmpty) return;
                        busyNotifier.value = true;
                        try {
                          await ref
                              .read(groupLiftRepositoryProvider)
                              .createSkiGroup(
                                campId: bundle.camp.id,
                                name: name,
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
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  key: const Key('create_group_name_input'),
                  initialValue: groupName,
                  autofocus: true,
                  onChanged: (v) => groupName = v,
                  decoration: InputDecoration(labelText: l10n.groupNameLabel),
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
      ],
    );
  }
}
