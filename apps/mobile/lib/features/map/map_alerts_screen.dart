import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models/tracking_models.dart';

class MapAlertsScreen extends ConsumerWidget {
  const MapAlertsScreen({super.key});

  static const _uuid = Uuid();

  Future<void> _sendQuickAlert(
    BuildContext context,
    WidgetRef ref, {
    required AlertType type,
    required String defaultMessage,
  }) async {
    final s = ref.read(stringsProvider);
    final bundle = ref.read(activeCampBundleProvider).valueOrNull;
    final user = ref.read(currentUserProvider).valueOrNull;
    if (bundle == null || user == null) return;

    final ctrl = TextEditingController(text: defaultMessage);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.sendAlert),
        content: TextField(
          controller: ctrl,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: s.isRo ? 'Detalii rapide (ex. pârtie, nume elev)...' : 'Quick details...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(s.isRo ? 'Trimite' : 'Send'),
          ),
        ],
      ),
    );

    if (confirmed == true && ctrl.text.trim().isNotEmpty) {
      final alert = CampAlert(
        id: 'al-${_uuid.v4().substring(0, 8)}',
        type: type,
        createdByUid: user.uid,
        createdByName: user.fullName,
        message: ctrl.text.trim(),
        createdAt: DateTime.now().toUtc().toIso8601String(),
      );
      await ref.read(campRepositoryProvider).addAlert(
            campId: bundle.camp.id,
            alert: alert,
          );
    }
    ctrl.dispose();
  }

  Color _alertColor(AlertType type) {
    switch (type) {
      case AlertType.emergency:
        return AppTheme.crimson;
      case AlertType.lostParticipant:
        return AppTheme.amber;
      case AlertType.lowPoints:
        return const Color(0xFF9333EA);
      case AlertType.meetup:
        return AppTheme.sprucePrimary;
    }
  }

  IconData _alertIcon(AlertType type) {
    switch (type) {
      case AlertType.emergency:
        return Icons.emergency_rounded;
      case AlertType.lostParticipant:
        return Icons.person_search_rounded;
      case AlertType.lowPoints:
        return Icons.credit_card_off_rounded;
      case AlertType.meetup:
        return Icons.place_rounded;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final bundle = ref.watch(activeCampBundleProvider).valueOrNull;
    final theme = Theme.of(context);

    final openAlerts =
        bundle?.alerts.where((a) => a.status == 'open').toList() ?? const [];

    return Scaffold(
      appBar: AppBar(
        title: Text(s.tabMap),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // M3 preview card for Live Map + Offline Poiana Cache + Battery-Smart Geofence
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppTheme.sprucePrimary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.terrain_rounded,
                      color: AppTheme.sprucePrimary,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.isRo
                              ? 'Hartă Live Poiana Brașov (Etapa M3)'
                              : 'Live Poiana Brașov Map (Milestone M3)',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          s.isRo
                              ? 'Urmează integrarea flutter_map cu tile-uri offline, Geofence automat 4.2 km (consum minim de baterie la frig), buton „Track Me” și modul „Caută” 20 min.'
                              : 'Next milestone adds offline flutter_map tiles, automatic 4.2 km Poiana geofence (cold-weather battery saving), Track Me toggle, and 20-min Search Boost.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            s.sendAlert,
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.05,
            children: [
              _AlertActionTile(
                icon: Icons.person_search_rounded,
                label: s.alertLost,
                color: AppTheme.amber,
                onTap: () => _sendQuickAlert(
                  context,
                  ref,
                  type: AlertType.lostParticipant,
                  defaultMessage: s.isRo
                      ? 'Caut un participant rătăcit — mă poate ajuta cineva în zona pârtiei?'
                      : 'Looking for a lost student — anyone nearby?',
                ),
              ),
              _AlertActionTile(
                icon: Icons.credit_card_off_rounded,
                label: s.alertLowPoints,
                color: const Color(0xFF9333EA),
                onTap: () => _sendQuickAlert(
                  context,
                  ref,
                  type: AlertType.lowPoints,
                  defaultMessage: s.isRo
                      ? 'Am rămas fără puncte pe cartelă — cine e aproape de turnicheți?'
                      : 'Running low on card points — anyone near the lift?',
                ),
              ),
              _AlertActionTile(
                icon: Icons.place_rounded,
                label: s.alertMeetup,
                color: AppTheme.sprucePrimary,
                onTap: () => _sendQuickAlert(
                  context,
                  ref,
                  type: AlertType.meetup,
                  defaultMessage: s.isRo
                      ? 'Ne vedem la Cabana Postăvarul!'
                      : 'Meet at Postăvarul Chalet!',
                ),
              ),
              _AlertActionTile(
                icon: Icons.emergency_rounded,
                label: s.alertEmergency,
                color: AppTheme.crimson,
                onTap: () => _sendQuickAlert(
                  context,
                  ref,
                  type: AlertType.emergency,
                  defaultMessage: s.isRo
                      ? 'Urgență pe pârtie — am nevoie de ajutor imediat!'
                      : 'Emergency on slope — need assistance ASAP!',
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            '${s.activeAlerts} (${openAlerts.length})',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          if (openAlerts.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  s.isRo
                      ? 'Nicio alertă activă momentan. Toate grupele sunt OK.'
                      : 'No active alerts right now. All groups look good.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            )
          else
            ...openAlerts.map((alert) {
              final color = _alertColor(alert.type);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(_alertIcon(alert.type), color: color, size: 22),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                alert.createdByName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            OutlinedButton(
                              onPressed: bundle == null
                                  ? null
                                  : () => ref
                                      .read(campRepositoryProvider)
                                      .resolveAlert(
                                        campId: bundle.camp.id,
                                        alertId: alert.id,
                                      ),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 36),
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                              ),
                              child: Text(s.resolve),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(alert.message, style: const TextStyle(fontSize: 14)),
                      ],
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _AlertActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _AlertActionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withValues(alpha: 0.35)),
          ),
          child: Row(
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
