import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_modal.dart';
import '../../domain/logic/camp_logic.dart';
import '../../domain/models/camp_models.dart';
import '../../domain/models/lift_models.dart';
import '../../domain/repositories/camp_repository.dart';
import 'add_lift_sheet.dart';
import 'person_lifts_sheet.dart';
import 'whatsapp_summary_sheet.dart';

class GroupScreen extends ConsumerWidget {
  const GroupScreen({super.key});

  Participant _resolveInstructor(CampBundle bundle, AppUser user) {
    for (final p in bundle.participants) {
      if (p.isInstructor && (p.linkedUserId == user.uid || p.id == user.uid)) {
        return p;
      }
    }
    for (final p in bundle.participants) {
      if (p.isInstructor) return p;
    }
    return Participant(
      id: user.uid,
      firstName: user.firstName,
      lastName: user.lastName,
      phone: user.phone,
      email: user.email,
      isInstructor: true,
      linkedUserId: user.uid,
    );
  }

  SkiGroup? _resolveGroup(CampBundle bundle, AppUser user, Participant instructor) {
    for (final g in bundle.groups) {
      if (g.instructorUid == user.uid) return g;
    }
    if (instructor.currentGroupId != null) {
      for (final g in bundle.groups) {
        if (g.id == instructor.currentGroupId) return g;
      }
    }
    return bundle.groups.isNotEmpty ? bundle.groups.first : null;
  }

  Future<void> _callPhone(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone.trim());
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _showAddStudentModal(
    BuildContext context,
    WidgetRef ref, {
    required CampBundle bundle,
    required SkiGroup group,
  }) async {
    final s = ref.read(stringsProvider);
    final searchNotifier = ValueNotifier<String>('');

    try {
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
            forceMaxHeight: true,
            topBarTitle: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  s.addStudentToGroup,
                  style: Theme.of(modalContext).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                Text(
                  '${s.isRo ? 'Grupa' : 'Group'} ${group.name}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.glacialSky,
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
                  if (p.isInstructor || p.currentGroupId == group.id) return false;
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
                      TextField(
                        autofocus: true,
                        onChanged: (v) => searchNotifier.value = v,
                        decoration: InputDecoration(
                          hintText: s.searchParticipant,
                          prefixIcon: const Icon(Icons.search),
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (candidates.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 28),
                          child: Text(
                            s.isRo
                                ? 'Toți participanții sunt deja în grupa ta sau nu s-a găsit nimic.'
                                : 'No matching participants outside your group.',
                            textAlign: TextAlign.center,
                          ),
                        )
                      else
                        ...List.generate(candidates.length, (idx) {
                          final p = candidates[idx];
                          return Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (idx > 0) const Divider(height: 1),
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  p.fullName,
                                  style: const TextStyle(fontWeight: FontWeight.w700),
                                ),
                                subtitle: p.currentGroupName != null
                                    ? Text(
                                        '${s.isRo ? 'Grupa actuală' : 'Current group'}: ${p.currentGroupName}',
                                      )
                                    : Text(s.isRo ? 'Nealocat' : 'Unassigned'),
                                trailing: FilledButton(
                                  style: FilledButton.styleFrom(
                                    minimumSize: const Size(0, 38),
                                    padding: const EdgeInsets.symmetric(horizontal: 14),
                                  ),
                                  onPressed: () async {
                                    if (p.currentGroupName != null &&
                                        p.currentGroupName!.isNotEmpty) {
                                      final ok = await showDialog<bool>(
                                        context: ctx,
                                        builder: (dCtx) => AlertDialog(
                                          title: Text(s.moveFromGroupTitle),
                                          content: Text(
                                            s.moveFromGroupBody(
                                              p.fullName,
                                              p.currentGroupName!,
                                            ),
                                          ),
                                          actions: [
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.of(dCtx).pop(false),
                                              child: Text(s.cancel),
                                            ),
                                            FilledButton(
                                              onPressed: () =>
                                                  Navigator.of(dCtx).pop(true),
                                              child: Text(s.move),
                                            ),
                                          ],
                                        ),
                                      );
                                      if (ok != true) return;
                                    }
                                    final currentUser =
                                        ref.read(currentUserProvider).valueOrNull;
                                    await ref
                                        .read(campRepositoryProvider)
                                        .assignParticipantToGroup(
                                          campId: bundle.camp.id,
                                          participantId: p.id,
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
                                  },
                                  child: Text(s.isRo ? 'Adaugă' : 'Add'),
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
        ],
      );
    } finally {
      searchNotifier.dispose();
    }
  }

  String _shortDayLabel(String isoDate) {
    final dt = DateTime.tryParse(isoDate);
    if (dt == null) return isoDate;
    const months = [
      'Ian', 'Feb', 'Mar', 'Apr', 'Mai', 'Iun',
      'Iul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${dt.day} ${months[dt.month - 1]}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final isDemo = ref.watch(isDemoModeProvider);
    final isOnline = ref.watch(isOnlineProvider).valueOrNull ?? true;
    final user = ref.watch(currentUserProvider).valueOrNull;
    final bundleAsync = ref.watch(activeCampBundleProvider);
    final selectedDay = ref.watch(effectiveSkiDayProvider);
    final theme = Theme.of(context);

    return bundleAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(title: Text(s.tabGroup)),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (err, _) => Scaffold(
        appBar: AppBar(title: Text(s.tabGroup)),
        body: Center(child: Text('$err')),
      ),
      data: (bundle) {
        if (bundle == null || user == null) {
          return Scaffold(
            appBar: AppBar(title: Text(s.tabGroup)),
            body: Center(child: Text(s.noCampsYet)),
          );
        }

        final camp = bundle.camp;
        final instructor = _resolveInstructor(bundle, user);
        final group = _resolveGroup(bundle, user, instructor);

        final groupStudents = bundle.participants
            .where((p) => !p.isInstructor && group != null && p.currentGroupId == group.id)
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

        final groupStudentIds = groupStudents.map((e) => e.id).toSet();
        final guestIdsToday = <String>{};
        for (final ev in dayEvents) {
          if ((ev.isGuestLift ||
                  (!ev.personIsInstructor && !groupStudentIds.contains(ev.personId))) &&
              (ev.recordedByUid == user.uid || ev.recordedByUid == instructor.id)) {
            guestIdsToday.add(ev.personId);
          }
        }
        final peopleById = {for (final p in bundle.participants) p.id: p};
        final guestsToday = guestIdsToday
            .map((id) => peopleById[id])
            .whereType<Participant>()
            .toList();

        return Scaffold(
          appBar: AppBar(
            flexibleSpace: Container(
              decoration: const BoxDecoration(gradient: AppTheme.headerGradient),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  camp.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  group != null
                      ? '${s.isRo ? 'Grupa' : 'Group'} ${group.name} · ${groupStudents.length} ${s.isRo ? 'elevi' : 'students'}'
                      : instructor.fullName,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: isDemo
                          ? AppTheme.glacialSky.withValues(alpha: 0.92)
                          : (isOnline
                              ? AppTheme.emerald.withValues(alpha: 0.92)
                              : AppTheme.amber.withValues(alpha: 0.95)),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isDemo
                              ? Icons.offline_bolt_rounded
                              : (isOnline
                                  ? Icons.cloud_done_rounded
                                  : Icons.cloud_off_rounded),
                          size: 14,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          isDemo ? 'Demo' : (isOnline ? 'Online' : 'Offline'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: Column(
            children: [
              if (camp.isLocked)
                Container(
                  width: double.infinity,
                  color: AppTheme.crimson,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      const Icon(Icons.lock_rounded, color: Colors.white, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          s.campLocked,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              // Ski day pills
              if (camp.skiDays.isNotEmpty)
                Container(
                  height: 56,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    border: Border(
                      bottom: BorderSide(color: theme.colorScheme.outlineVariant),
                    ),
                  ),
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    itemCount: camp.skiDays.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, idx) {
                      final day = camp.skiDays[idx];
                      final isSelected = day == selectedDay;
                      return ChoiceChip(
                        label: Text(
                          'Z${idx + 1} · ${_shortDayLabel(day)}',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: isSelected ? Colors.white : null,
                          ),
                        ),
                        selected: isSelected,
                        selectedColor: AppTheme.sprucePrimary,
                        showCheckmark: false,
                        onSelected: (_) {
                          ref.read(selectedSkiDayProvider.notifier).state = day;
                        },
                      );
                    },
                  ),
                ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
                  children: [
                    // Persistent in-app transfer notices
                    ...bundle.transferNotices
                        .where((n) =>
                            !n.acknowledged &&
                            (n.fromInstructorUid == user.uid ||
                                n.fromInstructorUid == instructor.id))
                        .map((notice) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Container(
                                key: Key('transfer_notice_${notice.id}'),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppTheme.glacialSky.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: AppTheme.glacialSky.withValues(alpha: 0.40),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: AppTheme.glacialSky,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Icon(
                                        Icons.swap_horiz_rounded,
                                        color: Colors.white,
                                        size: 18,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        s.transferNoticeText(
                                          notice.participantName,
                                          notice.toGroupName ?? '-',
                                          notice.movedByName,
                                        ),
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    FilledButton.tonal(
                                      key: Key('ack_transfer_${notice.id}'),
                                      style: FilledButton.styleFrom(
                                        minimumSize: const Size(0, 36),
                                        padding:
                                            const EdgeInsets.symmetric(horizontal: 12),
                                      ),
                                      onPressed: () {
                                        ref
                                            .read(campRepositoryProvider)
                                            .acknowledgeTransferNotice(
                                              campId: camp.id,
                                              noticeId: notice.id,
                                            );
                                      },
                                      child: Text(s.acknowledgeNotice),
                                    ),
                                  ],
                                ),
                              ),
                            )),
                    // My Physical Cards Balance Strip
                    if (myCardBalances.isNotEmpty) ...[
                      Text(
                        s.myCards,
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: myCardBalances.map((info) {
                          final isChild =
                              info.card.cardType == PricingCategory.child;
                          final typeLabel = isChild ? 'C' : 'A';
                          final accent = info.isLow
                              ? AppTheme.amber
                              : (isChild
                                  ? AppTheme.glacialSky
                                  : AppTheme.sprucePrimary);
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: info.isLow ? 0.16 : 0.10),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: accent.withValues(alpha: 0.42),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: accent,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    typeLabel,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${info.card.serialNumber}: ',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  '${info.estimatedRemaining} ${s.ptsUnit}',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: accent,
                                  ),
                                ),
                                if (info.isLow) ...[
                                  const SizedBox(width: 6),
                                  Icon(
                                    Icons.warning_amber_rounded,
                                    size: 16,
                                    color: accent,
                                  ),
                                ],
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                    ],
                    // Instructor own card
                    _PersonTileCard(
                      person: instructor,
                      subtitle: s.instructorRole,
                      categoryBadge: 'A',
                      pointsToday: dayPts[instructor.id] ?? 0,
                      ronToday: _ronTotal(dayEvents, instructor.id),
                      ptsUnit: s.ptsUnit,
                      isInstructor: true,
                      onTap: () => PersonLiftsSheet.show(
                        context: context,
                        bundle: bundle,
                        person: instructor,
                        day: selectedDay,
                      ),
                    ),
                    const SizedBox(height: 14),
                    // Group Students header + Add student button
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${s.isRo ? 'Elevii grupei' : 'Group Students'} (${groupStudents.length})',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (group != null && !camp.isLocked)
                          TextButton.icon(
                            onPressed: () => _showAddStudentModal(
                              context,
                              ref,
                              bundle: bundle,
                              group: group,
                            ),
                            icon: const Icon(
                              Icons.person_add_outlined,
                              size: 18,
                              color: AppTheme.glacialSky,
                            ),
                            label: Text(
                              s.addStudentToGroup,
                              style: const TextStyle(
                                color: AppTheme.glacialSky,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (groupStudents.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text(
                            s.isRo
                                ? 'Nu ai încă elevi în grupă. Apasă „Adaugă elev în grupă”.'
                                : 'No students in your group yet. Tap "Add Student to Group".',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      )
                    else
                      ...groupStudents.map((st) {
                        final cat = st.effectiveCategory(camp.pricingCategory);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _PersonTileCard(
                            person: st,
                            subtitle: st.phone,
                            categoryBadge: cat == PricingCategory.child ? 'C' : 'A',
                            pointsToday: dayPts[st.id] ?? 0,
                            ronToday: _ronTotal(dayEvents, st.id),
                            ptsUnit: s.ptsUnit,
                            onCall: st.phone != null && st.phone!.trim().isNotEmpty
                                ? () => _callPhone(st.phone!)
                                : null,
                            onTap: () => PersonLiftsSheet.show(
                              context: context,
                              bundle: bundle,
                              person: st,
                              day: selectedDay,
                              canRemoveFromGroup: true,
                            ),
                          ),
                        );
                      }),
                    // Guest lifts recorded today
                    if (guestsToday.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Text(
                        s.isRo
                            ? 'Alți participanți / mutați azi (${guestsToday.length})'
                            : 'Guests / transferred lifts today (${guestsToday.length})',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ...guestsToday.map((g) {
                        final cat = g.effectiveCategory(camp.pricingCategory);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _PersonTileCard(
                            person: g,
                            subtitle:
                                '${s.guestBadge}${g.currentGroupName != null ? ' · ${g.currentGroupName}' : ''}',
                            categoryBadge: cat == PricingCategory.child ? 'C' : 'A',
                            pointsToday: dayPts[g.id] ?? 0,
                            ronToday: _ronTotal(dayEvents, g.id),
                            ptsUnit: s.ptsUnit,
                            isGuest: true,
                            onTap: () => PersonLiftsSheet.show(
                              context: context,
                              bundle: bundle,
                              person: g,
                              day: selectedDay,
                            ),
                          ),
                        );
                      }),
                    ],
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              border: Border(
                top: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
            ),
            child: Row(
              children: [
                OutlinedButton.icon(
                  key: const Key('whatsapp_report_btn'),
                  onPressed: () {
                    WhatsAppSummarySheet.show(
                      context: context,
                      ref: ref,
                      bundle: bundle,
                      day: selectedDay,
                      instructor: instructor,
                      groupStudents: groupStudents,
                    );
                  },
                  icon: const Icon(
                    Icons.chat_outlined,
                    size: 18,
                    color: AppTheme.emerald,
                  ),
                  label: Text(
                    s.isRo ? 'Raport' : 'Report',
                    style: const TextStyle(color: AppTheme.emerald),
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 52),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    side: BorderSide(
                      color: AppTheme.emerald.withValues(alpha: 0.45),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    key: const Key('open_add_lift_btn'),
                    onPressed: camp.isLocked
                        ? null
                        : () async {
                            final added = await AddLiftModal.show(
                              context: context,
                              ref: ref,
                              bundle: bundle,
                              day: selectedDay,
                              instructor: instructor,
                              groupStudents: groupStudents,
                              instructorCardBalances: myCardBalances,
                            );
                            if (added != null && added > 0 && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  behavior: SnackBarBehavior.floating,
                                  margin: const EdgeInsets.fromLTRB(16, 0, 16, 84),
                                  duration: const Duration(seconds: 2),
                                  content: Text(
                                    s.isRo
                                        ? 'Urcare salvată pentru $added persoane ✓'
                                        : 'Lift saved for $added people ✓',
                                  ),
                                ),
                              );
                            }
                          },
                    icon: const Icon(Icons.add_rounded, size: 22),
                    label: Text(s.addLift),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 52),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  double _ronTotal(List<LiftEvent> dayEvents, String personId) {
    return dayEvents
        .where((e) =>
            e.personId == personId && e.pricingMode == LiftPricingMode.directRon)
        .fold<double>(0, (sum, e) => sum + e.directCostRon);
  }
}

class _PersonTileCard extends StatelessWidget {
  final Participant person;
  final String? subtitle;
  final String categoryBadge;
  final int pointsToday;
  final double ronToday;
  final String ptsUnit;
  final bool isInstructor;
  final bool isGuest;
  final VoidCallback? onCall;
  final VoidCallback onTap;

  const _PersonTileCard({
    required this.person,
    this.subtitle,
    required this.categoryBadge,
    required this.pointsToday,
    required this.ronToday,
    required this.ptsUnit,
    this.isInstructor = false,
    this.isGuest = false,
    this.onCall,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isChild = categoryBadge == 'C';
    final accent = isInstructor
        ? AppTheme.sprucePrimary
        : (isGuest
            ? AppTheme.alpineViolet
            : (isChild ? AppTheme.glacialSky : AppTheme.spruceSeed));

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor:
                    isInstructor ? accent : accent.withValues(alpha: 0.14),
                child: Text(
                  isInstructor ? 'IN' : categoryBadge,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: isInstructor ? Colors.white : accent,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      person.fullName,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty)
                      Text(
                        subtitle!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              if (onCall != null)
                IconButton(
                  tooltip: 'Call',
                  icon: const Icon(
                    Icons.phone_outlined,
                    size: 20,
                    color: AppTheme.emerald,
                  ),
                  onPressed: onCall,
                ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                    decoration: BoxDecoration(
                      color: pointsToday > 0
                          ? accent.withValues(alpha: 0.14)
                          : theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$pointsToday $ptsUnit',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: pointsToday > 0
                            ? accent
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  if (ronToday > 0) ...[
                    const SizedBox(height: 4),
                    Text(
                      '+${ronToday.toStringAsFixed(0)} RON',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.emerald,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
