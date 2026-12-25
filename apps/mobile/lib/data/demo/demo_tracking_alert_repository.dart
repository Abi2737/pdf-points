import '../../domain/models/tracking_models.dart';
import '../../domain/repositories/tracking_alert_repository.dart';
import 'demo_store.dart';

class LocalDemoTrackingAlertRepository implements TrackingAlertRepository {
  final LocalDemoStore _store;

  LocalDemoTrackingAlertRepository(this._store);

  @override
  Stream<List<CampAlert>> watchAlerts(String campId) async* {
    await _store.ensureLoaded();
    yield _store.bundles[campId]?.alerts ?? const [];
    await for (final _ in _store.changes) {
      yield _store.bundles[campId]?.alerts ?? const [];
    }
  }

  @override
  Stream<List<LiveLocation>> watchLiveLocations(String campId) async* {
    await _store.ensureLoaded();
    yield _store.bundles[campId]?.liveLocations ?? const [];
    await for (final _ in _store.changes) {
      yield _store.bundles[campId]?.liveLocations ?? const [];
    }
  }

  @override
  Stream<List<GpxTrack>> watchGpxTracks(String campId) async* {
    await _store.ensureLoaded();
    yield _store.bundles[campId]?.gpxTracks ?? const [];
    await for (final _ in _store.changes) {
      yield _store.bundles[campId]?.gpxTracks ?? const [];
    }
  }

  @override
  Future<void> addAlert({
    required String campId,
    required CampAlert alert,
  }) async {
    await _store.ensureLoaded();
    final b = _store.bundles[campId];
    if (b == null) return;
    _store.bundles[campId] = b.copyWith(alerts: [alert, ...b.alerts]);
    await _store.persist();
  }

  @override
  Future<void> resolveAlert({
    required String campId,
    required String alertId,
  }) async {
    await _store.ensureLoaded();
    final b = _store.bundles[campId];
    if (b == null) return;
    final now = DateTime.now().toIso8601String();
    final next = b.alerts
        .map(
          (a) => a.id == alertId
              ? a.copyWith(status: 'resolved', resolvedAt: now)
              : a,
        )
        .toList();
    _store.bundles[campId] = b.copyWith(alerts: next);
    await _store.persist();
  }

  @override
  Future<void> upsertLiveLocation({
    required String campId,
    required LiveLocation location,
  }) async {
    await _store.ensureLoaded();
    final b = _store.bundles[campId];
    if (b == null) return;
    final next = b.liveLocations
        .where((l) => l.instructorUid != location.instructorUid)
        .toList()
      ..insert(0, location);
    _store.bundles[campId] = b.copyWith(liveLocations: next);
    await _store.persist();
  }

  @override
  Future<void> saveGpxTrack({
    required String campId,
    required GpxTrack track,
    required String gpxXmlContent,
  }) async {
    await _store.ensureLoaded();
    final b = _store.bundles[campId];
    if (b == null) return;
    final next = [track, ...b.gpxTracks.where((t) => t.id != track.id)];
    _store.bundles[campId] = b.copyWith(gpxTracks: next);
    await _store.persist();
  }

  @override
  Future<void> deleteGpxTrack({
    required String campId,
    required String trackId,
    String? storagePath,
  }) async {
    await _store.ensureLoaded();
    final b = _store.bundles[campId];
    if (b == null) return;
    final next = b.gpxTracks.where((t) => t.id != trackId).toList();
    _store.bundles[campId] = b.copyWith(gpxTracks: next);
    await _store.persist();
  }
}
