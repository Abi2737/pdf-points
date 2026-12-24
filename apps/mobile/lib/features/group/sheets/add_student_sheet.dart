import 'package:flutter/material.dart';
import 'package:flutter_core_ui/flutter_core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/ui/app_modal.dart';
import '../../../domain/models/camp_models.dart';
import '../../../domain/repositories/camp_repository.dart';
import '../widgets/add_missing_student_page.dart';
import '../widgets/assign_student_dialogs.dart';

/// 2-page WoltModalSheet:
/// - Page 0: Search existing camp participants (with move confirmation) + "+ Add new student" button
/// - Page 1: Create a missing student (marked `addedByInstructor: true` for reception)
class AddStudentSheet {
  static Future<void> show({
    required BuildContext context,
    required WidgetRef ref,
    required CampBundle bundle,
    required SkiGroup group,
  }) async {
    final l10n = ref.read(l10nProvider);
    final isKidsCamp = bundle.camp.campType == CampType.kids;
    final phoneFieldLabel =
        isKidsCamp ? l10n.studentParentPhoneLabel : l10n.phoneOptional;
    final skipPhoneLabel = l10n.skipPhoneCheckboxLabel;

    final pageIndexNotifier = ValueNotifier<int>(0);
    final searchNotifier = ValueNotifier<String>('');
    final firstNameCtrl = TextEditingController();
    final lastNameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final commentCtrl = TextEditingController();
    final skipPhoneNotifier = ValueNotifier<bool>(false);
    final savingNewNotifier = ValueNotifier<bool>(false);
    final submittedOnceNotifier = ValueNotifier<bool>(false);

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
          // PAGE 0: Search existing students
          WoltModalSheetPage(
            isTopBarLayerAlwaysVisible: true,
            forceMaxHeight: true,
            topBarTitle: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.addStudentToGroup,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(modalContext).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                Text(
                  '${l10n.groupLabel} ${group.name}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.sprucePrimary,
                  ),
                ),
              ],
            ),
            trailingNavBarWidget: IconButton(
              padding: const EdgeInsets.all(14),
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.of(modalContext).pop(),
            ),
            child: ValueListenableBuilder<String>(
              valueListenable: searchNotifier,
              builder: (ctx, search, _) {
                final candidates = bundle.participants.where((p) {
                  if (p.isInstructor || p.currentGroupId == group.id) {
                    return false;
                  }
                  if (search.trim().isEmpty) return true;
                  return '${p.fullName} ${p.currentGroupName ?? ''}'
                      .toLowerCase()
                      .contains(search.trim().toLowerCase());
                }).toList();

                return Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        key: const Key('add_student_search_input'),
                        autofocus: true,
                        onChanged: (v) => searchNotifier.value = v,
                        decoration: InputDecoration(
                          hintText: l10n.searchParticipant,
                          prefixIcon: const Icon(Icons.search),
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        key: const Key('open_add_missing_student_btn'),
                        icon: const Icon(Icons.person_add_alt_1_outlined),
                        label: AdaptiveLabel(
                          label: l10n.addMissingStudent,
                          compactLabel: l10n.addMissingStudentCompact,
                        ),
                        onPressed: () {
                          final q = search.trim();
                          if (q.isNotEmpty) {
                            final parts = q.split(RegExp(r'\s+'));
                            firstNameCtrl.text = parts.first;
                            lastNameCtrl.text = parts.length > 1
                                ? parts.sublist(1).join(' ')
                                : '';
                          }
                          pageIndexNotifier.value = 1;
                        },
                      ),
                      const SizedBox(height: 10),
                      if (candidates.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          child: Text(
                            l10n.noStudentMatchHint,
                            textAlign: TextAlign.center,
                          ),
                        )
                      else
                        ...List.generate(candidates.length, (idx) {
                          final p = candidates[idx];
                          final hasPhone = (p.phone ?? '').trim().isNotEmpty;
                          final groupSub = p.currentGroupName != null
                              ? '${l10n.currentGroupLabel}: ${p.currentGroupName}'
                              : l10n.unassigned;
                          return Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (idx > 0) const Divider(height: 1),
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  p.fullName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                subtitle: Text(
                                  hasPhone
                                      ? groupSub
                                      : '$groupSub · ${l10n.noPhone}',
                                ),
                                trailing: FilledButton(
                                  key: Key('assign_student_btn_${p.id}'),
                                  style: FilledButton.styleFrom(
                                    minimumSize: const Size(0, 38),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                    ),
                                  ),
                                  onPressed: () async {
                                    final isMoving =
                                        p.currentGroupName != null &&
                                            p.currentGroupName!.isNotEmpty;
                                    String? enteredPhone;

                                    if (!hasPhone) {
                                      final phoneResult =
                                          await showAssignStudentMissingPhoneDialog(
                                        context: ctx,
                                        participant: p,
                                        isMoving: isMoving,
                                        phoneFieldLabel: phoneFieldLabel,
                                        skipPhoneLabel: skipPhoneLabel,
                                        l10n: l10n,
                                      );
                                      if (phoneResult == null ||
                                          !phoneResult.confirmed) {
                                        return;
                                      }
                                      enteredPhone = phoneResult.phone;
                                    } else if (isMoving) {
                                      final ok =
                                          await showMoveStudentGroupDialog(
                                        context: ctx,
                                        participant: p,
                                        l10n: l10n,
                                      );
                                      if (ok != true) return;
                                    }

                                    final currentUser = ref
                                        .read(currentUserProvider)
                                        .valueOrNull;
                                    await ref
                                        .read(groupLiftRepositoryProvider)
                                        .assignParticipantToGroup(
                                          campId: bundle.camp.id,
                                          participantId: p.id,
                                          groupId: group.id,
                                          groupName: group.name,
                                          actorUid: currentUser?.uid ??
                                              group.instructorUid,
                                          actorName: currentUser?.fullName ??
                                              group.instructorName,
                                          phone: enteredPhone,
                                        );
                                    if (modalContext.mounted) {
                                      Navigator.of(modalContext).pop();
                                    }
                                  },
                                  child: Text(l10n.addBtn),
                                ),
                              ),
                            ],
                          );
                        }),
                    ],
                  ),
                );
              },
            ),
          ),
          // PAGE 1: Create missing student (addedByInstructor = true)
          buildAddMissingStudentPage(
            modalContext: modalContext,
            ref: ref,
            bundle: bundle,
            group: group,
            l10n: l10n,
            phoneFieldLabel: phoneFieldLabel,
            skipPhoneLabel: skipPhoneLabel,
            pageIndexNotifier: pageIndexNotifier,
            firstNameCtrl: firstNameCtrl,
            lastNameCtrl: lastNameCtrl,
            phoneCtrl: phoneCtrl,
            commentCtrl: commentCtrl,
            skipPhoneNotifier: skipPhoneNotifier,
            savingNewNotifier: savingNewNotifier,
            submittedOnceNotifier: submittedOnceNotifier,
          ),
        ],
      );
    } finally {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        pageIndexNotifier.dispose();
        searchNotifier.dispose();
        firstNameCtrl.dispose();
        lastNameCtrl.dispose();
        phoneCtrl.dispose();
        commentCtrl.dispose();
        skipPhoneNotifier.dispose();
        savingNewNotifier.dispose();
        submittedOnceNotifier.dispose();
      });
    }
  }
}
