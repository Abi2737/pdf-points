import 'package:flutter/material.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/ui/app_modal.dart';
import '../../../domain/logic/camp_logic.dart';
import '../../../domain/models/tracking_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../widgets/map_ui_primitives.dart';

/// Opens the GPX Tracks history & Strava .gpx export modal (camp tracks or solo personal tracks).
Future<void> showGpxTracksSheet({
  required BuildContext context,
  required List<GpxTrack> sourceTracks,
  required AppLocalizations l10n,
  required String? highlightedTrackId,
  required void Function(GpxTrack track) onShowOnMap,
  required Future<void> Function(
    GpxTrack track, {
    bool preferDirectDownload,
  }) onExportTrack,
}) async {
  final tracks = List<GpxTrack>.from(sourceTracks)
    ..sort((a, b) => b.uploadedAt.compareTo(a.uploadedAt));

  await WoltModalSheet.show<void>(
    context: context,
    useRootNavigator: true,
    modalTypeBuilder: appModalTypeBuilder,
    pageListBuilder: (sheetCtx) => [
      WoltModalSheetPage(
        hasSabGradient: false,
        topBarTitle: Text(
          '${l10n.tabGpx} (${tracks.length})',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        isTopBarLayerAlwaysVisible: true,
        trailingNavBarWidget: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(sheetCtx).pop(),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
          child: tracks.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    l10n.noGpxTracksSavedYet,
                    textAlign: TextAlign.center,
                  ),
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: tracks.map((t) {
                    final isHighlighted = highlightedTrackId == t.id;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isHighlighted
                              ? AppTheme.sprucePrimary.withValues(alpha: 0.08)
                              : Theme.of(sheetCtx).cardTheme.color,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isHighlighted
                                ? AppTheme.sprucePrimary
                                : const Color(0xFFD5E0E5),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.route_rounded,
                                  color: AppTheme.sprucePrimary,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    '${t.groupName ?? t.instructorName} · ${CampLogic.formatIsoDateDisplay(t.day)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                                if (t.associatedParticipantIds.isNotEmpty)
                                  Text(
                                    '${t.associatedParticipantIds.length} ${l10n.studentsCountWord}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Theme.of(sheetCtx)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                MapMetaChip(
                                  icon: Icons.straighten_rounded,
                                  label: '${t.stats.distanceKm} km',
                                ),
                                MapMetaChip(
                                  icon: Icons.south_east_rounded,
                                  label: '${t.stats.verticalDropM.toInt()} m↓',
                                ),
                                MapMetaChip(
                                  icon: Icons.speed_rounded,
                                  label: '${t.stats.maxSpeedKmh} km/h',
                                ),
                                MapMetaChip(
                                  icon: Icons.timer_outlined,
                                  label: '${t.stats.durationMinutes} min',
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size(0, 40),
                                    ),
                                    onPressed: () {
                                      Navigator.of(sheetCtx).pop();
                                      onShowOnMap(t);
                                    },
                                    icon: const Icon(
                                      Icons.map_outlined,
                                      size: 16,
                                    ),
                                    label: Text(l10n.showOnMapBtn),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: FilledButton.icon(
                                    style: FilledButton.styleFrom(
                                      minimumSize: const Size(0, 40),
                                    ),
                                    onPressed: () => onExportTrack(t),
                                    icon: const Icon(
                                      Icons.ios_share_rounded,
                                      size: 16,
                                    ),
                                    label: const Text('Strava .gpx'),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                IconButton.outlined(
                                  tooltip: l10n.gpxDownloadBtn,
                                  onPressed: () => onExportTrack(
                                    t,
                                    preferDirectDownload: true,
                                  ),
                                  icon: const Icon(
                                    Icons.download_rounded,
                                    size: 18,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
        ),
      ),
    ],
  );
}
