import 'package:flutter/material.dart';
import 'package:flutter_core_ui/flutter_core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/validation/form_validators.dart';
import '../../../domain/models/camp_models.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Opens a validated dialog to rename [group] in [campId].
Future<void> showRenameGroupDialog({
  required BuildContext context,
  required WidgetRef ref,
  required String campId,
  required SkiGroup group,
  required AppUser actor,
  required AppLocalizations l10n,
}) async {
  final ctrl = TextEditingController(text: group.name);
  final formKey = GlobalKey<FormState>();

  try {
    final confirmedName = await showDialog<String>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(l10n.renameGroupDialogTitle),
        content: Form(
          key: formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: TextFormField(
            key: const Key('rename_group_name_field'),
            controller: ctrl,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: l10n.groupNameLabel,
              errorMaxLines: 2,
            ),
            validator: (v) {
              final normalized = FormValidators.normalizeName(v ?? '');
              if (normalized.length < 2) return l10n.valMin2Letters;
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const Key('confirm_rename_group_btn'),
            onPressed: () {
              if (!(formKey.currentState?.validate() ?? false)) return;
              Navigator.of(dialogCtx).pop(
                FormValidators.normalizeName(ctrl.text),
              );
            },
            child: Text(l10n.save),
          ),
        ],
      ),
    );

    if (confirmedName == null ||
        confirmedName == group.name ||
        !context.mounted) {
      return;
    }

    await ref.read(groupLiftRepositoryProvider).renameSkiGroup(
          campId: campId,
          groupId: group.id,
          newName: confirmedName,
          actorUid: actor.uid,
          actorName: actor.fullName,
        );
    AppSnackBar.instance.showSuccess(l10n.groupRenamedSnack(confirmedName));
  } catch (e) {
    AppSnackBar.instance.showError('$e');
  } finally {
    WidgetsBinding.instance.addPostFrameCallback((_) => ctrl.dispose());
  }
}

/// Prompts for confirmation before deleting [group] and shows an Undo SnackBar
/// that can restore the group and re-assign all affected participants.
Future<bool> confirmAndDeleteGroup({
  required BuildContext context,
  required WidgetRef ref,
  required String campId,
  required SkiGroup group,
  required int studentCount,
  required AppUser actor,
  required AppLocalizations l10n,
}) async {
  final body = studentCount > 0
      ? l10n.deleteGroupWithStudentsBody(studentCount)
      : l10n.deleteGroupEmptyBody;

  final ok = await showDialog<bool>(
    context: context,
    builder: (dialogCtx) => AlertDialog(
      title: Text(l10n.deleteGroupDialogTitle(group.name)),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogCtx).pop(false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('confirm_delete_group_btn'),
          style: FilledButton.styleFrom(backgroundColor: AppTheme.crimson),
          onPressed: () => Navigator.of(dialogCtx).pop(true),
          child: Text(l10n.deleteGroupAction),
        ),
      ],
    ),
  );
  if (ok != true || !context.mounted) return false;

  final repo = ref.read(groupLiftRepositoryProvider);
  try {
    final affectedIds = await repo.deleteSkiGroup(
      campId: campId,
      groupId: group.id,
      actorUid: actor.uid,
      actorName: actor.fullName,
    );
    var undoTriggered = false;
    final restoredMsg = l10n.groupRestoredSnack(group.name);
    AppSnackBar.instance.showInfo(
      l10n.groupDeletedSnack(group.name),
      duration: const Duration(seconds: 6),
      actionLabel: l10n.undoBtn,
      onAction: () async {
        if (undoTriggered) return;
        undoTriggered = true;
        try {
          await repo.restoreSkiGroup(
            campId: campId,
            group: group,
            memberParticipantIds: affectedIds,
            actorUid: actor.uid,
            actorName: actor.fullName,
          );
          AppSnackBar.instance.showSuccess(restoredMsg);
        } catch (e) {
          AppSnackBar.instance.showError('$e');
        }
      },
    );
    return true;
  } catch (e) {
    AppSnackBar.instance.showError('$e');
    return false;
  }
}
