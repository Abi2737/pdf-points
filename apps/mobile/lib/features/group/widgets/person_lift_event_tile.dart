import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/models/camp_models.dart';
import '../../../domain/models/lift_models.dart';

class PersonLiftEventTile extends ConsumerWidget {
  final LiftEvent event;
  final SkiCard? card;
  final String campId;
  final String personFullName;
  final bool canDelete;
  final AppUser? currentUser;

  const PersonLiftEventTile({
    super.key,
    required this.event,
    required this.card,
    required this.campId,
    required this.personFullName,
    required this.canDelete,
    required this.currentUser,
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
    final l10n = ref.watch(l10nProvider);
    final valueLabel = event.pricingMode == LiftPricingMode.directRon
        ? '${event.directCostRon.toStringAsFixed(0)} RON'
        : '${event.points} ${l10n.ptsUnit}';

    final subParts = <String>[
      _formatTime(event.timestamp),
      event.locationName,
      if (card != null)
        '${card!.cardType == PricingCategory.child ? 'C' : 'A'} ${card!.serialNumber}',
      if (event.isGuestLift) l10n.guestBadge,
      if (event.paidDirectlyByParticipant) l10n.paidDirectBadge,
    ].where((p) => p.isNotEmpty).toList();

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        radius: 18,
        backgroundColor: AppTheme.sprucePrimary.withValues(alpha: 0.12),
        child: Icon(
          event.pricingMode == LiftPricingMode.directRon
              ? Icons.payments_outlined
              : Icons.terrain_rounded,
          size: 18,
          color: AppTheme.sprucePrimary,
        ),
      ),
      title: Text(
        event.liftName,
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
          if (canDelete && currentUser != null)
            IconButton(
              key: Key('delete_lift_${event.id}'),
              tooltip: l10n.deleteLiftTooltip,
              icon: const Icon(
                Icons.delete_outline,
                color: AppTheme.crimson,
              ),
              onPressed: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (dCtx) => AlertDialog(
                    title: Text(l10n.confirmDeleteLiftTitle),
                    content: Text(
                      l10n.confirmDeleteLiftBody(
                        event.liftName,
                        valueLabel,
                        personFullName,
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(dCtx).pop(false),
                        child: Text(l10n.cancel),
                      ),
                      FilledButton(
                        key: const Key('confirm_delete_lift_btn'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.crimson,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () => Navigator.of(dCtx).pop(true),
                        child: Text(l10n.delete),
                      ),
                    ],
                  ),
                );
                if (confirmed != true) return;
                await ref.read(groupLiftRepositoryProvider).softDeleteLiftEvent(
                      campId: campId,
                      eventId: event.id,
                      actorUid: currentUser!.uid,
                      actorName: currentUser!.fullName,
                    );
              },
            ),
        ],
      ),
    );
  }
}
