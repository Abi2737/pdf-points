import 'package:flutter_core_ui/flutter_core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../../domain/models/camp_models.dart';
import '../account_status_badge.dart';

Future<void> showManageCampManagersSheet(
  BuildContext context,
  WidgetRef ref, {
  required Camp camp,
  required AppUser actor,
}) async {
  final l10n = ref.read(l10nProvider);
  List<AppUser> users;
  try {
    final fetched = await ref.read(userAdminRepositoryProvider).listAllUsers();
    users = fetched
        .where((u) =>
            (u.active && !u.blocked && !u.deactivated) ||
            camp.managerIds.contains(u.uid))
        .toList();
  } catch (e) {
    if (context.mounted) {
      AppSnackBar.instance.showError('$e');
    }
    return;
  }

  if (!context.mounted) return;
  final selectedUids = Set<String>.from(camp.managerIds);
  bool saving = false;

  AppSnackBar.instance.clear();
  await showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetCtx) {
      return StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          return SafeArea(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(sheetCtx).size.height * 0.78,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.campManagersSheetTitle,
                          style:
                              Theme.of(sheetCtx).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.campManagersSheetSubtitle,
                          style: Theme.of(sheetCtx).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: users.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, idx) {
                        final u = users[idx];
                        final checked = selectedUids.contains(u.uid);
                        final isOnlyManagerSelf = !actor.isAdmin &&
                            u.uid == actor.uid &&
                            selectedUids.length <= 1;
                        return CheckboxListTile(
                          value: checked,
                          onChanged: (saving || isOnlyManagerSelf)
                              ? null
                              : (v) {
                                  setSheetState(() {
                                    if (v == true) {
                                      selectedUids.add(u.uid);
                                    } else {
                                      selectedUids.remove(u.uid);
                                    }
                                  });
                                },
                          title: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  u.fullName,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (!u.active || u.blocked) ...[
                                const SizedBox(width: 6),
                                AccountStatusWarningButton(
                                  linkedUser: u,
                                  currentActor: actor,
                                ),
                              ],
                            ],
                          ),
                          subtitle: Text(
                            '${u.email} · ${u.isAdmin ? l10n.roleAdminBadge : (u.isCampManager ? l10n.roleManagerBadge : l10n.roleInstructorBadge)}',
                          ),
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: FilledButton.icon(
                      key: const Key('save_camp_managers_btn'),
                      onPressed: saving
                          ? null
                          : () async {
                              setSheetState(() => saving = true);
                              try {
                                // Ensure co-managers are also enrolled in instructorIds so they can lead a group if needed
                                final nextInstructors = {
                                  ...camp.instructorIds,
                                  ...selectedUids,
                                }.toList();
                                await ref
                                    .read(campRepositoryProvider)
                                    .updateCamp(
                                      updatedCamp: camp.copyWith(
                                        managerIds: selectedUids.toList(),
                                        instructorIds: nextInstructors,
                                      ),
                                      previousJoinCode: camp.joinCode,
                                      adminUser: actor,
                                    );
                                if (sheetCtx.mounted) {
                                  Navigator.of(sheetCtx).pop();
                                }
                              } finally {
                                if (sheetCtx.mounted) {
                                  setSheetState(() => saving = false);
                                }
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
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}
