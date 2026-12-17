import 'dart:async';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:uuid/uuid.dart';

import '../../domain/logic/gpx_logic.dart';
import '../../domain/models/tracking_models.dart';
import 'app_providers.dart';

/// Overridable TileProvider for FlutterMap (null uses default NetworkTileProvider;
/// widget tests can override with an in-memory transparent TileProvider).
final mapTileProviderProvider = Provider<TileProvider?>((ref) => null);

/// Overridable in tests to bypass platform Geolocator channels and use Poiana simulation directly.
final forceSimulatedGpsProvider = Provider<bool>((ref) => false);

/// Interval between published instructor pins in normal battery-saving mode.
const Duration kNormalPublishInterval = Duration(minutes: 3);

/// Interval between published instructor pins during 20-min Search Boost.
const Duration kSearchBoostPublishInterval = Duration(seconds: 30);

/// Duration of temporary high-frequency Search Boost mode.
const Duration kSearchBoostDuration = Duration(minutes: 20);

class TrackingState {
  final bool isRecordingGpx;
  final bool isSharingLocation;
  final DateTime? searchBoostUntil;
  final GpxPoint? currentPosition;
  final List<GpxPoint> activeTrackPoints;
  final DateTime? recordingStartedAt;
  final DateTime? lastPublishedAt;
  final bool? insidePoianaGeofence;
  final bool isSimulatedDemo;
  final String? statusNotice;

  const TrackingState({
    this.isRecordingGpx = false,
    this.isSharingLocation = false,
    this.searchBoostUntil,
    this.currentPosition,
    this.activeTrackPoints = const [],
    this.recordingStartedAt,
    this.lastPublishedAt,
    this.insidePoianaGeofence,
    this.isSimulatedDemo = false,
    this.statusNotice,
  });

  bool get isSearchBoostActive =>
      searchBoostUntil != null && DateTime.now().isBefore(searchBoostUntil!);

  GpxTrackStats get liveStats => GpxLogic.computeStats(activeTrackPoints);

  TrackingState copyWith({
    bool? isRecordingGpx,
    bool? isSharingLocation,
    DateTime? searchBoostUntil,
    bool clearSearchBoost = false,
    GpxPoint? currentPosition,
    List<GpxPoint>? activeTrackPoints,
    DateTime? recordingStartedAt,
    bool clearRecordingStartedAt = false,
    DateTime? lastPublishedAt,
    bool? insidePoianaGeofence,
    bool? isSimulatedDemo,
    String? statusNotice,
    bool clearStatusNotice = false,
  }) {
    return TrackingState(
      isRecordingGpx: isRecordingGpx ?? this.isRecordingGpx,
      isSharingLocation: isSharingLocation ?? this.isSharingLocation,
      searchBoostUntil:
          clearSearchBoost ? null : (searchBoostUntil ?? this.searchBoostUntil),
      currentPosition: currentPosition ?? this.currentPosition,
      activeTrackPoints: activeTrackPoints ?? this.activeTrackPoints,
      recordingStartedAt: clearRecordingStartedAt
          ? null
          : (recordingStartedAt ?? this.recordingStartedAt),
      lastPublishedAt: lastPublishedAt ?? this.lastPublishedAt,
      insidePoianaGeofence: insidePoianaGeofence ?? this.insidePoianaGeofence,
      isSimulatedDemo: isSimulatedDemo ?? this.isSimulatedDemo,
      statusNotice:
          clearStatusNotice ? null : (statusNotice ?? this.statusNotice),
    );
  }
}

class SavedGpxResult {
  final GpxTrack track;
  final String gpxXml;

  const SavedGpxResult({required this.track, required this.gpxXml});
}

/// Battery-smart GPS & GPX tracking controller.
/// - Normal / GPX mode publishes instructor pin every 3 minutes.
/// - Search Boost publishes every 30 seconds for 20 minutes, then auto-reverts.
/// - Automatically checks Poiana Brașov 4.2 km geofence.
/// - Gracefully falls back to realistic Poiana Brașov run simulation in Demo Mode
///   when running on desktop/PWA without GPS hardware.
class TrackingController extends StateNotifier<TrackingState> {
  final Ref _ref;
  static const _uuid = Uuid();

  StreamSubscription<Position>? _posSub;
  Timer? _demoTimer;
  Timer? _boostExpiryTimer;
  int _demoStepIndex = 0;

  /// Realistic Poiana Brașov descent (Postăvarul Express -> Sulinar / Drumul Roșu) for Demo simulation.
  static const List<({double lat, double lng, double alt})> _demoRunWaypoints = [
    (lat: 45.5706, lng: 25.5671, alt: 1602),
    (lat: 45.5724, lng: 25.5682, alt: 1565),
    (lat: 45.5746, lng: 25.5691, alt: 1510),
    (lat: 45.5771, lng: 25.5696, alt: 1445),
    (lat: 45.5794, lng: 25.5680, alt: 1380),
    (lat: 45.5818, lng: 25.5658, alt: 1315),
    (lat: 45.5841, lng: 25.5624, alt: 1245),
    (lat: 45.5863, lng: 25.5591, alt: 1180),
    (lat: 45.5885, lng: 25.5558, alt: 1110),
    (lat: 45.5906, lng: 25.5531, alt: 1045),
  ];

  TrackingController(this._ref) : super(const TrackingState());

  Future<bool> _ensureLocationPermission() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled()
          .timeout(const Duration(seconds: 2));
      if (!enabled) return false;
      var perm = await Geolocator.checkPermission()
          .timeout(const Duration(seconds: 2));
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission()
            .timeout(const Duration(seconds: 15));
      }
      return perm == LocationPermission.whileInUse ||
          perm == LocationPermission.always;
    } catch (_) {
      return false;
    }
  }

  Future<void> toggleLocationSharing() async {
    if (state.isSharingLocation && !state.isRecordingGpx) {
      await _stopStreamsIfIdle(stopSharing: true);
      return;
    }
    if (!state.isSharingLocation) {
      state = state.copyWith(isSharingLocation: true, clearStatusNotice: true);
      await _startLocationSource(highAccuracy: state.isRecordingGpx);
    }
  }

  Future<void> startGpxRecording() async {
    if (state.isRecordingGpx) return;
    final now = DateTime.now().toUtc();
    state = state.copyWith(
      isRecordingGpx: true,
      isSharingLocation: true,
      activeTrackPoints: const [],
      recordingStartedAt: now,
      clearStatusNotice: true,
    );
    await _startLocationSource(highAccuracy: true);
  }

  Future<SavedGpxResult?> stopAndSaveGpx() async {
    if (!state.isRecordingGpx) return null;

    final points = List<GpxPoint>.from(state.activeTrackPoints);
    final startedAt = state.recordingStartedAt ??
        (points.isNotEmpty ? points.first.timestamp : DateTime.now().toUtc());
    final endedAt = DateTime.now().toUtc();

    final keepSharing = state.isSearchBoostActive;
    state = state.copyWith(
      isRecordingGpx: false,
      isSharingLocation: keepSharing,
      activeTrackPoints: const [],
      clearRecordingStartedAt: true,
    );

    if (!keepSharing) {
      await _stopStreamsIfIdle(stopSharing: true);
    } else {
      await _startLocationSource(highAccuracy: false);
    }

    if (points.length < 2) {
      return null;
    }

    final bundle = _ref.read(activeCampBundleProvider).valueOrNull;
    final user = _ref.read(currentUserProvider).valueOrNull;
    final day = _ref.read(effectiveSkiDayProvider);
    if (bundle == null || user == null) return null;

    final myGroup = bundle.groups
        .where((g) => g.instructorUid == user.uid)
        .firstOrNull;

    // Associate all students in instructor's group + any students they recorded lifts for today
    final assocIds = <String>{};
    if (myGroup != null) {
      for (final p in bundle.participants) {
        if (!p.isInstructor && p.currentGroupId == myGroup.id) {
          assocIds.add(p.id);
        }
      }
    }
    int todayLiftCount = 0;
    final seenTimestamps = <String>{};
    for (final ev in bundle.liftEvents) {
      if (!ev.deleted &&
          ev.day == day &&
          ev.recordedByUid == user.uid) {
        if (!ev.personIsInstructor) {
          assocIds.add(ev.personId);
        }
        seenTimestamps.add('${ev.liftId}_${ev.timestamp}');
      }
    }
    todayLiftCount = seenTimestamps.length;

    final stats = GpxLogic.computeStats(points, liftCount: todayLiftCount);
    final trackId = 'gpx-${_uuid.v4().substring(0, 8)}';
    final storagePath = 'camps/${bundle.camp.id}/gpx/$day/$trackId.gpx';
    final trackName = '${bundle.camp.name} · ${myGroup?.name ?? user.fullName} ($day)';
    final gpxXml = GpxLogic.buildGpxXml(trackName: trackName, points: points);

    final track = GpxTrack(
      id: trackId,
      instructorUid: user.uid,
      instructorName: user.fullName,
      groupId: myGroup?.id,
      groupName: myGroup?.name,
      day: day,
      storagePath: storagePath,
      simplifiedPolyline: GpxLogic.encodePolyline(points),
      stats: stats,
      associatedParticipantIds: assocIds.toList(),
      startedAt: startedAt.toIso8601String(),
      endedAt: endedAt.toIso8601String(),
      uploadedAt: endedAt.toIso8601String(),
    );

    await _ref.read(campRepositoryProvider).saveGpxTrack(
          campId: bundle.camp.id,
          track: track,
          gpxXmlContent: gpxXml,
        );

    return SavedGpxResult(track: track, gpxXml: gpxXml);
  }

  Future<void> activateSearchBoost() async {
    final until = DateTime.now().add(kSearchBoostDuration);
    _boostExpiryTimer?.cancel();
    _boostExpiryTimer = Timer(kSearchBoostDuration, () {
      if (!mounted) return;
      state = state.copyWith(clearSearchBoost: true);
    });

    state = state.copyWith(
      isSharingLocation: true,
      searchBoostUntil: until,
      clearStatusNotice: true,
    );
    await _startLocationSource(highAccuracy: true);
    final cur = state.currentPosition;
    if (cur != null) {
      await _publishLocation(cur, force: true);
    }
  }

  Future<void> stopSearchBoost() async {
    _boostExpiryTimer?.cancel();
    state = state.copyWith(clearSearchBoost: true);
  }

  Future<void> _startLocationSource({required bool highAccuracy}) async {
    await _posSub?.cancel();
    _posSub = null;
    _demoTimer?.cancel();
    _demoTimer = null;

    if (_ref.read(forceSimulatedGpsProvider)) {
      _startDemoSimulation();
      return;
    }

    final isDemo = _ref.read(isDemoModeProvider);
    final granted = await _ensureLocationPermission();

    if (granted) {
      try {
        final settings = LocationSettings(
          accuracy:
              highAccuracy ? LocationAccuracy.high : LocationAccuracy.medium,
          distanceFilter: highAccuracy ? 15 : 50,
        );
        // Immediate fix if possible
        try {
          final pos = await Geolocator.getCurrentPosition(
            locationSettings: LocationSettings(
              accuracy: highAccuracy
                  ? LocationAccuracy.high
                  : LocationAccuracy.medium,
              timeLimit: const Duration(seconds: 6),
            ),
          );
          await _onNewPoint(
            GpxPoint(
              lat: pos.latitude,
              lng: pos.longitude,
              altitudeM: pos.altitude,
              speedMps: pos.speed.isFinite && pos.speed >= 0 ? pos.speed : 0,
              timestamp: DateTime.now().toUtc(),
            ),
            simulated: false,
            forcePublish: true,
          );
        } catch (_) {
          // Stream below will deliver fixes
        }

        _posSub = Geolocator.getPositionStream(locationSettings: settings).listen(
          (pos) {
            _onNewPoint(
              GpxPoint(
                lat: pos.latitude,
                lng: pos.longitude,
                altitudeM: pos.altitude,
                speedMps: pos.speed.isFinite && pos.speed >= 0 ? pos.speed : 0,
                timestamp: DateTime.now().toUtc(),
              ),
              simulated: false,
            );
          },
          onError: (_) {
            if (isDemo) {
              _startDemoSimulation();
            }
          },
        );
        return;
      } catch (_) {
        // Fall through to demo simulation or permission notice
      }
    }

    if (isDemo) {
      _startDemoSimulation();
    } else {
      state = state.copyWith(
        isRecordingGpx: false,
        isSharingLocation: false,
        statusNotice:
            'Permisiunea de locație (GPS) este necesară pentru hartă live și GPX.',
      );
    }
  }

  void _startDemoSimulation() {
    _demoTimer?.cancel();
    _demoStepIndex = 0;

    void emitStep({bool forcePublish = false}) {
      if (!mounted) return;
      final wp = _demoRunWaypoints[_demoStepIndex % _demoRunWaypoints.length];
      _demoStepIndex++;
      final point = GpxPoint(
        lat: wp.lat,
        lng: wp.lng,
        altitudeM: wp.alt,
        speedMps: 9.2, // ~33 km/h realistic intermediate ski speed
        timestamp: DateTime.now().toUtc(),
      );
      _onNewPoint(point, simulated: true, forcePublish: forcePublish);
    }

    emitStep(forcePublish: true);
    _demoTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!state.isRecordingGpx && !state.isSharingLocation) {
        _demoTimer?.cancel();
        return;
      }
      if (state.isRecordingGpx) {
        emitStep();
      }
    });
  }

  Future<void> _onNewPoint(
    GpxPoint point, {
    required bool simulated,
    bool forcePublish = false,
  }) async {
    if (!mounted) return;
    final inside = GpxLogic.isInsidePoianaGeofence(point.lat, point.lng);
    final nextPoints = state.isRecordingGpx
        ? [...state.activeTrackPoints, point]
        : state.activeTrackPoints;

    state = state.copyWith(
      currentPosition: point,
      activeTrackPoints: nextPoints,
      insidePoianaGeofence: inside,
      isSimulatedDemo: simulated,
    );

    if (state.isSharingLocation) {
      await _publishLocation(point, force: forcePublish);
    }
  }

  Future<void> _publishLocation(GpxPoint point, {bool force = false}) async {
    final now = DateTime.now();
    final interval = state.isSearchBoostActive
        ? kSearchBoostPublishInterval
        : kNormalPublishInterval;

    if (!force &&
        state.lastPublishedAt != null &&
        now.difference(state.lastPublishedAt!) < interval) {
      return;
    }

    final bundle = _ref.read(activeCampBundleProvider).valueOrNull;
    final user = _ref.read(currentUserProvider).valueOrNull;
    if (bundle == null || user == null) return;

    final myGroup = bundle.groups
        .where((g) => g.instructorUid == user.uid)
        .firstOrNull;
    final lastLift = bundle.liftEvents
        .where((e) => !e.deleted && e.recordedByUid == user.uid)
        .lastOrNull;

    final mode = state.isSearchBoostActive
        ? TrackingMode.searchBoost
        : (state.isRecordingGpx
            ? TrackingMode.highAccuracyGpx
            : TrackingMode.hybrid);

    final loc = LiveLocation(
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

    state = state.copyWith(lastPublishedAt: now);
    await _ref.read(campRepositoryProvider).upsertLiveLocation(
          campId: bundle.camp.id,
          location: loc,
        );
  }

  Future<void> _stopStreamsIfIdle({required bool stopSharing}) async {
    await _posSub?.cancel();
    _posSub = null;
    _demoTimer?.cancel();
    _demoTimer = null;
    if (stopSharing) {
      _boostExpiryTimer?.cancel();
      state = state.copyWith(
        isSharingLocation: false,
        clearSearchBoost: true,
      );
    }
  }

  Future<void> stopAll() async {
    await _stopStreamsIfIdle(stopSharing: true);
    state = const TrackingState();
  }

  @override
  void dispose() {
    _posSub?.cancel();
    _demoTimer?.cancel();
    _boostExpiryTimer?.cancel();
    super.dispose();
  }
}

final trackingControllerProvider =
    StateNotifierProvider<TrackingController, TrackingState>((ref) {
  final ctrl = TrackingController(ref);
  ref.listen(currentUserProvider, (_, next) {
    if (next.valueOrNull == null) {
      ctrl.stopAll();
    }
  });
  return ctrl;
});
