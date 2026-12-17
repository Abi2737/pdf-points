import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models/camp_models.dart';
import '../../domain/models/lift_models.dart';
import '../../domain/repositories/camp_repository.dart';

class PersonLiftsSheet extends ConsumerWidget {
  final CampBundle bundle;
  final Participant person;
  final String day;
  final bool canRemoveFromGroup;

  const PersonLiftsSheet({
    super.key,
    required this.bundle,
    required this.person,
    required this.day,
    this.canRemoveFromGroup = false,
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

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        person.fullName,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '$day · $totalPts ${s.ptsUnit}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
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
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 360),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: events.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (ctx, idx) {
                    final ev = events[idx];
                    final card = ev.cardId != null ? cardsById[ev.cardId] : null;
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

                    return ListTile(
                      contentPadding: EdgeInsets.zero,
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
                              color: AppTheme.sprucePrimary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              valueLabel,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppTheme.sprucePrimary,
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
                    );
                  },
                ),
              ),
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
      ),
    );
  }
}
