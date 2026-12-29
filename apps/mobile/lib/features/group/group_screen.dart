import 'package:flutter_core_ui/flutter_core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_skeletons.dart';
import '../../domain/logic/camp_logic.dart';
import 'add_lift_sheet.dart';
import 'controllers/group_manage_actions.dart';
import 'controllers/group_screen_helpers.dart';
import 'person_lifts_sheet.dart';
import 'sheets/add_student_sheet.dart';
import 'sheets/create_group_sheet.dart';
import 'whatsapp_summary_sheet.dart';
import 'widgets/group_cards_strip.dart';
import 'widgets/group_day_selector.dart';
import 'widgets/group_empty_state.dart';
import 'widgets/group_header_bar.dart';
import 'widgets/group_roster_section.dart';
import 'widgets/group_transfer_banner.dart';
import 'widgets/person_tile_row.dart';

class GroupScreen extends ConsumerWidget {
  const GroupScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = ref.watch(l10nProvider);
    final isDemo = ref.watch(isDemoModeProvider);
    final isOnline = ref.watch(isOnlineProvider).valueOrNull ?? true;
    final user = ref.watch(currentUserProvider).valueOrNull;
    final bundleAsync = ref.watch(activeCampCoreBundleProvider);
    final selectedDay = ref.watch(effectiveSkiDayProvider);
    final theme = Theme.of(context);

    final primary = AppTheme.accentPrimary(context);
    final onPrimary = AppTheme.onAccentPrimary(context);
    final border = AppTheme.subtleBorder(context);

    return bundleAsync.when(
      loading: () => const Scaffold(
        body: SafeArea(bottom: false, child: GroupScreenSkeleton()),
      ),
      error: (err, _) => Scaffold(
        body: SafeArea(
          child: CenteredInfoMessage(
            icon: Icons.error_outline_rounded,
            iconColor: AppTheme.crimson,
            message: '$err',
          ),
        ),
      ),
      data: (bundle) {
        if (bundle == null || user == null) {
          return Scaffold(
            body: SafeArea(
              child: CenteredInfoMessage(
                icon: Icons.terrain_outlined,
                message: l10n.noCampsYet,
              ),
            ),
          );
        }

        final camp = bundle.camp;
        final instructor = resolveGroupInstructor(bundle, user);
        final group = resolveInstructorGroup(bundle, user, instructor);

        final groupStudents = bundle.participants
            .where((p) =>
                !p.isInstructor &&
                group != null &&
                p.currentGroupId == group.id)
            .toList();

        final allCardBalances = CampLogic.computeCardBalances(
          cards: bundle.cards,
          liftEvents: bundle.liftEvents,
        );
        final myCardBalances = allCardBalances
            .where((c) =>
                c.card.assignedInstructorUid == user.uid ||
                c.card.assignedInstructorUid == instructor.id)
            .toList();

        final dayPts = CampLogic.pointsByPersonForDay(
          liftEvents: bundle.liftEvents,
          day: selectedDay,
        );
        final dayEvents = bundle.liftEvents
            .where((e) => !e.deleted && e.day == selectedDay)
            .toList();

        final guestsToday = resolveGuestsToday(
          bundle: bundle,
          user: user,
          instructor: instructor,
          groupStudents: groupStudents,
          dayEvents: dayEvents,
        );

        final selectedDayIndex = camp.skiDays.indexOf(selectedDay);
        final totalDayLabel = selectedDayIndex >= 0
            ? l10n.totalForDayLabel(selectedDayIndex + 1)
            : l10n.todayTotalLabel;
        final groupDayTotal = (dayPts[instructor.id] ?? 0) +
            groupStudents.fold<int>(0, (sum, st) => sum + (dayPts[st.id] ?? 0)) +
            guestsToday.fold<int>(0, (sum, g) => sum + (dayPts[g.id] ?? 0));

        final statusColor = isDemo
            ? primary
            : (isOnline ? AppTheme.emerald : AppTheme.amber);
        final statusLabel =
            isDemo ? 'Demo' : (isOnline ? 'Online' : 'Offline');

        final pendingNotices = bundle.transferNotices.where(
          (n) =>
              !n.acknowledged &&
              (n.fromInstructorUid == user.uid ||
                  n.fromInstructorUid == instructor.id),
        );

        return Scaffold(
          floatingActionButton: Padding(
            padding: EdgeInsets.only(
              bottom: AppTheme.fabBottomPadding(context),
            ),
            child: FloatingActionButton.extended(
              key: const Key('open_add_lift_btn'),
              heroTag: 'group_add_lift_fab',
              tooltip: l10n.addLift,
              backgroundColor: camp.isLocked
                  ? theme.colorScheme.surfaceContainerHighest
                  : primary,
              foregroundColor: camp.isLocked
                  ? theme.colorScheme.onSurfaceVariant
                  : onPrimary,
              elevation: camp.isLocked ? 0 : 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusFab),
              ),
              onPressed: camp.isLocked
                  ? null
                  : () async {
                      final addedEvents = await AddLiftModal.show(
                        context: context,
                        ref: ref,
                        bundle: bundle,
                        day: selectedDay,
                        instructor: instructor,
                        groupStudents: groupStudents,
                        instructorCardBalances: myCardBalances,
                      );
                      if (addedEvents != null &&
                          addedEvents.isNotEmpty &&
                          context.mounted) {
                        final repo = ref.read(groupLiftRepositoryProvider);
                        final eventIds =
                            addedEvents.map((e) => e.id).toList(growable: false);
                        final undoneMsg = l10n.liftUndoneSnack;
                        var undoTriggered = false;
                        AppSnackBar.instance.showSuccess(
                          l10n.liftSavedForCountSnack(addedEvents.length),
                          duration: const Duration(seconds: 6),
                          actionLabel: l10n.undoBtn,
                          onAction: () async {
                            if (undoTriggered) return;
                            undoTriggered = true;
                            try {
                              await repo.softDeleteLiftEvents(
                                campId: camp.id,
                                eventIds: eventIds,
                                actorUid: user.uid,
                                actorName: user.fullName,
                              );
                              AppSnackBar.instance.showInfo(undoneMsg);
                            } catch (err) {
                              AppSnackBar.instance.showError('$err');
                            }
                          },
                        );
                      }
                    },
              icon: const Icon(Icons.add_rounded, size: 22),
              label: Text(l10n.addLiftFabLabel),
            ),
          ),
          body: SafeArea(
            bottom: false,
            child: ResponsiveContentContainer(
              maxWidth: ScreenBreakpoints.feedMaxWidth,
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  14,
                  10,
                  14,
                  AppTheme.dockClearance(context, extra: 76),
                ),
              children: [
                GroupHeaderBar(
                  campName: camp.name,
                  statusLabel: statusLabel,
                  statusColor: statusColor,
                  title: group != null
                      ? '${l10n.groupLabel} ${group.name}'
                      : instructor.fullName,
                  isLocked: camp.isLocked,
                  l10n: l10n,
                  onReportTap: () => WhatsAppSummarySheet.show(
                    context: context,
                    ref: ref,
                    bundle: bundle,
                    day: selectedDay,
                    instructor: instructor,
                    groupStudents: groupStudents,
                  ),
                  onRenameGroup: (group != null && !camp.isLocked)
                      ? () => showRenameGroupDialog(
                            context: context, ref: ref, campId: camp.id,
                            group: group, actor: user, l10n: l10n,
                          )
                      : null,
                  onChangeGroupPhoto: (group != null && !camp.isLocked)
                      ? () => pickAndUpdateGroupPhoto(
                            context, ref, campId: camp.id, group: group,
                          )
                      : null,
                  onDeleteGroup: (group != null &&
                          !camp.isLocked &&
                          (user.isAdmin ||
                              camp.managerIds.contains(user.uid) ||
                              groupStudents.isEmpty))
                      ? () => confirmAndDeleteGroup(
                            context: context, ref: ref, campId: camp.id,
                            group: group, studentCount: groupStudents.length,
                            actor: user, l10n: l10n,
                          )
                      : null,
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: AppTheme.cardDecoration(context),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (camp.skiDays.isNotEmpty) ...[
                        GroupDaySelector(
                          skiDays: camp.skiDays,
                          selectedDay: selectedDay,
                          l10n: l10n,
                          onSelectDay: (day) {
                            ref.read(selectedSkiDayProvider.notifier).state =
                                day;
                          },
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Divider(height: 1, color: border),
                        ),
                      ],
                      GroupCardsStrip(
                        cardBalances: myCardBalances,
                        groupStudentsCount: groupStudents.length,
                        totalDayLabel: totalDayLabel,
                        groupDayTotal: groupDayTotal,
                        l10n: l10n,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                ...pendingNotices.map(
                  (notice) => GroupTransferBanner(
                    notice: notice,
                    l10n: l10n,
                    onAcknowledge: () {
                      ref
                          .read(groupLiftRepositoryProvider)
                          .acknowledgeTransferNotice(
                            campId: camp.id,
                            noticeId: notice.id,
                          );
                    },
                  ),
                ),
                if (group == null && !camp.isLocked) ...[
                  CreateGroupPromptCard(
                    l10n: l10n,
                    onCreateGroup: () => CreateGroupSheet.show(
                      context: context,
                      ref: ref,
                      bundle: bundle,
                      user: user,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                if (group != null &&
                    group.photoUrl != null &&
                    group.photoUrl!.isNotEmpty) ...[
                  GroupPhotoBanner(
                    photoUrl: group.photoUrl!,
                    l10n: l10n,
                    onTap: camp.isLocked
                        ? null
                        : () => pickAndUpdateGroupPhoto(
                              context,
                              ref,
                              campId: camp.id,
                              group: group,
                            ),
                  ),
                  const SizedBox(height: 10),
                ],
                Container(
                  decoration: AppTheme.cardDecoration(context),
                  clipBehavior: Clip.antiAlias,
                  child: PersonTileRow(
                    person: instructor,
                    photoUrl: user.photoUrl,
                    subtitle: l10n.instructorRole,
                    dayLifts: liftEventsForPersonSorted(
                      dayEvents,
                      instructor.id,
                    ),
                    categoryBadge: 'IN',
                    pointsToday: dayPts[instructor.id] ?? 0,
                    ronToday: ronTotalForPerson(dayEvents, instructor.id),
                    ptsUnit: l10n.ptsUnit,
                    isInstructor: true,
                    onTap: () => PersonLiftsSheet.show(
                      context: context,
                      bundle: bundle,
                      person: instructor,
                      day: selectedDay,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                GroupStudentsRosterSection(
                  bundle: bundle,
                  group: group,
                  groupStudents: groupStudents,
                  selectedDay: selectedDay,
                  dayPts: dayPts,
                  dayEvents: dayEvents,
                  l10n: l10n,
                  onAddGroupPhoto: () {
                    if (group == null) return;
                    pickAndUpdateGroupPhoto(
                      context,
                      ref,
                      campId: camp.id,
                      group: group,
                    );
                  },
                  onAddStudent: () {
                    if (group == null) return;
                    AddStudentSheet.show(
                      context: context,
                      ref: ref,
                      bundle: bundle,
                      group: group,
                    );
                  },
                  onCallPhone: callParticipantPhone,
                ),
                if (guestsToday.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  GroupGuestsRosterSection(
                    bundle: bundle,
                    currentUser: user,
                    guestsToday: guestsToday,
                    selectedDay: selectedDay,
                    dayPts: dayPts,
                    dayEvents: dayEvents,
                    l10n: l10n,
                  ),
                ],
              ],
            ),
            ),
          ),
        );
      },
    );
  }
}
