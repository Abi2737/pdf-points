import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../domain/logic/gpx_logic.dart';
import '../../../domain/models/tracking_models.dart';
import 'tracking_state.dart';

const _kActiveGpxDraftKey = 'pdf_points_active_gpx_draft_v1';
const _kPersonalGpxTracksKey = 'pdf_points_personal_gpx_tracks_v1';

/// Handles local SharedPreferences persistence for crash-recovery GPX drafts
/// and solo/personal GPX tracks.
class GpxDraftStorage {
  const GpxDraftStorage();

  Future<({List<GpxTrack> personalTracks, GpxDraftForTrim? recoveredDraft})>
      loadLocalData() async {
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

      GpxDraftForTrim? draft;
      final raw = prefs.getString(_kActiveGpxDraftKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        final rawPts = decoded['points'];
        if (rawPts is List && rawPts.length >= 2) {
          final pts = rawPts
              .whereType<Map<String, dynamic>>()
              .map(GpxPoint.fromJson)
              .toList();
          if (pts.length >= 2) {
            final startedAt =
                DateTime.tryParse(decoded['startedAt'] as String? ?? '')
                        ?.toUtc() ??
                    pts.first.timestamp;
            draft = GpxDraftForTrim(
              points: pts,
              startedAt: startedAt,
              endedAt: pts.last.timestamp,
              suggestion: GpxLogic.suggestTrimRange(pts),
              isRecovered: true,
            );
          }
        } else {
          await prefs.remove(_kActiveGpxDraftKey);
        }
      }

      return (personalTracks: loadedTracks, recoveredDraft: draft);
    } catch (_) {
      return (personalTracks: const <GpxTrack>[], recoveredDraft: null);
    }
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

  Future<void> clearDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kActiveGpxDraftKey);
    } catch (_) {}
  }
}
