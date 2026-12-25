import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/logic/gpx_logic.dart';
import '../../domain/models/tracking_models.dart';
import '../services/tracking/gpx_draft_storage.dart';
import '../services/tracking/gpx_persistence_helper.dart';
import '../services/tracking/gpx_track_builder.dart';
import '../services/tracking/location_source_service.dart';
import '../services/tracking/location_stream_manager.dart';
import '../services/tracking/tracking_state.dart';
import '../utils/gpx_platform_helper.dart';
import 'app_providers.dart';

export '../services/tracking/tracking_state.dart';

/// Orchestrates real-GPS tracking, GPX crash-recovery recording, Search Boost,
/// and throttled instructor pin publishing via focused tracking services.
class TrackingController extends StateNotifier<TrackingState> {
  final Ref _ref;
  final GpxDraftStorage _storage;
  final LocationSourceService _locationSource;
  final LocationStreamManager _streams;
  final GpxTrackBuilder _trackBuilder;
  final GpxPersistenceHelper _persistence;

  Timer? _boostExpiryTimer;
  bool _batteryTipDismissed = false;

  TrackingController(
    this._ref, {
    GpxDraftStorage storage = const GpxDraftStorage(),
    LocationSourceService locationSource = const LocationSourceService(),
    GpxTrackBuilder trackBuilder = const GpxTrackBuilder(),
  })  : _storage = storage,
        _locationSource = locationSource,
        _streams = LocationStreamManager(locationSource),
        _trackBuilder = trackBuilder,
        _persistence = GpxPersistenceHelper(
          storage: storage,
          trackBuilder: trackBuilder,
        ),
        super(const TrackingState()) {
    _loadLocalTrackingData();
  }

  Future<void> _loadLocalTrackingData() async {
    final loaded = await _storage.loadLocalData();
    if (!mounted) return;
    state = state.copyWith(
      personalGpxTracks: loaded.personalTracks,
      pendingDrafts: loaded.pendingDrafts,
    );
  }

  Future<void> discardDraft({String? draftId}) async {
    final remaining = await _persistence.removeDraft(
      currentDrafts: state.pendingDrafts,
      draftId: draftId,
    );
    if (mounted) state = state.copyWith(pendingDrafts: remaining);
  }

  void requestMapFocusTrack(String? trackId) => state = state.copyWith(
        pendingMapFocusTrackId: trackId,
        clearPendingMapFocusTrackId: trackId == null,
      );

  Future<GpxDraftForTrim?> loadDraftForReTrim(
    GpxTrack track, {
    required bool isCampTrack,
    String? campId,
  }) =>
      _persistence.loadDraftForReTrim(
        track: track, isCampTrack: isCampTrack, campId: campId,
      );

  Future<void> deleteSavedTrack(
    GpxTrack track, {
    required bool isCampTrack,
    String? campId,
  }) async {
    final nextPersonal = await _persistence.deleteTrack(
      track: track,
      isCampTrack: isCampTrack,
      campId: campId,
      currentPersonalTracks: state.personalGpxTracks,
      trackingRepo: _ref.read(trackingAlertRepositoryProvider),
    );
    if (nextPersonal != null && mounted) {
      state = state.copyWith(personalGpxTracks: nextPersonal);
    }
  }

  Future<bool> openDeviceLocationSettings({bool locationService = false}) =>
      _locationSource.openDeviceLocationSettings(locationService: locationService);

  Future<bool> openBatteryOptimizationSettings() async {
    final opened = await _locationSource.openBatteryOptimizationSettings();
    if (opened && mounted) {
      state = state.copyWith(androidBatteryRestricted: false);
    }
    return opened;
  }

  void dismissBatteryOptimizationTip() {
    _batteryTipDismissed = true;
    state = state.copyWith(androidBatteryRestricted: false);
  }

  /// Requests a single fresh real GPS fix to center the map on the user's real location.
  Future<GpxPoint?> fetchCurrentRealLocation() async {
    if (_ref.read(forceSimulatedGpsProvider)) {
      final wp = LocationSourceService.demoRunWaypoints.first;
      final pt = GpxPoint(lat: wp.lat, lng: wp.lng, altitudeM: wp.alt, timestamp: DateTime.now().toUtc());
      state = state.copyWith(currentPosition: pt);
      return pt;
    }
    final res = await _locationSource.fetchSingleFix();
    if (res.point == null) {
      state = state.copyWith(gpsPermissionDenied: res.permissionDenied, gpsErrorKind: res.error);
      return null;
    }
    final pt = res.point!;
    state = state.copyWith(
      currentPosition: pt,
      insidePoianaGeofence: GpxLogic.isInsidePoianaGeofence(pt.lat, pt.lng),
      gpsPermissionDenied: false, clearGpsError: true,
      isSimulatedDemo: false, clearStatusNotice: true,
    );
    return pt;
  }

  Future<bool> toggleLocationSharing() async {
    if (state.isSharingLocation && !state.isRecordingGpx) {
      await _stopStreamsIfIdle(stopSharing: true);
      return true;
    }
    if (!state.isSharingLocation) {
      state = state.copyWith(
        isSharingLocation: true, gpsPermissionDenied: false,
        clearGpsError: true, clearStatusNotice: true,
      );
      if (!await _startLocationSource(highAccuracy: state.isRecordingGpx)) {
        state = state.copyWith(isSharingLocation: false);
        return false;
      }
    }
    return true;
  }

  /// Starts real-GPS GPX recording with Wake Lock and automatic local crash recovery.
  Future<bool> startGpxRecording() async {
    if (state.isRecordingGpx) return true;
    state = state.copyWith(
      isRecordingGpx: true, isSharingLocation: true,
      wakeLockActive: kIsWeb ? acquirePwaWakeLock() : false,
      isSimulatedDemo: false, gpsPermissionDenied: false,
      activeTrackPoints: const [], recordingStartedAt: DateTime.now().toUtc(),
      clearStatusNotice: true,
    );
    if (!await _startLocationSource(highAccuracy: true)) {
      releasePwaWakeLock();
      state = state.copyWith(
        isRecordingGpx: false, isSharingLocation: false,
        wakeLockActive: false, clearRecordingStartedAt: true,
      );
      return false;
    }
    if (!_batteryTipDismissed && !_ref.read(forceSimulatedGpsProvider)) {
      final ignoring = await _locationSource.isIgnoringBatteryOptimizations();
      if (mounted && !ignoring) {
        state = state.copyWith(androidBatteryRestricted: true);
      }
    }
    return true;
  }

  /// Explicitly starts a simulated Poiana Brașov run (for testing indoors without GPS).
  void startSimulatedDemoGpx() {
    state = state.copyWith(
      isRecordingGpx: true, isSharingLocation: true, isSimulatedDemo: true,
      gpsPermissionDenied: false, activeTrackPoints: const [],
      recordingStartedAt: DateTime.now().toUtc(), clearStatusNotice: true,
    );
    _startDemoSimulation();
  }

  /// Stops active GPS recording and returns points + auto-trim suggestion for review.
  Future<GpxDraftForTrim?> stopRecordingForReview() async {
    if (!state.isRecordingGpx) return null;
    final now = DateTime.now().toUtc();
    final points = _trackBuilder.finalizeRecordedPoints(state.activeTrackPoints, now);
    final startedAt = state.recordingStartedAt ?? (points.isNotEmpty ? points.first.timestamp : now);

    releasePwaWakeLock();
    final keepSharing = state.isSearchBoostActive;
    state = state.copyWith(
      isRecordingGpx: false, isSharingLocation: keepSharing, wakeLockActive: false,
      activeTrackPoints: const [], clearRecordingStartedAt: true,
      androidBatteryRestricted: false,
    );

    if (!keepSharing) {
      await _stopStreamsIfIdle(stopSharing: true);
    } else {
      await _startLocationSource(highAccuracy: false);
    }
    if (points.length < 2) {
      await _storage.clearActiveRecordingDraft();
      return null;
    }

    final saved = await _persistence.saveStoppedRecordingDraft(
      points: points, startedAt: startedAt, stoppedAt: now,
      currentDrafts: state.pendingDrafts,
    );
    if (mounted) state = state.copyWith(pendingDrafts: saved.updatedDrafts);
    return saved.draft;
  }

  /// Saves the visually-trimmed GPX track to the active camp or personal local history.
  Future<SavedGpxResult?> commitTrimmedGpx({
    required List<GpxPoint> trimmedPoints,
    required String trackName,
    required GpxActivityType activityType,
    String? draftId,
    String? existingTrackId,
    bool? forceCampTrack,
  }) async {
    if (trimmedPoints.length < 2) return null;
    final bundle = _ref.read(activeCampCoreBundleProvider).valueOrNull;
    final day = bundle != null
        ? _ref.read(effectiveSkiDayProvider)
        : DateTime.now().toIso8601String().substring(0, 10);
    final outcome = await _persistence.commitTrack(
      trimmedPoints: trimmedPoints, trackName: trackName, activityType: activityType,
      bundle: bundle, user: _ref.read(currentUserProvider).valueOrNull, day: day,
      currentPersonalTracks: state.personalGpxTracks,
      trackingRepo: _ref.read(trackingAlertRepositoryProvider),
      existingTrackId: existingTrackId, forceCampTrack: forceCampTrack,
    );
    if (outcome.updatedPersonal != null && mounted) {
      state = state.copyWith(personalGpxTracks: outcome.updatedPersonal);
    }
    if (existingTrackId == null) await discardDraft(draftId: draftId);
    return outcome.result;
  }

  Future<void> activateSearchBoost() async {
    final until = DateTime.now().add(kSearchBoostDuration);
    _boostExpiryTimer?.cancel();
    _boostExpiryTimer = Timer(kSearchBoostDuration, () {
      if (mounted) state = state.copyWith(clearSearchBoost: true);
    });
    state = state.copyWith(isSharingLocation: true, searchBoostUntil: until, clearStatusNotice: true);
    await _startLocationSource(highAccuracy: true);
    final cur = state.currentPosition;
    if (cur != null) await _publishLocation(cur, force: true);
  }

  Future<void> stopSearchBoost() async {
    _boostExpiryTimer?.cancel();
    state = state.copyWith(clearSearchBoost: true);
  }

  Future<bool> _startLocationSource({required bool highAccuracy}) async {
    if (_ref.read(forceSimulatedGpsProvider)) {
      _startDemoSimulation();
      return true;
    }
    final l10n = _ref.read(l10nProvider);
    final res = await _streams.startRealStream(
      highAccuracy: highAccuracy,
      onPoint: _onNewPoint,
      onStreamError: (notice) => state = state.copyWith(statusNotice: notice),
      isMounted: () => mounted,
      notificationCopy: TrackingNotificationCopy(
        title: highAccuracy ? l10n.gpxNotifRecordingTitle : l10n.gpxNotifPinTitle,
        text: highAccuracy ? l10n.gpxNotifRecordingBody : l10n.gpxNotifPinBody,
        channelName: l10n.gpxNotifChannelName,
      ),
      streamLostMessage: l10n.gpsStreamLostNotice,
      streamFailedMessage: l10n.gpsStreamStartFailedNotice,
    );
    if (!res.started) {
      state = state.copyWith(
        gpsPermissionDenied: true, gpsErrorKind: res.error, statusNotice: res.notice,
      );
    }
    return res.started;
  }

  void _startDemoSimulation() => _streams.startDemoSimulation(
        onPoint: _onNewPoint,
        isMounted: () => mounted,
        shouldContinue: () => state.isRecordingGpx || state.isSharingLocation,
        isRecording: () => state.isRecordingGpx,
      );

  Future<void> _onNewPoint(
    GpxPoint point, {
    required bool simulated,
    bool forcePublish = false,
    bool bypassDistanceFilter = false,
  }) async {
    if (!mounted) return;
    final maxAccuracyM = state.isRecordingGpx ? 50.0 : 100.0;
    if (!simulated && state.activeTrackPoints.isNotEmpty && point.accuracyM > maxAccuracyM) {
      return;
    }
    final inside = GpxLogic.isInsidePoianaGeofence(point.lat, point.lng);
    var nextPoints = state.activeTrackPoints;
    if (state.isRecordingGpx) {
      final appended = _trackBuilder.appendPointIfSignificant(
        currentPoints: nextPoints, point: point, bypassDistanceFilter: bypassDistanceFilter,
      );
      if (appended != null) {
        nextPoints = appended;
        unawaited(_storage.persistActiveDraft(nextPoints, state.recordingStartedAt));
      }
    }
    state = state.copyWith(
      currentPosition: point, activeTrackPoints: nextPoints,
      insidePoianaGeofence: inside, isSimulatedDemo: simulated,
      gpsPermissionDenied: false, clearStatusNotice: true,
    );
    if (state.isSharingLocation) await _publishLocation(point, force: forcePublish);
  }

  Future<void> _publishLocation(GpxPoint point, {bool force = false}) async {
    final now = DateTime.now();
    final interval = state.isSearchBoostActive ? kSearchBoostPublishInterval : kNormalPublishInterval;
    if (!force && state.lastPublishedAt != null && now.difference(state.lastPublishedAt!) < interval) {
      return;
    }
    final bundle = _ref.read(activeCampCoreBundleProvider).valueOrNull;
    final user = _ref.read(currentUserProvider).valueOrNull;
    if (bundle == null || user == null) return;
    state = state.copyWith(lastPublishedAt: now);
    await _ref.read(trackingAlertRepositoryProvider).upsertLiveLocation(
          campId: bundle.camp.id,
          location: _trackBuilder.buildLiveLocation(
            bundle: bundle, user: user, point: point, state: state, now: now,
          ),
        );
  }

  Future<void> _stopStreamsIfIdle({required bool stopSharing}) async {
    await _streams.stopAll();
    releasePwaWakeLock();
    if (!stopSharing) return;
    _boostExpiryTimer?.cancel();
    state = state.copyWith(isSharingLocation: false, wakeLockActive: false, clearSearchBoost: true);
  }

  Future<void> stopAll() async {
    await _stopStreamsIfIdle(stopSharing: true);
    state = const TrackingState();
  }

  @override
  void dispose() {
    _streams.dispose();
    _boostExpiryTimer?.cancel();
    releasePwaWakeLock();
    super.dispose();
  }
}

final trackingControllerProvider =
    StateNotifierProvider<TrackingController, TrackingState>((ref) {
  final ctrl = TrackingController(ref);
  ref.listen(currentUserProvider, (_, next) {
    if (next.valueOrNull == null) ctrl.stopAll();
  });
  return ctrl;
});
