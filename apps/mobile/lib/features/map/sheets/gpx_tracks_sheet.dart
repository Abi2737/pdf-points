import 'package:flutter/material.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

import '../../../core/providers/tracking_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/ui/app_modal.dart';
import '../../../domain/models/tracking_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../widgets/gpx_history_cards.dart';

/// Opens the GPX Tracks history & Strava .gpx export modal from the Map screen,
/// showing both unsaved local drafts and saved camp/solo tracks.
Future<void> showGpxTracksSheet({
  required BuildContext context,
  required List<GpxTrack> sourceTracks,
  required List<GpxDraftForTrim> pendingDrafts,
  required String? currentUserUid,
  required bool canManageCamp,
  required AppLocalizations l10n,
  required String? highlightedTrackId,
  required void Function(GpxDraftForTrim draft) onOpenDraft,
  required Future<void> Function(GpxDraftForTrim draft) onDeleteDraft,
  required void Function(GpxTrack track) onShowOnMap,
  required void Function(GpxTrack track) onReTrimTrack,
  required Future<void> Function(GpxTrack track) onDeleteTrack,
  required Future<void> Function(
    GpxTrack track, {
    bool preferDirectDownload,
  }) onExportTrack,
}) async {
  final tracks = List<GpxTrack>.from(sourceTracks)
    ..sort((a, b) => b.uploadedAt.compareTo(a.uploadedAt));
  final totalCount = tracks.length + pendingDrafts.length;

  await WoltModalSheet.show<void>(
    context: context,
    useRootNavigator: true,
    modalTypeBuilder: appModalTypeBuilder,
    pageListBuilder: (sheetCtx) => [
      WoltModalSheetPage(
        hasSabGradient: false,
        topBarTitle: Text(
          '${l10n.tabGpx} ($totalCount)',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        isTopBarLayerAlwaysVisible: true,
        trailingNavBarWidget: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(sheetCtx).pop(),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
          child: totalCount == 0
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    l10n.noGpxTracksSavedYet,
                    textAlign: TextAlign.center,
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (pendingDrafts.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          l10n.gpxHistoryDraftsHeader(pendingDrafts.length),
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.amber,
                          ),
                        ),
                      ),
                      ...pendingDrafts.map(
                        (d) => GpxPendingDraftCard(
                          draft: d,
                          l10n: l10n,
                          onOpenTrim: () {
                            Navigator.of(sheetCtx).pop();
                            onOpenDraft(d);
                          },
                          onDelete: () async {
                            Navigator.of(sheetCtx).pop();
                            await onDeleteDraft(d);
                          },
                        ),
                      ),
                      if (tracks.isNotEmpty) const SizedBox(height: 8),
                    ],
                    if (tracks.isNotEmpty) ...[
                      if (pendingDrafts.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(
                            l10n.gpxHistorySavedHeader(tracks.length),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.mutedText(sheetCtx),
                            ),
                          ),
                        ),
                      ...tracks.map((t) {
                        final isOwn = currentUserUid == null ||
                            t.instructorUid == currentUserUid ||
                            t.instructorUid == 'solo';
                        return GpxSavedTrackCard(
                          track: t,
                          l10n: l10n,
                          isHighlighted: highlightedTrackId == t.id,
                          onShowOnMap: () {
                            Navigator.of(sheetCtx).pop();
                            onShowOnMap(t);
                          },
                          onShareStrava: () => onExportTrack(t),
                          onDownload: () => onExportTrack(
                            t,
                            preferDirectDownload: true,
                          ),
                          onReTrim: isOwn
                              ? () {
                                  Navigator.of(sheetCtx).pop();
                                  onReTrimTrack(t);
                                }
                              : null,
                          onDelete: (isOwn || canManageCamp)
                              ? () async {
                                  Navigator.of(sheetCtx).pop();
                                  await onDeleteTrack(t);
                                }
                              : null,
                        );
                      }),
                    ],
                  ],
                ),
        ),
      ),
    ],
  );
}
