import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_modal.dart';
import '../../domain/models/camp_models.dart';
import '../../domain/models/lift_models.dart';
import '../../domain/repositories/camp_repository.dart';

class PersonLiftsSheet {
  static Future<void> show({
    required BuildContext context,
    required CampBundle bundle,
    required Participant person,
    required String day,
    bool canRemoveFromGroup = false,
  }) {
    return WoltModalSheet.show<void>(
      context: context,
      useRootNavigator: true,
      modalTypeBuilder: appModalTypeBuilder,
      onModalDismissedWithBarrierTap: () {
        Navigator.of(context, rootNavigator: true).pop();
      },
      pageListBuilder: (modalContext) => [
        WoltModalSheetPage(
          isTopBarLayerAlwaysVisible: true,
          topBarTitle: Text(
            person.fullName,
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
          ),
        ),
      ],
    );
  }
}

class _PersonLiftsContent extends ConsumerWidget {
  final CampBundle bundle;
  final Participant person;
  final String day;
  final bool canRemoveFromGroup;

  const _PersonLiftsContent({
    required this.bundle,
    required this.person,
    required this.day,
    required this.canRemoveFromGroup,
  });

  String _formatTime(String iso) {
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return '';
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final user = ref.watch(currentUserProvider).valueOrNull;
    final theme = Theme.of(context);
    final liveBundle = ref.watch(activeCampBundleProvider).valueOrNull ?? bundle;

    final events = liveBundle.liftEvents
        .where((e) => !e.deleted && e.day == day && e.personId == person.id)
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
                  '$totalPts ${s.ptsUnit}',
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
                s.noLiftsForDay,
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
              final liftColor = ev.pricingMode == LiftPricingMode.directRon
                  ? AppTheme.emerald
                  : AppTheme.colorForLiftType(ev.liftType);
              final valueLabel = ev.pricingMode == LiftPricingMode.directRon
                  ? '${ev.directCostRon.toStringAsFixed(0)} RON'
                  : '${ev.points} ${s.ptsUnit}';

              final subParts = <String>[
                _formatTime(ev.timestamp),
                ev.locationName,
                if (card != null)
                  '${card.cardType == PricingCategory.child ? 'C' : 'A'} ${card.serialNumber}',
                if (ev.isGuestLift) s.guestBadge,
                if (ev.paidDirectlyByParticipant) s.paidDirectBadge,
              ].where((p) => p.isNotEmpty).toList();

              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (idx > 0) const Divider(height: 1),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      radius: 18,
                      backgroundColor: liftColor.withValues(alpha: 0.14),
                      child: Icon(
                        ev.pricingMode == LiftPricingMode.directRon
                            ? Icons.payments_outlined
                            : Icons.terrain_rounded,
                        size: 18,
                        color: liftColor,
                      ),
                    ),
                    title: Text(
                      ev.liftName,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(subParts.join(' · ')),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: liftColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            valueLabel,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: liftColor,
                            ),
                          ),
                        ),
                        if (!liveBundle.camp.isLocked && user != null)
                          IconButton(
                            key: Key('delete_lift_${ev.id}'),
                            tooltip: s.isRo ? 'Șterge urcarea' : 'Delete lift',
                            icon: const Icon(
                              Icons.delete_outline,
                              color: AppTheme.crimson,
                            ),
                            onPressed: () async {
                              final confirmed = await showDialog<bool>(
                                context: context,
                                builder: (dCtx) => AlertDialog(
                                  title: Text(
                                    s.isRo
                                        ? 'Confirmă ștergerea urcării'
                                        : 'Confirm lift deletion',
                                  ),
                                  content: Text(
                                    s.isRo
                                        ? 'Sigur vrei să ștergi urcarea „${ev.liftName}” ($valueLabel) pentru ${person.fullName}?'
                                        : 'Are you sure you want to delete "${ev.liftName}" ($valueLabel) for ${person.fullName}?',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.of(dCtx).pop(false),
                                      child: Text(s.cancel),
                                    ),
                                    FilledButton(
                                      key: const Key('confirm_delete_lift_btn'),
                                      style: FilledButton.styleFrom(
                                        backgroundColor: AppTheme.crimson,
                                        foregroundColor: Colors.white,
                                      ),
                                      onPressed: () =>
                                          Navigator.of(dCtx).pop(true),
                                      child: Text(s.isRo ? 'Șterge' : 'Delete'),
                                    ),
                                  ],
                                ),
                              );
                              if (confirmed != true) return;
                              await ref
                                  .read(campRepositoryProvider)
                                  .softDeleteLiftEvent(
                                    campId: liveBundle.camp.id,
                                    eventId: ev.id,
                                    actorUid: user.uid,
                                    actorName: user.fullName,
                                  );
                            },
                          ),
                      ],
                    ),
                  ),
                ],
              );
            }),
          if (canRemoveFromGroup &&
              !person.isInstructor &&
              !liveBundle.camp.isLocked &&
              user != null) ...[
            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const Key('remove_from_group_btn'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.crimson,
                side: BorderSide(color: AppTheme.crimson.withValues(alpha: 0.45)),
              ),
              icon: const Icon(Icons.person_remove_outlined),
              label: Text(s.removeFromGroup),
              onPressed: () async {
                final grpName = person.currentGroupName ?? '';
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (dCtx) => AlertDialog(
                    title: Text(s.removeFromGroupTitle),
                    content: Text(s.removeFromGroupBody(person.fullName, grpName)),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(dCtx).pop(false),
                        child: Text(s.cancel),
                      ),
                      FilledButton(
                        key: const Key('confirm_remove_from_group_btn'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.crimson,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () => Navigator.of(dCtx).pop(true),
                        child: Text(s.isRo ? 'Scoate' : 'Remove'),
                      ),
                    ],
                  ),
                );
                if (confirmed != true) return;
                await ref.read(campRepositoryProvider).removeParticipantFromGroup(
                      campId: liveBundle.camp.id,
                      participantId: person.id,
                      actorUid: user.uid,
                      actorName: user.fullName,
                    );
                if (context.mounted) {
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      behavior: SnackBarBehavior.floating,
                      margin: const EdgeInsets.fromLTRB(16, 0, 16, 84),
                      content: Text(
                        s.isRo
                            ? '${person.fullName} a fost scos din grupă (Nealocat).'
                            : '${person.fullName} removed from group (Unassigned).',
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
