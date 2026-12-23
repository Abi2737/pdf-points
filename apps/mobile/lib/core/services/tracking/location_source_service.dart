import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../../domain/logic/gpx_logic.dart';
import 'tracking_state.dart';

/// Encapsulates platform-specific GPS permissions, Android Foreground Service /
/// iOS Background Location settings, single-fix requests, and demo run waypoints.
class LocationSourceService {
  const LocationSourceService();

  /// Realistic Poiana Brașov descent (Postăvarul Express -> Sulinar / Drumul Roșu)
  /// used ONLY when explicitly requested ("Simulează traseu Demo") or in widget tests.
  static const List<({double lat, double lng, double alt})> demoRunWaypoints = [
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

  GpxPoint positionToGpxPoint(Position pos) => GpxPoint(
        lat: pos.latitude,
        lng: pos.longitude,
        altitudeM: pos.altitude.isFinite ? pos.altitude : 0,
        speedMps: pos.speed.isFinite && pos.speed >= 0 ? pos.speed : 0,
        accuracyM: pos.accuracy.isFinite ? pos.accuracy : 0,
        timestamp: DateTime.now().toUtc(),
      );

  LocationSettings buildLocationSettings({required bool highAccuracy}) {
    if (kIsWeb) {
      return LocationSettings(
        accuracy: highAccuracy ? LocationAccuracy.high : LocationAccuracy.medium,
        distanceFilter: highAccuracy ? 5 : 40,
      );
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return AndroidSettings(
        accuracy: highAccuracy ? LocationAccuracy.best : LocationAccuracy.medium,
        distanceFilter: highAccuracy ? 5 : 40,
        intervalDuration: Duration(seconds: highAccuracy ? 3 : 30),
        foregroundNotificationConfig: ForegroundNotificationConfig(
          notificationTitle: highAccuracy
              ? 'PdF Points · Înregistrare GPX'
              : 'PdF Points · Locație activă (3 min)',
          notificationText: highAccuracy
              ? 'GPS activ — traseul se salvează automat local.'
              : 'Pinul tău se actualizează discret pentru colegi.',
          notificationChannelName: 'PdF Points GPS & GPX',
          enableWakeLock: highAccuracy,
          setOngoing: true,
          color: const Color(0xFF234B4B),
        ),
      );
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return AppleSettings(
        accuracy: highAccuracy ? LocationAccuracy.best : LocationAccuracy.medium,
        activityType: ActivityType.fitness,
        distanceFilter: highAccuracy ? 5 : 40,
        pauseLocationUpdatesAutomatically: !highAccuracy,
        allowBackgroundLocationUpdates: true,
        showBackgroundLocationIndicator: true,
      );
    }
    return LocationSettings(
      accuracy: highAccuracy ? LocationAccuracy.high : LocationAccuracy.medium,
      distanceFilter: highAccuracy ? 5 : 40,
    );
  }

  Future<bool> openDeviceLocationSettings({bool locationService = false}) async {
    if (kIsWeb) return false;
    try {
      if (locationService) {
        return await Geolocator.openLocationSettings();
      }
      return await Geolocator.openAppSettings();
    } catch (_) {
      return false;
    }
  }

  Future<({bool granted, GpsErrorKind? error})> ensureLocationPermission() async {
    try {
      if (!kIsWeb) {
        final enabled = await Geolocator.isLocationServiceEnabled()
            .timeout(const Duration(seconds: 4));
        if (!enabled) {
          return (granted: false, error: GpsErrorKind.serviceDisabled);
        }
      }
      var perm = await Geolocator.checkPermission()
          .timeout(const Duration(seconds: 5));
      if (perm == LocationPermission.deniedForever) {
        return (granted: false, error: GpsErrorKind.permissionBlocked);
      }
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission()
            .timeout(const Duration(seconds: 30));
        if (kIsWeb && perm == LocationPermission.deniedForever) {
          final recheck = await Geolocator.checkPermission()
              .timeout(const Duration(seconds: 4));
          if (recheck == LocationPermission.whileInUse ||
              recheck == LocationPermission.always) {
            return (granted: true, error: null);
          }
          if (recheck == LocationPermission.denied) {
            return (granted: false, error: GpsErrorKind.permissionDenied);
          }
          return (granted: false, error: GpsErrorKind.permissionBlocked);
        }
      }
      if (perm == LocationPermission.deniedForever) {
        return (granted: false, error: GpsErrorKind.permissionBlocked);
      }
      final ok = perm == LocationPermission.whileInUse ||
          perm == LocationPermission.always;
      return (granted: ok, error: ok ? null : GpsErrorKind.permissionDenied);
    } catch (_) {
      return (granted: false, error: GpsErrorKind.signalUnavailable);
    }
  }

  Stream<Position> positionStream({required bool highAccuracy}) {
    return Geolocator.getPositionStream(
      locationSettings: buildLocationSettings(highAccuracy: highAccuracy),
    );
  }

  Future<Position> getCurrentPosition({
    required bool highAccuracy,
    Duration timeLimit = const Duration(seconds: 15),
  }) {
    return Geolocator.getCurrentPosition(
      locationSettings: LocationSettings(
        accuracy: highAccuracy ? LocationAccuracy.high : LocationAccuracy.medium,
        timeLimit: timeLimit,
      ),
    );
  }

  /// Acquires a single real GPS fix (checking permissions first).
  Future<({GpxPoint? point, GpsErrorKind? error, bool permissionDenied})>
      fetchSingleFix() async {
    final perm = await ensureLocationPermission();
    if (!perm.granted) {
      return (point: null, error: perm.error, permissionDenied: true);
    }
    try {
      final pos = await getCurrentPosition(highAccuracy: true);
      return (
        point: positionToGpxPoint(pos),
        error: null,
        permissionDenied: false,
      );
    } catch (_) {
      return (
        point: null,
        error: GpsErrorKind.signalUnavailable,
        permissionDenied: false,
      );
    }
  }
}
