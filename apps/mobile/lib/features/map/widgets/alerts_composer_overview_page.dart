import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/models/tracking_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'map_alert_helpers.dart';
import 'map_ui_primitives.dart';

/// Page 0 of the Alerts Composer sheet: active alerts list + 4 alert types + Search Boost toggle.
class AlertsComposerOverviewPage extends StatelessWidget {
  final List<CampAlert> openAlerts;
  final bool isSearchBoostActive;
  final AppLocalizations l10n;
  final void Function(LatLng target, {double zoom}) onFocusAlertOnMap;
  final void Function(CampAlert alert) onShareWhatsApp;
  final Future<void> Function(CampAlert alert) onResolveAlert;
  final ValueChanged<AlertType> onSelectAlertType;
  final Future<void> Function() onToggleSearchBoost;

  const AlertsComposerOverviewPage({
    super.key,
    required this.openAlerts,
    required this.isSearchBoostActive,
    required this.l10n,
    required this.onFocusAlertOnMap,
    required this.onShareWhatsApp,
    required this.onResolveAlert,
    required this.onSelectAlertType,
    required this.onToggleSearchBoost,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (openAlerts.isNotEmpty) ...[
            Text(
              '${l10n.activeAlerts} (${openAlerts.length})',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            ...openAlerts.map((a) {
              final col = mapAlertColor(a.type, context);
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: col.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: col.withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(mapAlertIcon(a.type), color: col, size: 18),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              a.participantName != null
                                  ? '${mapAlertLabel(a.type, l10n)} · ${a.participantName}'
                                  : '${mapAlertLabel(a.type, l10n)} · ${a.createdByName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          if (a.lat != null && a.lng != null)
                            IconButton(
                              tooltip: l10n.showOnMapTooltip,
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(
                                Icons.my_location_rounded,
                                size: 18,
                              ),
                              onPressed: () => onFocusAlertOnMap(
                                LatLng(a.lat!, a.lng!),
                                zoom: 15.2,
                              ),
                            ),
                          IconButton(
                            tooltip: 'WhatsApp',
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.share_rounded, size: 18),
                            onPressed: () => onShareWhatsApp(a),
                          ),
                          TextButton(
                            key: Key('resolve_alert_${a.id}'),
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8),
                            ),
                            onPressed: () => onResolveAlert(a),
                            child: Text(l10n.resolve),
                          ),
                        ],
                      ),
                      if (a.message.trim().isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2, left: 24),
                          child: Text(
                            a.message,
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            }),
            const Divider(height: 20),
          ],
          Text(
            l10n.dropPinAndWhatsAppHeader,
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          CompactAlertRow(
            key: const Key('alert_type_lost'),
            icon: Icons.person_search_rounded,
            color: AppTheme.amber,
            title: l10n.alertLost,
            subtitle: l10n.alertLostSub,
            onTap: () => onSelectAlertType(AlertType.lostParticipant),
          ),
          const SizedBox(height: 8),
          CompactAlertRow(
            key: const Key('alert_type_emergency'),
            icon: Icons.emergency_rounded,
            color: AppTheme.crimson,
            title: l10n.alertEmergency,
            subtitle: l10n.alertEmergencySub,
            onTap: () => onSelectAlertType(AlertType.emergency),
          ),
          const SizedBox(height: 8),
          CompactAlertRow(
            key: const Key('alert_type_meetup'),
            icon: Icons.place_rounded,
            color: AppTheme.accentPrimary(context),
            title: l10n.alertMeetup,
            subtitle: l10n.alertMeetupSub,
            onTap: () => onSelectAlertType(AlertType.meetup),
          ),
          const SizedBox(height: 8),
          CompactAlertRow(
            key: const Key('alert_type_low_points'),
            icon: Icons.credit_card_off_rounded,
            color: AppTheme.accentPrimary(context),
            title: l10n.alertLowPoints,
            subtitle: l10n.alertLowPointsSub,
            onTap: () => onSelectAlertType(AlertType.lowPoints),
          ),
          const SizedBox(height: 12),
          // Compact Search Boost toggle (20 min at 30s refresh)
          Builder(
            builder: (context) {
              final primary = AppTheme.accentPrimary(context);
              return Material(
                color: isSearchBoostActive
                    ? AppTheme.amber.withValues(alpha: 0.14)
                    : primary.withValues(alpha: 0.10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: isSearchBoostActive
                        ? AppTheme.amber.withValues(alpha: 0.45)
                        : primary.withValues(alpha: 0.28),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  dense: true,
                  leading: Icon(
                    Icons.radar_rounded,
                    color: isSearchBoostActive ? AppTheme.amber : primary,
                  ),
                  title: Text(
                    isSearchBoostActive
                        ? l10n.searchBoostActiveTitle
                        : l10n.searchBoostEnableTitle,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  subtitle: Text(
                    l10n.searchBoostSubtitle,
                    style: const TextStyle(fontSize: 11.5),
                  ),
                  trailing: Text(
                    isSearchBoostActive ? l10n.stopBtn : l10n.startBtn,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: isSearchBoostActive ? AppTheme.amber : primary,
                    ),
                  ),
                  onTap: onToggleSearchBoost,
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
