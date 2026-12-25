import 'package:uuid/uuid.dart';

import '../../../domain/logic/gpx_logic.dart';
import '../../../domain/models/camp_models.dart';
import '../../../domain/models/tracking_models.dart';
import '../../../domain/repositories/camp_repository.dart';
import 'tracking_state.dart';

/// Builds Strava-ready GPX 1.1 payloads, [GpxTrack] models, and [LiveLocation] pins
/// for [TrackingController].
class GpxTrackBuilder {
  static const _uuid = Uuid();

  const GpxTrackBuilder();

  String _safeFilename(String day, String cleanName) {
    final safeSlug = cleanName
        .replaceAll(RegExp(r'[^a-zA-Z0-9._-]+'), '_')
        .replaceAll(RegExp(r'_+'), '_');
    return '${day}_$safeSlug.gpx';
  }

  SavedGpxResult buildPersonalTrack({
    required List<GpxPoint> trimmedPoints,
    required String trackName,
    required GpxActivityType activityType,
    required String day,
    required AppUser? user,
    String? existingTrackId,
  }) {
    final trackId = (existingTrackId != null && existingTrackId.isNotEmpty)
        ? existingTrackId
        : 'gpx-${_uuid.v4().substring(0, 8)}';
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final ownerUid = user?.uid ?? 'solo';
    final ownerName = user?.fullName ?? 'Solo';
    final stats = GpxLogic.computeStats(trimmedPoints);
    final cleanName = trackName.trim().isEmpty
        ? 'Solo · $ownerName ($day)'
        : trackName.trim();
    final gpxXml = GpxLogic.buildGpxXml(
      trackName: cleanName,
      points: trimmedPoints,
      activityType: activityType.gpxTypeValue,
    );
    final track = GpxTrack(
      id: trackId,
      instructorUid: ownerUid,
      instructorName: ownerName,
      groupName: cleanName,
      day: day,
      storagePath: 'personal/$ownerUid/$day/$trackId.gpx',
      simplifiedPolyline: GpxLogic.encodePolyline(trimmedPoints),
      stats: stats,
      startedAt: trimmedPoints.first.timestamp.toUtc().toIso8601String(),
      endedAt: trimmedPoints.last.timestamp.toUtc().toIso8601String(),
      uploadedAt: nowIso,
    );
    return SavedGpxResult(
      track: track,
      gpxXml: gpxXml,
      filename: _safeFilename(day, cleanName),
    );
  }

  SavedGpxResult buildCampTrack({
    required CampBundle bundle,
    required List<GpxPoint> trimmedPoints,
    required String trackName,
    required GpxActivityType activityType,
    required String day,
    required AppUser? user,
    String? existingTrackId,
  }) {
    final trackId = (existingTrackId != null && existingTrackId.isNotEmpty)
        ? existingTrackId
        : 'gpx-${_uuid.v4().substring(0, 8)}';
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final ownerUid = user?.uid ?? 'solo';
    final ownerName = user?.fullName ?? 'Solo';

    final myGroup =
        bundle.groups.where((g) => g.instructorUid == ownerUid).firstOrNull;
    final assocIds = <String>{};
    if (myGroup != null) {
      for (final p in bundle.participants) {
        if (!p.isInstructor && p.currentGroupId == myGroup.id) {
          assocIds.add(p.id);
        }
      }
    }
    final seenTimestamps = <String>{};
    for (final ev in bundle.liftEvents) {
      if (!ev.deleted && ev.day == day && ev.recordedByUid == ownerUid) {
        if (!ev.personIsInstructor) assocIds.add(ev.personId);
        seenTimestamps.add('${ev.liftId}_${ev.timestamp}');
      }
    }

    final stats = GpxLogic.computeStats(
      trimmedPoints,
      liftCount: seenTimestamps.length,
    );
    final storagePath = 'camps/${bundle.camp.id}/gpx/$day/$trackId.gpx';
    final cleanName = trackName.trim().isEmpty
        ? '${bundle.camp.name} · ${myGroup?.name ?? ownerName} ($day)'
        : trackName.trim();
    final gpxXml = GpxLogic.buildGpxXml(
      trackName: cleanName,
      points: trimmedPoints,
      activityType: activityType.gpxTypeValue,
    );
    final track = GpxTrack(
      id: trackId,
      instructorUid: ownerUid,
      instructorName: ownerName,
      groupId: myGroup?.id,
      groupName: myGroup?.name ?? cleanName,
      day: day,
      storagePath: storagePath,
      simplifiedPolyline: GpxLogic.encodePolyline(trimmedPoints),
      stats: stats,
      associatedParticipantIds: assocIds.toList(),
      startedAt: trimmedPoints.first.timestamp.toUtc().toIso8601String(),
      endedAt: trimmedPoints.last.timestamp.toUtc().toIso8601String(),
      uploadedAt: nowIso,
    );
    return SavedGpxResult(
      track: track,
      gpxXml: gpxXml,
      filename: _safeFilename(day, cleanName),
    );
  }

  LiveLocation buildLiveLocation({
    required CampBundle bundle,
    required AppUser user,
    required GpxPoint point,
    required TrackingState state,
    required DateTime now,
  }) {
    final myGroup =
        bundle.groups.where((g) => g.instructorUid == user.uid).firstOrNull;
    final lastLift = bundle.liftEvents
        .where((e) => !e.deleted && e.recordedByUid == user.uid)
        .lastOrNull;
    final mode = state.isSearchBoostActive
        ? TrackingMode.searchBoost
        : (state.isRecordingGpx
            ? TrackingMode.highAccuracyGpx
            : TrackingMode.hybrid);

    return LiveLocation(
      instructorUid: user.uid,
      instructorName: user.fullName,
      groupName: myGroup?.name,
      lat: point.lat,
      lng: point.lng,
      altitudeMeters: point.altitudeM,
      mode: mode,
      lastLiftName: lastLift?.liftName,
      updatedAt: now.toUtc().toIso8601String(),
    );
  }

  /// Appends [point] to [currentPoints] unless it is out-of-order/stale or minor
  /// stationary jitter (< 3 m & < 25 s).
  List<GpxPoint>? appendPointIfSignificant({
    required List<GpxPoint> currentPoints,
    required GpxPoint point,
    required bool bypassDistanceFilter,
  }) {
    if (currentPoints.isNotEmpty) {
      final prev = currentPoints.last;
      if (point.timestamp.isBefore(prev.timestamp)) return null;
      if (!bypassDistanceFilter) {
        final movedM =
            GpxLogic.haversineMeters(prev.lat, prev.lng, point.lat, point.lng);
        final dtSec = point.timestamp.difference(prev.timestamp).inSeconds;
        if (movedM < 3.0 && dtSec < 25) return null;
      }
    }
    return [...currentPoints, point];
  }

  /// Appends a closing stationary anchor if the user stood still for >= 20s before stopping.
  List<GpxPoint> finalizeRecordedPoints(
    List<GpxPoint> rawPoints,
    DateTime now,
  ) {
    final points = List<GpxPoint>.from(rawPoints);
    if (points.isNotEmpty &&
        now.difference(points.last.timestamp) >= const Duration(seconds: 20)) {
      points.add(
        GpxPoint(
          lat: points.last.lat,
          lng: points.last.lng,
          altitudeM: points.last.altitudeM,
          speedMps: 0,
          accuracyM: points.last.accuracyM,
          timestamp: now,
        ),
      );
    }
    return points;
  }

  /// Reconstructs a [GpxDraftForTrim] for re-trimming an already saved [track],
  /// preferring cached full-resolution points and falling back to its polyline.
  GpxDraftForTrim? buildDraftForReTrim({
    required GpxTrack track,
    required List<GpxPoint>? cachedPoints,
    required bool isCampTrack,
    String? campId,
  }) {
    List<GpxPoint> pts;
    if (cachedPoints != null && cachedPoints.length >= 2) {
      pts = cachedPoints;
    } else {
      final decoded = GpxLogic.decodePolyline(track.simplifiedPolyline);
      if (decoded.length < 2) return null;
      final start =
          DateTime.tryParse(track.startedAt)?.toUtc() ?? DateTime.now().toUtc();
      final end = DateTime.tryParse(track.endedAt)?.toUtc() ??
          start.add(
            Duration(minutes: track.stats.durationMinutes.clamp(1, 600)),
          );
      final totalMs =
          end.difference(start).inMilliseconds.clamp(1000, 86400000);
      final stepMs = totalMs / (decoded.length - 1);
      pts = [
        for (var i = 0; i < decoded.length; i++)
          GpxPoint(
            lat: decoded[i].lat,
            lng: decoded[i].lng,
            altitudeM: 1200,
            timestamp: start.add(Duration(milliseconds: (i * stepMs).round())),
          ),
      ];
    }
    return GpxDraftForTrim(
      id: 'retrim-${track.id}',
      points: pts,
      startedAt: pts.first.timestamp,
      endedAt: pts.last.timestamp,
      suggestion: GpxTrimSuggestion(
        startIndex: 0,
        endIndex: pts.length - 1,
      ),
      isRecovered: false,
      existingTrackId: track.id,
      existingIsCampTrack: isCampTrack,
      existingCampId: campId,
      initialTitle: track.groupName ?? track.instructorName,
    );
  }
}
