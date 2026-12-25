import '../models/tracking_models.dart';

/// Backend-agnostic interface for 1-tap camp alerts, live instructor locations, and GPX tracks.
abstract class TrackingAlertRepository {
  Stream<List<CampAlert>> watchAlerts(String campId);
  Stream<List<LiveLocation>> watchLiveLocations(String campId);
  Stream<List<GpxTrack>> watchGpxTracks(String campId);

  Future<void> addAlert({
    required String campId,
    required CampAlert alert,
  });

  Future<void> resolveAlert({
    required String campId,
    required String alertId,
  });

  /// Publishes an instructor's latest location pin (throttled every ~3 min, or 30s in Search Boost).
  Future<void> upsertLiveLocation({
    required String campId,
    required LiveLocation location,
  });

  /// Uploads a GPX 1.1 track to storage and saves its metadata & simplified polyline.
  Future<void> saveGpxTrack({
    required String campId,
    required GpxTrack track,
    required String gpxXmlContent,
  });

  /// Deletes a saved GPX track metadata document (and best-effort its Storage object).
  Future<void> deleteGpxTrack({
    required String campId,
    required String trackId,
    String? storagePath,
  });
}
