import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_modal.dart';
import '../../domain/logic/camp_logic.dart';
import '../../domain/models/camp_models.dart';
import '../../domain/models/lift_models.dart';
import '../../domain/repositories/camp_repository.dart';
import 'widgets/edit_student_details_page.dart';
import 'widgets/person_lift_event_tile.dart';

/// 2-page WoltModalSheet for a participant:
/// - Page 0: Lifts for the selected day, creator/note badges, and actions
/// - Page 1: Full-width editor for phone & notes (no cramped stacked AlertDialog)
class PersonLiftsSheet {
  static Future<void> show({
    required BuildContext context,
    required CampBundle bundle,
    required Participant person,
    required String day,
    bool canRemoveFromGroup = false,
  }) async {
    final container = ProviderScope.containerOf(context);
    final l10n = container.read(l10nProvider);
    final pageIndexNotifier = ValueNotifier<int>(0);
    final phoneCtrl = TextEditingController(text: person.phone ?? '');
    final commentCtrl = TextEditingController(text: person.comment ?? '');
    final savingNotifier = ValueNotifier<bool>(false);

    try {
      await WoltModalSheet.show<void>(
        context: context,
        useRootNavigator: true,
        pageIndexNotifier: pageIndexNotifier,
        modalTypeBuilder: appModalTypeBuilder,
        onModalDismissedWithBarrierTap: () {
          Navigator.of(context, rootNavigator: true).pop();
        },
        pageListBuilder: (modalContext) => [
          // PAGE 0: Student details & lifts for selected day
          WoltModalSheetPage(
            isTopBarLayerAlwaysVisible: true,
            topBarTitle: Text(
              person.fullName,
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
            child: _PersonLiftsContent(
              bundle: bundle,
              person: person,
              day: day,
              canRemoveFromGroup: canRemoveFromGroup,
              onOpenEditDetails: (livePerson) {
                phoneCtrl.text = livePerson.phone ?? '';
                commentCtrl.text = livePerson.comment ?? '';
                pageIndexNotifier.value = 1;
              },
            ),
          ),
          // PAGE 1: Full-width Phone & Notes editor
          buildEditStudentDetailsPage(
            modalContext: modalContext,
            container: container,
            campId: bundle.camp.id,
            person: person,
            l10n: l10n,
            pageIndexNotifier: pageIndexNotifier,
            phoneCtrl: phoneCtrl,
            commentCtrl: commentCtrl,
            savingNotifier: savingNotifier,
          ),
        ],
      );
    } finally {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        pageIndexNotifier.dispose();
        phoneCtrl.dispose();
        commentCtrl.dispose();
        savingNotifier.dispose();
      });
    }
  }
}

class _PersonLiftsContent extends ConsumerWidget {
  final CampBundle bundle;
  final Participant person;
  final String day;
  final bool canRemoveFromGroup;
  final ValueChanged<Participant> onOpenEditDetails;

  const _PersonLiftsContent({
    required this.bundle,
    required this.person,
    required this.day,
    required this.canRemoveFromGroup,
    required this.onOpenEditDetails,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = ref.watch(l10nProvider);
    final user = ref.watch(currentUserProvider).valueOrNull;
    final usersMap =
        ref.watch(allUsersMapProvider).valueOrNull ?? const <String, AppUser>{};
    final theme = Theme.of(context);
    final liveBundle = ref.watch(activeCampBundleProvider).valueOrNull ?? bundle;

    final livePerson = liveBundle.participants.firstWhere(
      (p) => p.id == person.id,
      orElse: () => person,
    );
    final addedByName = CampLogic.resolveParticipantCreatorName(
      person: livePerson,
      participants: liveBundle.participants,
      groups: liveBundle.groups,
      currentUser: user,
      usersByUid: usersMap,
    );
    final addedByLabel = addedByName != null
        ? l10n.addedByNamedBadge(addedByName)
        : l10n.addedByInstructorBadge;

    final events = liveBundle.liftEvents
        .where((e) => !e.deleted && e.day == day && e.personId == livePerson.id)
        .toList();
    final cardsById = {for (final c in liveBundle.cards) c.id: c};

    final totalPts = events
        .where((e) => e.pricingMode == LiftPricingMode.points)
        .fold<int>(0, (sum, e) => sum + e.points);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (livePerson.addedByInstructor ||
              (livePerson.comment != null &&
                  livePerson.comment!.trim().isNotEmpty)) ...[
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (livePerson.addedByInstructor)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.amber.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppTheme.amber.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      addedByLabel,
                      key: const Key('person_added_by_badge'),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.amber,
                      ),
                    ),
                  ),
                if (livePerson.comment != null &&
                    livePerson.comment!.trim().isNotEmpty)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.sprucePrimary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      livePerson.comment!,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
          ],
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.sprucePrimary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_today_rounded,
                  size: 16,
                  color: AppTheme.sprucePrimary,
                ),
                const SizedBox(width: 8),
                Text(
                  day,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                Text(
                  '$totalPts ${l10n.ptsUnit}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: AppTheme.sprucePrimary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (events.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Text(
                l10n.noLiftsForDay,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            )
          else
            ...List.generate(events.length, (idx) {
              final ev = events[idx];
              final card = ev.cardId != null ? cardsById[ev.cardId] : null;
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (idx > 0) const Divider(height: 1),
                  PersonLiftEventTile(
                    event: ev,
                    card: card,
                    campId: liveBundle.camp.id,
                    personFullName: livePerson.fullName,
                    canDelete: !liveBundle.camp.isLocked,
                    currentUser: user,
                  ),
                ],
              );
            }),
          if (!livePerson.isInstructor &&
              !liveBundle.camp.isLocked &&
              user != null) ...[
            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const Key('edit_student_details_btn'),
              icon: const Icon(Icons.edit_outlined),
              label: Text(l10n.editStudentDetails),
              onPressed: () => onOpenEditDetails(livePerson),
            ),
          ],
          if (canRemoveFromGroup &&
              !livePerson.isInstructor &&
              !liveBundle.camp.isLocked &&
              user != null) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: const Key('remove_from_group_btn'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.crimson,
                side: BorderSide(color: AppTheme.crimson.withValues(alpha: 0.45)),
              ),
              icon: const Icon(Icons.person_remove_outlined),
              label: Text(l10n.removeFromGroup),
              onPressed: () async {
                final grpName = livePerson.currentGroupName ?? '';
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (dCtx) => AlertDialog(
                    title: Text(l10n.removeFromGroupTitle),
                    content: Text(
                      l10n.removeFromGroupBody(livePerson.fullName, grpName),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(dCtx).pop(false),
                        child: Text(l10n.cancel),
                      ),
                      FilledButton(
                        key: const Key('confirm_remove_from_group_btn'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.crimson,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () => Navigator.of(dCtx).pop(true),
                        child: Text(l10n.removeBtn),
                      ),
                    ],
                  ),
                );
                if (confirmed != true) return;
                await ref
                    .read(groupLiftRepositoryProvider)
                    .removeParticipantFromGroup(
                      campId: liveBundle.camp.id,
                      participantId: livePerson.id,
                      actorUid: user.uid,
                      actorName: user.fullName,
                    );
                if (context.mounted) {
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      behavior: SnackBarBehavior.floating,
                      margin: EdgeInsets.fromLTRB(
                        16,
                        0,
                        16,
                        AppTheme.dockClearance(context),
                      ),
                      content: Text(
                        l10n.studentRemovedFromGroupSnack(livePerson.fullName),
                      ),
                    ),
                  );
                }
              },
            ),
          ],
        ],
      ),
    );
  }
}
