import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/logic/gpx_logic.dart';
import '../../../domain/models/tracking_models.dart';
import '../../providers/offline_map_controller.dart';

/// Overridable TileProvider for FlutterMap: uses the Poiana Brașov disk-cached
/// TileProvider on mobile (null on web), while widget tests can override with
/// an in-memory transparent TileProvider.
final mapTileProviderProvider = Provider<TileProvider?>((ref) {
  return ref.watch(offlineMapCacheServiceProvider).createTileProvider();
});

/// Overridable in tests to bypass platform Geolocator channels and use Poiana simulation directly.
final forceSimulatedGpsProvider = Provider<bool>((ref) => false);

/// Interval between published instructor pins in normal battery-saving mode.
const Duration kNormalPublishInterval = Duration(minutes: 3);

/// Interval between published instructor pins during 20-min Search Boost.
const Duration kSearchBoostPublishInterval = Duration(seconds: 30);

/// Duration of temporary high-frequency Search Boost mode.
const Duration kSearchBoostDuration = Duration(minutes: 20);

class GpxDraftForTrim {
  final String id;
  final List<GpxPoint> points;
  final DateTime startedAt;
  final DateTime endedAt;
  final GpxTrimSuggestion suggestion;
  final bool isRecovered;
  final String? existingTrackId;
  final bool? existingIsCampTrack;
  final String? existingCampId;
  final String? initialTitle;

  const GpxDraftForTrim({
    this.id = 'draft-current',
    required this.points,
    required this.startedAt,
    required this.endedAt,
    required this.suggestion,
    this.isRecovered = false,
    this.existingTrackId,
    this.existingIsCampTrack,
    this.existingCampId,
    this.initialTitle,
  });

  bool get isReTrim => existingTrackId != null && existingTrackId!.isNotEmpty;

  GpxTrackStats get stats => GpxLogic.computeStats(points);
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
  final List<GpxDraftForTrim> pendingDrafts;
  final List<GpxTrack> personalGpxTracks;
  final String? pendingMapFocusTrackId;
  final bool androidBatteryRestricted;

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
    this.pendingDrafts = const [],
    this.personalGpxTracks = const [],
    this.pendingMapFocusTrackId,
    this.androidBatteryRestricted = false,
  });

  /// Latest unsaved/recovered draft for quick 1-tap banner recovery on Map.
  GpxDraftForTrim? get recoveredDraft =>
      pendingDrafts.isNotEmpty ? pendingDrafts.first : null;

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
    List<GpxDraftForTrim>? pendingDrafts,
    List<GpxTrack>? personalGpxTracks,
    String? pendingMapFocusTrackId,
    bool clearPendingMapFocusTrackId = false,
    bool? androidBatteryRestricted,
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
      pendingDrafts: pendingDrafts ?? this.pendingDrafts,
      personalGpxTracks: personalGpxTracks ?? this.personalGpxTracks,
      pendingMapFocusTrackId: clearPendingMapFocusTrackId
          ? null
          : (pendingMapFocusTrackId ?? this.pendingMapFocusTrackId),
      androidBatteryRestricted:
          androidBatteryRestricted ?? this.androidBatteryRestricted,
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
