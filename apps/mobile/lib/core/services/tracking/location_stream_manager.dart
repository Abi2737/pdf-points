import 'dart:async';

import 'package:geolocator/geolocator.dart';

import '../../../domain/logic/gpx_logic.dart';
import 'location_source_service.dart';
import 'tracking_state.dart';

typedef PointCallback = Future<void> Function(
  GpxPoint point, {
  required bool simulated,
  bool forcePublish,
  bool bypassDistanceFilter,
});

/// Manages active GPS stream subscriptions, demo simulation timers, and
/// 30-second stationary heartbeats for [TrackingController].
class LocationStreamManager {
  final LocationSourceService _source;
  StreamSubscription<Position>? _posSub;
  Timer? _demoTimer;
  Timer? _heartbeatTimer;
  int _demoStepIndex = 0;

  LocationStreamManager(this._source);

  Future<({bool started, GpsErrorKind? error, String? notice})> startRealStream({
    required bool highAccuracy,
    required PointCallback onPoint,
    required void Function(String notice) onStreamError,
    required bool Function() isMounted,
  }) async {
    await stopAll();

    final perm = await _source.ensureLocationPermission();
    if (!perm.granted) {
      return (started: false, error: perm.error, notice: null);
    }

    try {
      _posSub = _source.positionStream(highAccuracy: highAccuracy).listen(
        (pos) => onPoint(_source.positionToGpxPoint(pos), simulated: false),
        onError: (_) {
          if (!isMounted()) return;
          onStreamError('Semnal GPS pierdut temporar — reîncerc automat.');
        },
      );

      unawaited(
        _source
            .getCurrentPosition(
              highAccuracy: highAccuracy,
              timeLimit: const Duration(seconds: 12),
            )
            .then((pos) {
          if (!isMounted()) return;
          onPoint(
            _source.positionToGpxPoint(pos),
            simulated: false,
            forcePublish: true,
          );
        }).catchError((_) {}),
      );
      return (started: true, error: null, notice: null);
    } catch (_) {
      return (
        started: false,
        error: null,
        notice: 'Nu am putut porni fluxul GPS. Verifică permisiunile de locație.',
      );
    }
  }

  void startDemoSimulation({
    required PointCallback onPoint,
    required bool Function() isMounted,
    required bool Function() shouldContinue,
    required bool Function() isRecording,
  }) {
    _posSub?.cancel();
    _posSub = null;
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    _demoTimer?.cancel();
    _demoStepIndex = 0;

    void emitStep({bool forcePublish = false}) {
      if (!isMounted()) return;
      const waypoints = LocationSourceService.demoRunWaypoints;
      final wp = waypoints[_demoStepIndex % waypoints.length];
      _demoStepIndex++;
      onPoint(
        GpxPoint(
          lat: wp.lat,
          lng: wp.lng,
          altitudeM: wp.alt,
          speedMps: 9.2,
          accuracyM: 6,
          timestamp: DateTime.now().toUtc(),
        ),
        simulated: true,
        forcePublish: forcePublish,
        bypassDistanceFilter: true,
      );
    }

    emitStep(forcePublish: true);
    _demoTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (!shouldContinue()) {
        _demoTimer?.cancel();
        return;
      }
      if (isRecording()) emitStep();
    });
  }

  void startStationaryHeartbeat({
    required bool Function() isMounted,
    required TrackingState Function() readState,
    required PointCallback onPoint,
  }) {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      final s = readState();
      if (!isMounted() || !s.isRecordingGpx || s.isSimulatedDemo) return;
      final cur = s.currentPosition;
      if (cur == null) return;
      final now = DateTime.now().toUtc();
      if (s.activeTrackPoints.isEmpty ||
          now.difference(s.activeTrackPoints.last.timestamp) >=
              const Duration(seconds: 28)) {
        onPoint(
          GpxPoint(
            lat: cur.lat,
            lng: cur.lng,
            altitudeM: cur.altitudeM,
            speedMps: 0,
            accuracyM: cur.accuracyM,
            timestamp: now,
          ),
          simulated: false,
          bypassDistanceFilter: true,
        );
      }
    });
  }

  void cancelHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
  }

  Future<void> stopAll() async {
    await _posSub?.cancel();
    _posSub = null;
    _demoTimer?.cancel();
    _demoTimer = null;
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
  }

  void dispose() {
    _posSub?.cancel();
    _demoTimer?.cancel();
    _heartbeatTimer?.cancel();
  }
}
