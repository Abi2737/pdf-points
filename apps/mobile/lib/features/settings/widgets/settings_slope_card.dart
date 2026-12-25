import 'package:flutter/material.dart';
import 'package:flutter_core_ui/flutter_core_ui.dart';

import '../../../core/providers/offline_map_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Settings section providing quick access to today's Poiana Brașov lift point
/// tariffs and the Poiana Brașov offline map cache (visible to all staff).
class SettingsSlopeCard extends StatelessWidget {
  final AppLocalizations l10n;
  final int confirmedTodayCount;
  final int totalLiftsCount;
  final VoidCallback onOpenLiftPoints;
  final OfflineMapState offlineMapState;
  final VoidCallback onOpenOfflineMap;
  final int gpxDraftsCount;
  final int gpxSavedCount;
  final VoidCallback onOpenGpxHistory;

  const SettingsSlopeCard({
    super.key,
    required this.l10n,
    required this.confirmedTodayCount,
    required this.totalLiftsCount,
    required this.onOpenLiftPoints,
    required this.offlineMapState,
    required this.onOpenOfflineMap,
    required this.gpxDraftsCount,
    required this.gpxSavedCount,
    required this.onOpenGpxHistory,
  });

  @override
  Widget build(BuildContext context) {
    final primary = AppTheme.accentPrimary(context);
    final iconTheme = IconThemeData(color: primary);
    final ui = CoreUiTheme.resolve(context);
    final allConfirmed =
        totalLiftsCount > 0 && confirmedTodayCount >= totalLiftsCount;
    final badgeColor = allConfirmed ? AppTheme.emerald : AppTheme.amber;

    final mapStats = offlineMapState.stats;
    final mapSubtitle = offlineMapState.isDownloading
        ? l10n.offlineMapDownloadingProgress(
            offlineMapState.downloadCompleted,
            offlineMapState.downloadTotal,
          )
        : (mapStats.hasAnyCache
            ? l10n.offlineMapCachedShort(
                mapStats.totalMegabytes.toStringAsFixed(1),
                mapStats.cachedTiles,
              )
            : l10n.offlineMapNotDownloadedShort);
    final mapBadgeColor = mapStats.isComplete
        ? AppTheme.emerald
        : (mapStats.hasAnyCache || offlineMapState.isDownloading
            ? primary
            : AppTheme.mutedText(context));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsSectionHeader(title: l10n.settingsSlopeHeader),
        SettingsSectionGroup(
          borderRadius: AppTheme.radiusCard,
          items: [
            InkWell(
              key: const Key('settings_lift_points_btn'),
              onTap: onOpenLiftPoints,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                child: Row(
                  children: [
                    SettingsRowIcon(
                      icon: Icons.confirmation_number_outlined,
                      iconThemeData: iconTheme,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            l10n.liftPointsSettingsTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.liftPointsConfirmedProgress(
                              confirmedTodayCount,
                              totalLiftsCount,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: badgeColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      key: const Key('settings_lift_points_badge'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: badgeColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: badgeColor.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            allConfirmed
                                ? Icons.check_circle_rounded
                                : Icons.schedule_rounded,
                            size: 13,
                            color: badgeColor,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '$confirmedTodayCount/$totalLiftsCount',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: badgeColor,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: ui.onSurfaceColor.withValues(alpha: 0.45),
                    ),
                  ],
                ),
              ),
            ),
            InkWell(
              key: const Key('settings_offline_map_btn'),
              onTap: onOpenOfflineMap,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                child: Row(
                  children: [
                    SettingsRowIcon(
                      icon: mapStats.isComplete
                          ? Icons.offline_pin_outlined
                          : Icons.download_for_offline_outlined,
                      iconThemeData: iconTheme,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            l10n.offlineMapSettingsTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            mapSubtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: mapBadgeColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (offlineMapState.isDownloading)
                      SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          value: offlineMapState.downloadTotal > 0
                              ? offlineMapState.downloadFraction
                              : null,
                        ),
                      )
                    else
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: ui.onSurfaceColor.withValues(alpha: 0.45),
                      ),
                  ],
                ),
              ),
            ),
            _SettingsGpxHistoryRow(
              l10n: l10n,
              iconTheme: iconTheme,
              chevronColor: ui.onSurfaceColor.withValues(alpha: 0.45),
              draftsCount: gpxDraftsCount,
              savedCount: gpxSavedCount,
              onTap: onOpenGpxHistory,
            ),
          ],
        ),
      ],
    );
  }
}

class _SettingsGpxHistoryRow extends StatelessWidget {
  final AppLocalizations l10n;
  final IconThemeData iconTheme;
  final Color chevronColor;
  final int draftsCount;
  final int savedCount;
  final VoidCallback onTap;

  const _SettingsGpxHistoryRow({
    required this.l10n,
    required this.iconTheme,
    required this.chevronColor,
    required this.draftsCount,
    required this.savedCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasDrafts = draftsCount > 0;
    final subtitle = hasDrafts
        ? (savedCount > 0
            ? '${l10n.gpxHistoryDraftsBadge(draftsCount)} · ${l10n.gpxHistorySavedCount(savedCount)}'
            : l10n.gpxHistoryDraftsBadge(draftsCount))
        : (savedCount > 0
            ? l10n.gpxHistorySavedCount(savedCount)
            : l10n.gpxHistoryEmptyShort);
    final subColor = hasDrafts
        ? AppTheme.amber
        : (savedCount > 0
            ? AppTheme.accentPrimary(context)
            : AppTheme.mutedText(context));

    return InkWell(
      key: const Key('settings_gpx_history_btn'),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            SettingsRowIcon(
              icon: Icons.route_rounded,
              iconThemeData: iconTheme,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.gpxHistorySettingsTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: subColor,
                    ),
                  ),
                ],
              ),
            ),
            if (hasDrafts) ...[
              const SizedBox(width: 8),
              Container(
                key: const Key('settings_gpx_drafts_badge'),
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.amber.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppTheme.amber.withValues(alpha: 0.4),
                  ),
                ),
                child: Text(
                  '$draftsCount',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.amber,
                  ),
                ),
              ),
            ],
            const SizedBox(width: 4),
            Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: chevronColor,
            ),
          ],
        ),
      ),
    );
  }
}
