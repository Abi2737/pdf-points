import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../domain/logic/gpx_logic.dart';
import '../../domain/models/tracking_models.dart';
import '../utils/gpx_platform_helper.dart';
import 'app_providers.dart';

const _kActiveGpxDraftKey = 'pdf_points_active_gpx_draft_v1';
const _kPersonalGpxTracksKey = 'pdf_points_personal_gpx_tracks_v1';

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

class GpxDraftForTrim {
  final List<GpxPoint> points;
  final DateTime startedAt;
  final DateTime endedAt;
  final GpxTrimSuggestion suggestion;
  final bool isRecovered;

  const GpxDraftForTrim({
    required this.points,
    required this.startedAt,
    required this.endedAt,
    required this.suggestion,
    this.isRecovered = false,
  });
}

enum GpsErrorKind {
  serviceDisabled,
  permissionDenied,
  permissionBlocked,
  signalUnavailable,
}

class TrackingState {
  final bool isRecordingGpx;
  final bool isSharingLocation;
  final bool wakeLockActive;
  final DateTime? searchBoostUntil;
  final GpxPoint? currentPosition;
  final List<GpxPoint> activeTrackPoints;
  final DateTime? recordingStartedAt;
  final DateTime? lastPublishedAt;
  final bool? insidePoianaGeofence;
  final bool isSimulatedDemo;
  final bool gpsPermissionDenied;
  final GpsErrorKind? gpsErrorKind;
  final String? statusNotice;
  final GpxDraftForTrim? recoveredDraft;
  final List<GpxTrack> personalGpxTracks;

  const TrackingState({
    this.isRecordingGpx = false,
    this.isSharingLocation = false,
    this.wakeLockActive = false,
    this.searchBoostUntil,
    this.currentPosition,
    this.activeTrackPoints = const [],
    this.recordingStartedAt,
    this.lastPublishedAt,
    this.insidePoianaGeofence,
    this.isSimulatedDemo = false,
    this.gpsPermissionDenied = false,
    this.gpsErrorKind,
    this.statusNotice,
    this.recoveredDraft,
    this.personalGpxTracks = const [],
  });

  bool get isSearchBoostActive =>
      searchBoostUntil != null && DateTime.now().isBefore(searchBoostUntil!);

  GpxTrackStats get liveStats => GpxLogic.computeStats(activeTrackPoints);

  TrackingState copyWith({
    bool? isRecordingGpx,
    bool? isSharingLocation,
    bool? wakeLockActive,
    DateTime? searchBoostUntil,
    bool clearSearchBoost = false,
    GpxPoint? currentPosition,
    List<GpxPoint>? activeTrackPoints,
    DateTime? recordingStartedAt,
    bool clearRecordingStartedAt = false,
    DateTime? lastPublishedAt,
    bool? insidePoianaGeofence,
    bool? isSimulatedDemo,
    bool? gpsPermissionDenied,
    GpsErrorKind? gpsErrorKind,
    bool clearGpsError = false,
    String? statusNotice,
    bool clearStatusNotice = false,
    GpxDraftForTrim? recoveredDraft,
    bool clearRecoveredDraft = false,
    List<GpxTrack>? personalGpxTracks,
  }) {
    return TrackingState(
      isRecordingGpx: isRecordingGpx ?? this.isRecordingGpx,
      isSharingLocation: isSharingLocation ?? this.isSharingLocation,
      wakeLockActive: wakeLockActive ?? this.wakeLockActive,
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
      gpsPermissionDenied: gpsPermissionDenied ?? this.gpsPermissionDenied,
      gpsErrorKind:
          clearGpsError ? null : (gpsErrorKind ?? this.gpsErrorKind),
      statusNotice:
          clearStatusNotice ? null : (statusNotice ?? this.statusNotice),
      recoveredDraft:
          clearRecoveredDraft ? null : (recoveredDraft ?? this.recoveredDraft),
      personalGpxTracks: personalGpxTracks ?? this.personalGpxTracks,
    );
  }
}

class SavedGpxResult {
  final GpxTrack track;
  final String gpxXml;
  final String filename;

  const SavedGpxResult({
    required this.track,
    required this.gpxXml,
    required this.filename,
  });
}

/// Real-GPS + battery-smart GPX tracking controller:
/// - Always prefers REAL device GPS (even in Demo Mode), never silently faking coordinates.
/// - PWA: acquires Screen Wake Lock + auto-saves active GPX points locally after every fix
///   so an OS tab kill never loses recorded points.
/// - Native Android: configures persistent Foreground Service notification bar (`ForegroundNotificationConfig`).
/// - Native iOS: configures Background Location (`AppleSettings.allowBackgroundLocationUpdates`).
/// - Publishes instructor pin every 3 minutes (or 30s during 20-min Search Boost).
class TrackingController extends StateNotifier<TrackingState> {
  final Ref _ref;
  static const _uuid = Uuid();

  StreamSubscription<Position>? _posSub;
  Timer? _demoTimer;
  Timer? _heartbeatTimer;
  Timer? _boostExpiryTimer;
  int _demoStepIndex = 0;

  /// Realistic Poiana Brașov descent (Postăvarul Express -> Sulinar / Drumul Roșu)
  /// used ONLY when explicitly requested ("Simulează traseu Demo") or in widget tests.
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

  TrackingController(this._ref) : super(const TrackingState()) {
    _loadLocalTrackingData();
  }

  Future<void> _loadLocalTrackingData() async {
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

      if (!mounted) return;
      state = state.copyWith(
        personalGpxTracks: loadedTracks,
        recoveredDraft: draft,
      );
    } catch (_) {
      // Ignore corrupt local cache
    }
  }

  Future<void> _persistPersonalTracks(List<GpxTrack> tracks) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kPersonalGpxTracksKey,
        jsonEncode(tracks.map((t) => t.toJson()).toList()),
      );
    } catch (_) {}
  }

  Future<void> _persistActiveDraft(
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
        'startedAt': (startedAt ?? points.first.timestamp).toUtc().toIso8601String(),
        'points': points.map((p) => p.toJson()).toList(),
      });
      await prefs.setString(_kActiveGpxDraftKey, payload);
    } catch (_) {
      // Safe no-op in tests without storage
    }
  }

  Future<void> discardDraft() async {
    state = state.copyWith(clearRecoveredDraft: true);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kActiveGpxDraftKey);
    } catch (_) {}
  }

  LocationSettings _buildLocationSettings({required bool highAccuracy}) {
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

  /// Opens Android/iOS system app or location settings directly (returns false on Web/PWA
  /// where browsers forbid opening OS settings programmatically).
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

  Future<({bool granted, GpsErrorKind? error})> _ensureLocationPermission() async {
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
        // Generous timeout while user reads browser/OS permission dialog
        perm = await Geolocator.requestPermission()
            .timeout(const Duration(seconds: 30));
        // On Web, geolocator_web maps indoor GPS timeouts to deniedForever even when user
        // clicked Allow! Re-query browser Permissions API to check real permission state.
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
      return (
        granted: ok,
        error: ok ? null : GpsErrorKind.permissionDenied,
      );
    } catch (_) {
      return (granted: false, error: GpsErrorKind.signalUnavailable);
    }
  }

  /// Requests a single fresh real GPS fix to center the map on the user's real location.
  Future<GpxPoint?> fetchCurrentRealLocation() async {
    if (_ref.read(forceSimulatedGpsProvider)) {
      final wp = _demoRunWaypoints.first;
      final pt = GpxPoint(
        lat: wp.lat,
        lng: wp.lng,
        altitudeM: wp.alt,
        timestamp: DateTime.now().toUtc(),
      );
      state = state.copyWith(currentPosition: pt);
      return pt;
    }

    final perm = await _ensureLocationPermission();
    if (!perm.granted) {
      state = state.copyWith(
        gpsPermissionDenied: true,
        gpsErrorKind: perm.error,
      );
      return null;
    }
    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      final pt = GpxPoint(
        lat: pos.latitude,
        lng: pos.longitude,
        altitudeM: pos.altitude.isFinite ? pos.altitude : 0,
        speedMps: pos.speed.isFinite && pos.speed >= 0 ? pos.speed : 0,
        accuracyM: pos.accuracy.isFinite ? pos.accuracy : 0,
        timestamp: DateTime.now().toUtc(),
      );
      state = state.copyWith(
        currentPosition: pt,
        insidePoianaGeofence: GpxLogic.isInsidePoianaGeofence(pt.lat, pt.lng),
        gpsPermissionDenied: false,
        clearGpsError: true,
        isSimulatedDemo: false,
        clearStatusNotice: true,
      );
      return pt;
    } catch (_) {
      state = state.copyWith(
        gpsErrorKind: GpsErrorKind.signalUnavailable,
      );
      return null;
    }
  }

  Future<bool> toggleLocationSharing() async {
    if (state.isSharingLocation && !state.isRecordingGpx) {
      await _stopStreamsIfIdle(stopSharing: true);
      return true;
    }
    if (!state.isSharingLocation) {
      state = state.copyWith(
        isSharingLocation: true,
        gpsPermissionDenied: false,
        clearGpsError: true,
        clearStatusNotice: true,
      );
      final started = await _startLocationSource(highAccuracy: state.isRecordingGpx);
      if (!started) {
        state = state.copyWith(isSharingLocation: false);
        return false;
      }
    }
    return true;
  }

  /// Starts real-GPS GPX recording (acquires PWA Wake Lock, auto-saves points locally,
  /// and starts Android Foreground Service / iOS Background Location on native).
  Future<bool> startGpxRecording() async {
    if (state.isRecordingGpx) return true;
    final now = DateTime.now().toUtc();
    final wakeLock = kIsWeb ? acquirePwaWakeLock() : false;

    state = state.copyWith(
      isRecordingGpx: true,
      isSharingLocation: true,
      wakeLockActive: wakeLock,
      isSimulatedDemo: false,
      gpsPermissionDenied: false,
      activeTrackPoints: const [],
      recordingStartedAt: now,
      clearRecoveredDraft: true,
      clearStatusNotice: true,
    );

    final started = await _startLocationSource(highAccuracy: true);
    if (!started) {
      releasePwaWakeLock();
      state = state.copyWith(
        isRecordingGpx: false,
        isSharingLocation: false,
        wakeLockActive: false,
        clearRecordingStartedAt: true,
      );
      return false;
    }

    _startStationaryHeartbeat();
    return true;
  }

  /// Explicitly starts a simulated Poiana Brașov run (for testing indoors / desktop without GPS).
  void startSimulatedDemoGpx() {
    _posSub?.cancel();
    _posSub = null;
    _heartbeatTimer?.cancel();
    final now = DateTime.now().toUtc();
    state = state.copyWith(
      isRecordingGpx: true,
      isSharingLocation: true,
      isSimulatedDemo: true,
      gpsPermissionDenied: false,
      activeTrackPoints: const [],
      recordingStartedAt: now,
      clearRecoveredDraft: true,
      clearStatusNotice: true,
    );
    _startDemoSimulation();
  }

  /// Stops active GPS recording and returns the recorded points + auto-trim suggestion
  /// for visual review before saving & exporting to Strava.
  Future<GpxDraftForTrim?> stopRecordingForReview() async {
    if (!state.isRecordingGpx) return null;

    final now = DateTime.now().toUtc();
    final points = List<GpxPoint>.from(state.activeTrackPoints);
    // If user stood still since last point before pressing Stop, append a closing anchor
    // so auto-trim detects stationary end time accurately.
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

    final startedAt = state.recordingStartedAt ??
        (points.isNotEmpty ? points.first.timestamp : now);

    releasePwaWakeLock();
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;

    final keepSharing = state.isSearchBoostActive;
    state = state.copyWith(
      isRecordingGpx: false,
      isSharingLocation: keepSharing,
      wakeLockActive: false,
      activeTrackPoints: const [],
      clearRecordingStartedAt: true,
    );

    if (!keepSharing) {
      await _stopStreamsIfIdle(stopSharing: true);
    } else {
      await _startLocationSource(highAccuracy: false);
    }

    if (points.length < 2) {
      await discardDraft();
      return null;
    }

    // Keep draft persisted until user commits or explicitly discards in the Trim sheet
    await _persistActiveDraft(points, startedAt);

    final draft = GpxDraftForTrim(
      points: points,
      startedAt: startedAt,
      endedAt: points.last.timestamp,
      suggestion: GpxLogic.suggestTrimRange(points),
    );
    return draft;
  }

  /// Saves the visually-trimmed GPX track to the active camp repository (or locally to
  /// personal GPX tracks when recording solo from Home), builds a Strava-ready GPX 1.1 file,
  /// and clears the local crash-recovery draft.
  Future<SavedGpxResult?> commitTrimmedGpx({
    required List<GpxPoint> trimmedPoints,
    required String trackName,
    required GpxActivityType activityType,
  }) async {
    if (trimmedPoints.length < 2) return null;

    final bundle = _ref.read(activeCampBundleProvider).valueOrNull;
    final user = _ref.read(currentUserProvider).valueOrNull;
    final day = bundle != null
        ? _ref.read(effectiveSkiDayProvider)
        : DateTime.now().toIso8601String().substring(0, 10);

    final trackId = 'gpx-${_uuid.v4().substring(0, 8)}';
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final ownerUid = user?.uid ?? 'solo';
    final ownerName = user?.fullName ?? 'Solo';

    if (bundle == null) {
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
      final nextPersonal = [track, ...state.personalGpxTracks];
      state = state.copyWith(personalGpxTracks: nextPersonal);
      await _persistPersonalTracks(nextPersonal);
      await discardDraft();
      final safeSlug = cleanName
          .replaceAll(RegExp(r'[^a-zA-Z0-9._-]+'), '_')
          .replaceAll(RegExp(r'_+'), '_');
      return SavedGpxResult(
        track: track,
        gpxXml: gpxXml,
        filename: '${day}_$safeSlug.gpx',
      );
    }

    final myGroup = bundle.groups
        .where((g) => g.instructorUid == ownerUid)
        .firstOrNull;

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
        if (!ev.personIsInstructor) {
          assocIds.add(ev.personId);
        }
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

    await _ref.read(trackingAlertRepositoryProvider).saveGpxTrack(
          campId: bundle.camp.id,
          track: track,
          gpxXmlContent: gpxXml,
        );

    await discardDraft();

    final safeSlug = cleanName
        .replaceAll(RegExp(r'[^a-zA-Z0-9._-]+'), '_')
        .replaceAll(RegExp(r'_+'), '_');
    final filename = '${day}_$safeSlug.gpx';

    return SavedGpxResult(track: track, gpxXml: gpxXml, filename: filename);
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

  void _startStationaryHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (!mounted || !state.isRecordingGpx || state.isSimulatedDemo) return;
      final cur = state.currentPosition;
      if (cur == null) return;
      final now = DateTime.now().toUtc();
      if (state.activeTrackPoints.isEmpty ||
          now.difference(state.activeTrackPoints.last.timestamp) >=
              const Duration(seconds: 28)) {
        _onNewPoint(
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

  Future<bool> _startLocationSource({required bool highAccuracy}) async {
    await _posSub?.cancel();
    _posSub = null;
    _demoTimer?.cancel();
    _demoTimer = null;

    if (_ref.read(forceSimulatedGpsProvider)) {
      _startDemoSimulation();
      return true;
    }

    final perm = await _ensureLocationPermission();
    if (!perm.granted) {
      state = state.copyWith(
        gpsPermissionDenied: true,
        gpsErrorKind: perm.error,
      );
      return false;
    }

    try {
      final settings = _buildLocationSettings(highAccuracy: highAccuracy);

      // Start continuous position stream immediately
      _posSub = Geolocator.getPositionStream(locationSettings: settings).listen(
        (pos) {
          _onNewPoint(
            GpxPoint(
              lat: pos.latitude,
              lng: pos.longitude,
              altitudeM: pos.altitude.isFinite ? pos.altitude : 0,
              speedMps: pos.speed.isFinite && pos.speed >= 0 ? pos.speed : 0,
              accuracyM: pos.accuracy.isFinite ? pos.accuracy : 0,
              timestamp: DateTime.now().toUtc(),
            ),
            simulated: false,
          );
        },
        onError: (_) {
          if (!mounted) return;
          state = state.copyWith(
            statusNotice:
                'Semnal GPS pierdut temporar — reîncerc automat.',
          );
        },
      );

      // Also request an immediate initial fix so the map centers right away
      unawaited(
        Geolocator.getCurrentPosition(
          locationSettings: LocationSettings(
            accuracy:
                highAccuracy ? LocationAccuracy.high : LocationAccuracy.medium,
            timeLimit: const Duration(seconds: 12),
          ),
        ).then((pos) {
          if (!mounted) return;
          _onNewPoint(
            GpxPoint(
              lat: pos.latitude,
              lng: pos.longitude,
              altitudeM: pos.altitude.isFinite ? pos.altitude : 0,
              speedMps: pos.speed.isFinite && pos.speed >= 0 ? pos.speed : 0,
              accuracyM: pos.accuracy.isFinite ? pos.accuracy : 0,
              timestamp: DateTime.now().toUtc(),
            ),
            simulated: false,
            forcePublish: true,
          );
        }).catchError((_) {}),
      );

      return true;
    } catch (_) {
      state = state.copyWith(
        gpsPermissionDenied: true,
        statusNotice:
            'Nu am putut porni fluxul GPS. Verifică permisiunile de locație.',
      );
      return false;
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
        speedMps: 9.2,
        accuracyM: 6,
        timestamp: DateTime.now().toUtc(),
      );
      _onNewPoint(
        point,
        simulated: true,
        forcePublish: forcePublish,
        bypassDistanceFilter: true,
      );
    }

    emitStep(forcePublish: true);
    _demoTimer = Timer.periodic(const Duration(seconds: 2), (_) {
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
    bool bypassDistanceFilter = false,
  }) async {
    if (!mounted) return;

    // Ignore wild accuracy spikes once we already have a reliable point
    if (!simulated &&
        state.activeTrackPoints.isNotEmpty &&
        point.accuracyM > 100) {
      return;
    }

    final inside = GpxLogic.isInsidePoianaGeofence(point.lat, point.lng);
    List<GpxPoint> nextPoints = state.activeTrackPoints;

    if (state.isRecordingGpx) {
      bool shouldAppend = true;
      if (!bypassDistanceFilter && nextPoints.isNotEmpty) {
        final prev = nextPoints.last;
        final movedM =
            GpxLogic.haversineMeters(prev.lat, prev.lng, point.lat, point.lng);
        final dtSec = point.timestamp.difference(prev.timestamp).inSeconds;
        // Skip duplicate jitter (< 3 m) unless 25+ sec elapsed (heartbeat for stationary detection)
        if (movedM < 3.0 && dtSec < 25) {
          shouldAppend = false;
        }
      }
      if (shouldAppend) {
        nextPoints = [...nextPoints, point];
        unawaited(_persistActiveDraft(nextPoints, state.recordingStartedAt));
      }
    }

    state = state.copyWith(
      currentPosition: point,
      activeTrackPoints: nextPoints,
      insidePoianaGeofence: inside,
      isSimulatedDemo: simulated,
      gpsPermissionDenied: false,
      clearStatusNotice: true,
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
    await _ref.read(trackingAlertRepositoryProvider).upsertLiveLocation(
          campId: bundle.camp.id,
          location: loc,
        );
  }

  Future<void> _stopStreamsIfIdle({required bool stopSharing}) async {
    await _posSub?.cancel();
    _posSub = null;
    _demoTimer?.cancel();
    _demoTimer = null;
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    releasePwaWakeLock();
    if (stopSharing) {
      _boostExpiryTimer?.cancel();
      state = state.copyWith(
        isSharingLocation: false,
        wakeLockActive: false,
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
    _heartbeatTimer?.cancel();
    _boostExpiryTimer?.cancel();
    releasePwaWakeLock();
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
