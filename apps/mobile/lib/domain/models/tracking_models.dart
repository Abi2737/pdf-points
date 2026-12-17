import 'package:freezed_annotation/freezed_annotation.dart';

part 'tracking_models.freezed.dart';
part 'tracking_models.g.dart';

enum AlertType {
  @JsonValue('lost_participant')
  lostParticipant,
  @JsonValue('low_points')
  lowPoints,
  @JsonValue('meetup')
  meetup,
  @JsonValue('emergency')
  emergency,
}

enum TrackingMode {
  @JsonValue('idle')
  idle,
  @JsonValue('hybrid')
  hybrid,
  @JsonValue('high_accuracy_gpx')
  highAccuracyGpx,
  @JsonValue('search_boost')
  searchBoost,
}

@freezed
abstract class CampAlert with _$CampAlert {
  const factory CampAlert({
    required String id,
    required AlertType type,
    required String createdByUid,
    required String createdByName,
    String? participantId,
    String? participantName,
    required String message,
    double? lat,
    double? lng,
    @Default('open') String status,
    required String createdAt,
    String? resolvedAt,
  }) = _CampAlert;

  factory CampAlert.fromJson(Map<String, dynamic> json) =>
      _$CampAlertFromJson(json);
}

@freezed
abstract class LiveLocation with _$LiveLocation {
  const factory LiveLocation({
    required String instructorUid,
    required String instructorName,
    String? groupName,
    required double lat,
    required double lng,
    @Default(25) double accuracyMeters,
    double? altitudeMeters,
    int? batteryPercent,
    @Default(TrackingMode.hybrid) TrackingMode mode,
    String? lastLiftName,
    required String updatedAt,
  }) = _LiveLocation;

  factory LiveLocation.fromJson(Map<String, dynamic> json) =>
      _$LiveLocationFromJson(json);
}

@freezed
abstract class GpxTrackStats with _$GpxTrackStats {
  const factory GpxTrackStats({
    @Default(0) double distanceKm,
    @Default(0) double verticalDropM,
    @Default(0) double verticalAscentM,
    @Default(0) double maxSpeedKmh,
    @Default(0) int durationMinutes,
    @Default(0) int liftCount,
  }) = _GpxTrackStats;

  factory GpxTrackStats.fromJson(Map<String, dynamic> json) =>
      _$GpxTrackStatsFromJson(json);
}

@freezed
abstract class GpxTrack with _$GpxTrack {
  const factory GpxTrack({
    required String id,
    required String instructorUid,
    required String instructorName,
    String? groupId,
    String? groupName,
    required String day,
    required String storagePath,
    @Default('') String simplifiedPolyline,
    @Default(GpxTrackStats()) GpxTrackStats stats,
    @Default(<String>[]) List<String> associatedParticipantIds,
    required String startedAt,
    required String endedAt,
    required String uploadedAt,
  }) = _GpxTrack;

  factory GpxTrack.fromJson(Map<String, dynamic> json) =>
      _$GpxTrackFromJson(json);
}

@freezed
abstract class GroupTransferNotice with _$GroupTransferNotice {
  const factory GroupTransferNotice({
    required String id,
    required String participantId,
    required String participantName,
    String? fromGroupId,
    String? fromGroupName,
    String? fromInstructorUid,
    String? toGroupId,
    String? toGroupName,
    required String movedByUid,
    required String movedByName,
    @Default(false) bool acknowledged,
    required String createdAt,
    String? acknowledgedAt,
  }) = _GroupTransferNotice;

  factory GroupTransferNotice.fromJson(Map<String, dynamic> json) =>
      _$GroupTransferNoticeFromJson(json);
}
