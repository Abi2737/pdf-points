import 'package:flutter/material.dart';
import 'package:flutter_core_ui/flutter_core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers/app_providers.dart';
import '../../core/providers/tracking_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models/tracking_models.dart';
import '../map/gpx_trim_sheet.dart';
import '../map/widgets/gpx_history_cards.dart';
import '../map/widgets/gpx_trim_dialogs.dart';
import '../map/widgets/map_alert_helpers.dart';

/// Dedicated "Traseele mele GPX" screen accessible from Settings:
/// displays the instructor's unsaved drafts (top, amber) and their saved tracks
/// (active camp + solo/personal) with Re-Trim, Map focus, Strava export, and delete.
class GpxHistoryScreen extends ConsumerWidget {
  const GpxHistoryScreen({super.key});

  Future<void> _openDraftTrim(
    BuildContext context,
    WidgetRef ref,
    GpxDraftForTrim draft,
  ) async {
    final l10n = ref.read(l10nProvider);
    final bundle = ref.read(activeCampBundleProvider).valueOrNull;
    final user = ref.read(currentUserProvider).valueOrNull;
    final day = bundle != null
        ? ref.read(effectiveSkiDayProvider)
        : DateTime.now().toIso8601String().substring(0, 10);
    final myGroup = bundle != null && user != null
        ? bundle.groups.where((g) => g.instructorUid == user.uid).firstOrNull
        : null;
    final defaultTitle = bundle != null
        ? '${bundle.camp.name} · ${myGroup?.name ?? user?.fullName ?? 'Instructor'} ($day)'
        : 'Solo · ${user?.fullName ?? 'Poiana Brașov'} ($day)';

    final saved = await showGpxTrimAndExportSheet(
      context: context,
      ref: ref,
      draft: draft,
      camp: bundle?.camp,
      defaultTrackName: draft.initialTitle ?? defaultTitle,
    );
    if (saved != null && context.mounted) {
      AppSnackBar.instance.showSuccess(
        l10n.gpxSavedSnack(
          '${saved.track.stats.distanceKm}',
          saved.track.stats.verticalDropM.toInt(),
        ),
      );
    }
  }

  Future<void> _confirmDeleteDraft(
    BuildContext context,
    WidgetRef ref,
    GpxDraftForTrim draft,
  ) async {
    final l10n = ref.read(l10nProvider);
    final ok = await showConfirmDiscardGpxDialog(context: context, l10n: l10n);
    if (!ok) return;
    await ref
        .read(trackingControllerProvider.notifier)
        .discardDraft(draftId: draft.id);
    AppSnackBar.instance.showInfo(l10n.gpxDraftDeletedSnack);
  }

  Future<void> _reTrimTrack(
    BuildContext context,
    WidgetRef ref, {
    required GpxTrack track,
    required bool isCampTrack,
    String? campId,
  }) async {
    final draft = await ref
        .read(trackingControllerProvider.notifier)
        .loadDraftForReTrim(track, isCampTrack: isCampTrack, campId: campId);
    if (draft == null || !context.mounted) return;
    await _openDraftTrim(context, ref, draft);
  }

  Future<void> _confirmDeleteSaved(
    BuildContext context,
    WidgetRef ref, {
    required GpxTrack track,
    required bool isCampTrack,
    String? campId,
  }) async {
    final l10n = ref.read(l10nProvider);
    final ok = await showConfirmDeleteSavedGpxDialog(
      context: context,
      l10n: l10n,
      trackName: track.groupName ?? track.instructorName,
    );
    if (!ok) return;
    await ref.read(trackingControllerProvider.notifier).deleteSavedTrack(
          track,
          isCampTrack: isCampTrack,
          campId: campId,
        );
    AppSnackBar.instance.showInfo(l10n.gpxHistoryDeletedSnack);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = ref.watch(l10nProvider);
    final tracking = ref.watch(trackingControllerProvider);
    final user = ref.watch(currentUserProvider).valueOrNull;
    final bundle = ref.watch(activeCampBundleProvider).valueOrNull;

    final campOwnTracks = bundle != null
        ? bundle.gpxTracks
            .where((t) => user == null || t.instructorUid == user.uid)
            .toList()
        : const <GpxTrack>[];
    final campIds = campOwnTracks.map((t) => t.id).toSet();
    final soloTracks = tracking.personalGpxTracks
        .where((t) => !campIds.contains(t.id))
        .toList();

    final mergedSaved = <({GpxTrack track, bool isCamp})>[
      for (final t in campOwnTracks) (track: t, isCamp: true),
      for (final t in soloTracks) (track: t, isCamp: false),
    ]..sort((a, b) => b.track.uploadedAt.compareTo(a.track.uploadedAt));

    final drafts = tracking.pendingDrafts;
    final hasAny = drafts.isNotEmpty || mergedSaved.isNotEmpty;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.gpxHistoryScreenTitle)),
      body: ResponsiveContentContainer(
        maxWidth: ScreenBreakpoints.feedMaxWidth,
        child: !hasAny
            ? Padding(
                padding: EdgeInsets.only(
                  bottom: AppTheme.dockClearance(context, extra: 16),
                ),
                child: CenteredInfoMessage(
                  icon: Icons.route_rounded,
                  message: l10n.gpxHistoryEmptyTitle,
                  subtitle: l10n.gpxHistoryEmptySubtitle,
                  buttonText: l10n.gpxHistoryGoToMapBtn,
                  buttonIcon: Icons.map_outlined,
                  onButtonPressed: () => context.go('/map'),
                ),
              )
            : ListView(
                padding: EdgeInsets.fromLTRB(
                  14,
                  10,
                  14,
                  AppTheme.dockClearance(context, extra: 24),
                ),
                children: [
                  if (drafts.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 2, 4, 8),
                      child: Text(
                        l10n.gpxHistoryDraftsHeader(drafts.length),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.amber,
                        ),
                      ),
                    ),
                    ...drafts.map(
                      (d) => GpxPendingDraftCard(
                        draft: d,
                        l10n: l10n,
                        onOpenTrim: () => _openDraftTrim(context, ref, d),
                        onDelete: () => _confirmDeleteDraft(context, ref, d),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (mergedSaved.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 2, 4, 8),
                      child: Text(
                        l10n.gpxHistorySavedHeader(mergedSaved.length),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.mutedText(context),
                        ),
                      ),
                    ),
                    ...mergedSaved.map((entry) {
                      final t = entry.track;
                      final campName = entry.isCamp && bundle != null
                          ? bundle.camp.name
                          : 'PdF Points Solo';
                      return GpxSavedTrackCard(
                        track: t,
                        l10n: l10n,
                        sourceTag: entry.isCamp
                            ? l10n.gpxHistoryCampTag
                            : l10n.gpxHistorySoloTag,
                        onShowOnMap: () {
                          ref
                              .read(trackingControllerProvider.notifier)
                              .requestMapFocusTrack(t.id);
                          context.go('/map');
                        },
                        onShareStrava: () => exportMapTrackGpx(
                          track: t,
                          campName: campName,
                          l10n: l10n,
                          onSnack: AppSnackBar.instance.showInfo,
                        ),
                        onDownload: () => exportMapTrackGpx(
                          track: t,
                          campName: campName,
                          l10n: l10n,
                          onSnack: AppSnackBar.instance.showInfo,
                          preferDirectDownload: true,
                        ),
                        onReTrim: () => _reTrimTrack(
                          context,
                          ref,
                          track: t,
                          isCampTrack: entry.isCamp,
                          campId: bundle?.camp.id,
                        ),
                        onDelete: () => _confirmDeleteSaved(
                          context,
                          ref,
                          track: t,
                          isCampTrack: entry.isCamp,
                          campId: bundle?.camp.id,
                        ),
                      );
                    }),
                  ],
                  if (bundle != null) ...[
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Text(
                        l10n.gpxHistoryColleaguesHint,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.mutedText(context),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}
