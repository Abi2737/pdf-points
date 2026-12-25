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

/// Manages active GPS stream subscriptions and demo simulation timers for
/// [TrackingController]. Does NOT synthesize fake stationary points during
/// GPS dropouts so background gaps remain accurate and never cause straight-line
/// teleports or speed spikes.
class LocationStreamManager {
  final LocationSourceService _source;
  StreamSubscription<Position>? _posSub;
  Timer? _demoTimer;
  int _demoStepIndex = 0;

  LocationStreamManager(this._source);

  Future<({bool started, GpsErrorKind? error, String? notice})> startRealStream({
    required bool highAccuracy,
    required PointCallback onPoint,
    required void Function(String notice) onStreamError,
    required bool Function() isMounted,
    TrackingNotificationCopy? notificationCopy,
    String streamLostMessage = 'GPS signal temporarily lost — retrying.',
    String streamFailedMessage = 'Could not start GPS stream. Check location permissions.',
  }) async {
    await stopAll();

    final perm = await _source.ensureLocationPermission();
    if (!perm.granted) {
      return (started: false, error: perm.error, notice: null);
    }

    // Request Android 13+ POST_NOTIFICATIONS runtime permission BEFORE starting
    // the Foreground Service so the persistent GPX notification is visible.
    await _source.requestAndroidNotificationPermission();

    try {
      _posSub = _source
          .positionStream(
            highAccuracy: highAccuracy,
            notificationCopy: notificationCopy,
          )
          .listen(
        (pos) => onPoint(_source.positionToGpxPoint(pos), simulated: false),
        onError: (_) {
          if (!isMounted()) return;
          onStreamError(streamLostMessage);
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
        notice: streamFailedMessage,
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

  Future<void> stopAll() async {
    await _posSub?.cancel();
    _posSub = null;
    _demoTimer?.cancel();
    _demoTimer = null;
  }

  void dispose() {
    _posSub?.cancel();
    _demoTimer?.cancel();
  }
}
