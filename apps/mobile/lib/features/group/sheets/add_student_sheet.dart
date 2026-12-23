import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/ui/app_modal.dart';
import '../../../domain/models/camp_models.dart';
import '../../../domain/repositories/camp_repository.dart';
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
    final firstNameNotifier = ValueNotifier<String>('');
    String lastName = '';
    final phoneNotifier = ValueNotifier<String>('');
    final skipPhoneNotifier = ValueNotifier<bool>(false);
    String comment = '';
    final savingNewNotifier = ValueNotifier<bool>(false);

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
                      icon: const Icon(Icons.person_add_alt_1_rounded),
                      label: Text(l10n.addMissingStudent),
                      onPressed: () {
                        final q = search.trim();
                        if (q.isNotEmpty) {
                          final parts = q.split(RegExp(r'\s+'));
                          firstNameNotifier.value = parts.first;
                          lastName =
                              parts.length > 1 ? parts.sublist(1).join(' ') : '';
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
                                    final ok = await showMoveStudentGroupDialog(
                                      context: ctx,
                                      participant: p,
                                      l10n: l10n,
                                    );
                                    if (ok != true) return;
                                  }

                                  final currentUser =
                                      ref.read(currentUserProvider).valueOrNull;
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
        WoltModalSheetPage(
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
              firstNameNotifier,
              phoneNotifier,
              skipPhoneNotifier,
            ]),
            builder: (_, __) {
              final busy = savingNewNotifier.value;
              final fn = firstNameNotifier.value.trim();
              final ph = phoneNotifier.value.trim();
              final skip = skipPhoneNotifier.value;
              final canSave =
                  !busy && fn.isNotEmpty && (ph.isNotEmpty || skip);
              return AppModalFooterBar(
                child: FilledButton.icon(
                  key: const Key('save_missing_student_btn'),
                  onPressed: !canSave
                      ? null
                      : () async {
                          savingNewNotifier.value = true;
                          try {
                            final currentUser =
                                ref.read(currentUserProvider).valueOrNull;
                            await ref
                                .read(groupLiftRepositoryProvider)
                                .addParticipantByInstructor(
                                  campId: bundle.camp.id,
                                  firstName: fn,
                                  lastName: lastName.trim(),
                                  phone: skip ? '' : ph,
                                  comment: comment,
                                  groupId: group.id,
                                  groupName: group.name,
                                  actorUid:
                                      currentUser?.uid ?? group.instructorUid,
                                  actorName: currentUser?.fullName ??
                                      group.instructorName,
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
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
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
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        key: const Key('new_student_first_name'),
                        initialValue: firstNameNotifier.value,
                        autofocus: true,
                        textCapitalization: TextCapitalization.words,
                        onChanged: (v) => firstNameNotifier.value = v,
                        decoration: InputDecoration(labelText: l10n.firstName),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        key: const Key('new_student_last_name'),
                        initialValue: lastName,
                        textCapitalization: TextCapitalization.words,
                        onChanged: (v) => lastName = v,
                        decoration: InputDecoration(labelText: l10n.lastName),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextFormField(
                  key: const Key('new_student_phone'),
                  initialValue: phoneNotifier.value,
                  onChanged: (v) {
                    phoneNotifier.value = v;
                    if (v.trim().isNotEmpty && skipPhoneNotifier.value) {
                      skipPhoneNotifier.value = false;
                    }
                  },
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: phoneFieldLabel,
                    prefixIcon: const Icon(Icons.phone_outlined),
                  ),
                ),
                const SizedBox(height: 4),
                ValueListenableBuilder<bool>(
                  valueListenable: skipPhoneNotifier,
                  builder: (_, skip, __) => CheckboxListTile(
                    key: const Key('new_student_skip_phone_cb'),
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: skip,
                    onChanged: (v) => skipPhoneNotifier.value = v ?? false,
                    title: Text(
                      skipPhoneLabel,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  initialValue: comment,
                  onChanged: (v) => comment = v,
                  decoration: InputDecoration(
                    labelText: l10n.commentLabel,
                    prefixIcon: const Icon(Icons.notes_rounded),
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
