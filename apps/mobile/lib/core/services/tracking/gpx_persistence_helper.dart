import '../../../domain/logic/gpx_logic.dart';
import '../../../domain/models/camp_models.dart';
import '../../../domain/models/tracking_models.dart';
import '../../../domain/repositories/camp_repository.dart';
import 'gpx_draft_storage.dart';
import 'gpx_track_builder.dart';
import 'tracking_state.dart';

/// Encapsulates saving, re-trimming, and deleting GPX tracks across camp
/// repositories and local personal storage so [TrackingController] stays slim.
class GpxPersistenceHelper {
  final GpxDraftStorage storage;
  final GpxTrackBuilder trackBuilder;

  const GpxPersistenceHelper({
    required this.storage,
    required this.trackBuilder,
  });

  Future<({SavedGpxResult result, List<GpxTrack>? updatedPersonal})> commitTrack({
    required List<GpxPoint> trimmedPoints,
    required String trackName,
    required GpxActivityType activityType,
    required CampBundle? bundle,
    required AppUser? user,
    required String day,
    required List<GpxTrack> currentPersonalTracks,
    required TrackingAlertRepository trackingRepo,
    String? existingTrackId,
    bool? forceCampTrack,
  }) async {
    final saveToCamp = forceCampTrack ?? (bundle != null);
    if (!saveToCamp || bundle == null) {
      final result = trackBuilder.buildPersonalTrack(
        trimmedPoints: trimmedPoints,
        trackName: trackName,
        activityType: activityType,
        day: day,
        user: user,
        existingTrackId: existingTrackId,
      );
      final nextPersonal = [
        result.track,
        ...currentPersonalTracks.where((t) => t.id != result.track.id),
      ];
      await storage.persistPersonalTracks(nextPersonal);
      await storage.cacheTrackPoints(result.track.id, trimmedPoints);
      return (result: result, updatedPersonal: nextPersonal);
    }

    final result = trackBuilder.buildCampTrack(
      bundle: bundle,
      trimmedPoints: trimmedPoints,
      trackName: trackName,
      activityType: activityType,
      day: day,
      user: user,
      existingTrackId: existingTrackId,
    );
    await trackingRepo.saveGpxTrack(
      campId: bundle.camp.id,
      track: result.track,
      gpxXmlContent: result.gpxXml,
    );
    await storage.cacheTrackPoints(result.track.id, trimmedPoints);
    return (result: result, updatedPersonal: null);
  }

  Future<List<GpxTrack>?> deleteTrack({
    required GpxTrack track,
    required bool isCampTrack,
    required String? campId,
    required List<GpxTrack> currentPersonalTracks,
    required TrackingAlertRepository trackingRepo,
  }) async {
    await storage.removeCachedTrackPoints(track.id);
    if (isCampTrack && campId != null && campId.isNotEmpty) {
      await trackingRepo.deleteGpxTrack(
        campId: campId,
        trackId: track.id,
        storagePath: track.storagePath,
      );
      return null;
    }
    final next = currentPersonalTracks.where((t) => t.id != track.id).toList();
    await storage.persistPersonalTracks(next);
    return next;
  }

  Future<GpxDraftForTrim?> loadDraftForReTrim({
    required GpxTrack track,
    required bool isCampTrack,
    String? campId,
  }) async {
    final cached = await storage.loadCachedTrackPoints(track.id);
    return trackBuilder.buildDraftForReTrim(
      track: track,
      cachedPoints: cached,
      isCampTrack: isCampTrack,
      campId: campId,
    );
  }

  Future<List<GpxDraftForTrim>> removeDraft({
    required List<GpxDraftForTrim> currentDrafts,
    String? draftId,
  }) async {
    await storage.clearActiveRecordingDraft();
    if (currentDrafts.isEmpty) return const [];
    final targetId = draftId ?? currentDrafts.first.id;
    final remaining = currentDrafts.where((d) => d.id != targetId).toList();
    await storage.persistPendingDrafts(remaining);
    return remaining;
  }

  /// Creates and persists a newly stopped GPX recording as a pending draft.
  Future<({GpxDraftForTrim draft, List<GpxDraftForTrim> updatedDrafts})>
      saveStoppedRecordingDraft({
    required List<GpxPoint> points,
    required DateTime startedAt,
    required DateTime stoppedAt,
    required List<GpxDraftForTrim> currentDrafts,
  }) async {
    final draft = GpxDraftForTrim(
      id: 'draft-${stoppedAt.millisecondsSinceEpoch}',
      points: points,
      startedAt: startedAt,
      endedAt: points.last.timestamp,
      suggestion: GpxLogic.suggestTrimRange(points),
    );
    final updatedDrafts = [draft, ...currentDrafts];
    await storage.persistPendingDrafts(updatedDrafts);
    await storage.clearActiveRecordingDraft();
    return (draft: draft, updatedDrafts: updatedDrafts);
  }
}
