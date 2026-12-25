import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../domain/logic/gpx_logic.dart';
import '../../../domain/models/tracking_models.dart';
import 'tracking_state.dart';

const _kActiveGpxDraftKey = 'pdf_points_active_gpx_draft_v1';
const _kPendingGpxDraftsKey = 'pdf_points_pending_gpx_drafts_v2';
const _kPersonalGpxTracksKey = 'pdf_points_personal_gpx_tracks_v1';
const _kTrackPointsCacheKey = 'pdf_points_track_points_cache_v1';
const _kMaxPendingDrafts = 15;
const _kMaxCachedTrackPoints = 20;

/// Handles local SharedPreferences persistence for:
/// - live in-progress recording crash-recovery (`_kActiveGpxDraftKey`),
/// - multiple unsaved pending drafts (`_kPendingGpxDraftsKey`),
/// - solo/personal saved GPX tracks (`_kPersonalGpxTracksKey`), and
/// - local full-resolution track points for Re-Trim (`_kTrackPointsCacheKey`).
class GpxDraftStorage {
  const GpxDraftStorage();

  Future<
      ({
        List<GpxTrack> personalTracks,
        List<GpxDraftForTrim> pendingDrafts,
        GpxDraftForTrim? recoveredDraft,
      })> loadLocalData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawTracks = prefs.getString(_kPersonalGpxTracksKey);
      List<GpxTrack> loadedTracks = const [];
      if (rawTracks != null && rawTracks.isNotEmpty) {
        final list = jsonDecode(rawTracks);
        if (list is List) {
          loadedTracks = list
              .whereType<Map<String, dynamic>>()
              .map(GpxTrack.fromJson)
              .toList();
        }
      }

      final drafts = <GpxDraftForTrim>[];
      final rawDrafts = prefs.getString(_kPendingGpxDraftsKey);
      if (rawDrafts != null && rawDrafts.isNotEmpty) {
        final list = jsonDecode(rawDrafts);
        if (list is List) {
          for (final item in list.whereType<Map<String, dynamic>>()) {
            final parsed = _parseDraftMap(item);
            if (parsed != null) drafts.add(parsed);
          }
        }
      }

      // Migrate/recover any active in-progress recording left from a crash or
      // previous app version so nothing already recorded on device is ever lost.
      final rawActive = prefs.getString(_kActiveGpxDraftKey);
      if (rawActive != null && rawActive.isNotEmpty) {
        final decoded = jsonDecode(rawActive);
        if (decoded is Map<String, dynamic>) {
          final recovered = _parseDraftMap(
            decoded,
            fallbackId: 'draft-recovered-${DateTime.now().millisecondsSinceEpoch}',
          );
          if (recovered != null) {
            final alreadyPresent = drafts.any(
              (d) =>
                  d.startedAt.toUtc() == recovered.startedAt.toUtc() &&
                  d.points.length == recovered.points.length,
            );
            if (!alreadyPresent) {
              drafts.insert(0, recovered);
              await _writePendingDrafts(prefs, drafts);
            }
          }
        }
        await prefs.remove(_kActiveGpxDraftKey);
      }

      drafts.sort((a, b) => b.endedAt.compareTo(a.endedAt));
      return (
        personalTracks: loadedTracks,
        pendingDrafts: drafts,
        recoveredDraft: drafts.isNotEmpty ? drafts.first : null,
      );
    } catch (_) {
      return (
        personalTracks: const <GpxTrack>[],
        pendingDrafts: const <GpxDraftForTrim>[],
        recoveredDraft: null,
      );
    }
  }

  GpxDraftForTrim? _parseDraftMap(
    Map<String, dynamic> map, {
    String? fallbackId,
  }) {
    final rawPts = map['points'];
    if (rawPts is! List || rawPts.length < 2) return null;
    final pts = rawPts
        .whereType<Map<String, dynamic>>()
        .map(GpxPoint.fromJson)
        .toList();
    if (pts.length < 2) return null;
    final startedAt =
        DateTime.tryParse(map['startedAt'] as String? ?? '')?.toUtc() ??
            pts.first.timestamp;
    final id = (map['id'] as String?)?.trim();
    return GpxDraftForTrim(
      id: (id != null && id.isNotEmpty)
          ? id
          : (fallbackId ?? 'draft-${startedAt.millisecondsSinceEpoch}'),
      points: pts,
      startedAt: startedAt,
      endedAt: pts.last.timestamp,
      suggestion: GpxLogic.suggestTrimRange(pts),
      isRecovered: true,
    );
  }

  Future<void> persistPersonalTracks(List<GpxTrack> tracks) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kPersonalGpxTracksKey,
        jsonEncode(tracks.map((t) => t.toJson()).toList()),
      );
    } catch (_) {}
  }

  Future<void> persistPendingDrafts(List<GpxDraftForTrim> drafts) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await _writePendingDrafts(prefs, drafts);
    } catch (_) {}
  }

  Future<void> _writePendingDrafts(
    SharedPreferences prefs,
    List<GpxDraftForTrim> drafts,
  ) async {
    final trimmed = drafts.take(_kMaxPendingDrafts).toList();
    if (trimmed.isEmpty) {
      await prefs.remove(_kPendingGpxDraftsKey);
      return;
    }
    final payload = jsonEncode(
      trimmed
          .map(
            (d) => {
              'id': d.id,
              'startedAt': d.startedAt.toUtc().toIso8601String(),
              'points': d.points.map((p) => p.toJson()).toList(),
            },
          )
          .toList(),
    );
    await prefs.setString(_kPendingGpxDraftsKey, payload);
  }

  Future<void> persistActiveDraft(
    List<GpxPoint> points,
    DateTime? startedAt,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (points.isEmpty) {
        await prefs.remove(_kActiveGpxDraftKey);
        return;
      }
      final payload = jsonEncode({
        'startedAt':
            (startedAt ?? points.first.timestamp).toUtc().toIso8601String(),
        'points': points.map((p) => p.toJson()).toList(),
      });
      await prefs.setString(_kActiveGpxDraftKey, payload);
    } catch (_) {}
  }

  Future<void> clearActiveRecordingDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kActiveGpxDraftKey);
    } catch (_) {}
  }

  /// Clears both active recording crash-recovery and all pending drafts.
  Future<void> clearDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kActiveGpxDraftKey);
      await prefs.remove(_kPendingGpxDraftsKey);
    } catch (_) {}
  }

  Future<void> cacheTrackPoints(String trackId, List<GpxPoint> points) async {
    if (points.length < 2) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final map = _readTrackPointsCache(prefs);
      map.remove(trackId);
      map[trackId] = points.map((p) => p.toJson()).toList();
      while (map.length > _kMaxCachedTrackPoints) {
        map.remove(map.keys.first);
      }
      await prefs.setString(_kTrackPointsCacheKey, jsonEncode(map));
    } catch (_) {}
  }

  Future<List<GpxPoint>?> loadCachedTrackPoints(String trackId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final map = _readTrackPointsCache(prefs);
      final raw = map[trackId];
      if (raw is! List || raw.length < 2) return null;
      final pts = raw
          .whereType<Map<String, dynamic>>()
          .map(GpxPoint.fromJson)
          .toList();
      return pts.length >= 2 ? pts : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> removeCachedTrackPoints(String trackId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final map = _readTrackPointsCache(prefs);
      if (map.remove(trackId) != null) {
        await prefs.setString(_kTrackPointsCacheKey, jsonEncode(map));
      }
    } catch (_) {}
  }

  Map<String, dynamic> _readTrackPointsCache(SharedPreferences prefs) {
    final raw = prefs.getString(_kTrackPointsCacheKey);
    if (raw == null || raw.isEmpty) return <String, dynamic>{};
    final decoded = jsonDecode(raw);
    if (decoded is Map<String, dynamic>) return Map<String, dynamic>.from(decoded);
    return <String, dynamic>{};
  }
}
