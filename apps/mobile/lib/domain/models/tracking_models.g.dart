// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tracking_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_CampAlert _$CampAlertFromJson(Map<String, dynamic> json) => _CampAlert(
  id: json['id'] as String,
  type: $enumDecode(_$AlertTypeEnumMap, json['type']),
  createdByUid: json['createdByUid'] as String,
  createdByName: json['createdByName'] as String,
  participantId: json['participantId'] as String?,
  participantName: json['participantName'] as String?,
  message: json['message'] as String,
  lat: (json['lat'] as num?)?.toDouble(),
  lng: (json['lng'] as num?)?.toDouble(),
  status: json['status'] as String? ?? 'open',
  createdAt: json['createdAt'] as String,
  resolvedAt: json['resolvedAt'] as String?,
);

Map<String, dynamic> _$CampAlertToJson(_CampAlert instance) =>
    <String, dynamic>{
      'id': instance.id,
      'type': _$AlertTypeEnumMap[instance.type]!,
      'createdByUid': instance.createdByUid,
      'createdByName': instance.createdByName,
      'participantId': instance.participantId,
      'participantName': instance.participantName,
      'message': instance.message,
      'lat': instance.lat,
      'lng': instance.lng,
      'status': instance.status,
      'createdAt': instance.createdAt,
      'resolvedAt': instance.resolvedAt,
    };

const _$AlertTypeEnumMap = {
  AlertType.lostParticipant: 'lost_participant',
  AlertType.lowPoints: 'low_points',
  AlertType.meetup: 'meetup',
  AlertType.emergency: 'emergency',
};

_LiveLocation _$LiveLocationFromJson(Map<String, dynamic> json) =>
    _LiveLocation(
      instructorUid: json['instructorUid'] as String,
      instructorName: json['instructorName'] as String,
      groupName: json['groupName'] as String?,
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
      accuracyMeters: (json['accuracyMeters'] as num?)?.toDouble() ?? 25,
      altitudeMeters: (json['altitudeMeters'] as num?)?.toDouble(),
      batteryPercent: (json['batteryPercent'] as num?)?.toInt(),
      mode:
          $enumDecodeNullable(_$TrackingModeEnumMap, json['mode']) ??
          TrackingMode.hybrid,
      lastLiftName: json['lastLiftName'] as String?,
      updatedAt: json['updatedAt'] as String,
    );

Map<String, dynamic> _$LiveLocationToJson(_LiveLocation instance) =>
    <String, dynamic>{
      'instructorUid': instance.instructorUid,
      'instructorName': instance.instructorName,
      'groupName': instance.groupName,
      'lat': instance.lat,
      'lng': instance.lng,
      'accuracyMeters': instance.accuracyMeters,
      'altitudeMeters': instance.altitudeMeters,
      'batteryPercent': instance.batteryPercent,
      'mode': _$TrackingModeEnumMap[instance.mode]!,
      'lastLiftName': instance.lastLiftName,
      'updatedAt': instance.updatedAt,
    };

const _$TrackingModeEnumMap = {
  TrackingMode.idle: 'idle',
  TrackingMode.hybrid: 'hybrid',
  TrackingMode.highAccuracyGpx: 'high_accuracy_gpx',
  TrackingMode.searchBoost: 'search_boost',
};

_GpxTrackStats _$GpxTrackStatsFromJson(Map<String, dynamic> json) =>
    _GpxTrackStats(
      distanceKm: (json['distanceKm'] as num?)?.toDouble() ?? 0,
      verticalDropM: (json['verticalDropM'] as num?)?.toDouble() ?? 0,
      verticalAscentM: (json['verticalAscentM'] as num?)?.toDouble() ?? 0,
      maxSpeedKmh: (json['maxSpeedKmh'] as num?)?.toDouble() ?? 0,
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 0,
      liftCount: (json['liftCount'] as num?)?.toInt() ?? 0,
    );

Map<String, dynamic> _$GpxTrackStatsToJson(_GpxTrackStats instance) =>
    <String, dynamic>{
      'distanceKm': instance.distanceKm,
      'verticalDropM': instance.verticalDropM,
      'verticalAscentM': instance.verticalAscentM,
      'maxSpeedKmh': instance.maxSpeedKmh,
      'durationMinutes': instance.durationMinutes,
      'liftCount': instance.liftCount,
    };

_GpxTrack _$GpxTrackFromJson(Map<String, dynamic> json) => _GpxTrack(
  id: json['id'] as String,
  instructorUid: json['instructorUid'] as String,
  instructorName: json['instructorName'] as String,
  groupId: json['groupId'] as String?,
  groupName: json['groupName'] as String?,
  day: json['day'] as String,
  storagePath: json['storagePath'] as String,
  simplifiedPolyline: json['simplifiedPolyline'] as String? ?? '',
  stats: json['stats'] == null
      ? const GpxTrackStats()
      : GpxTrackStats.fromJson(json['stats'] as Map<String, dynamic>),
  associatedParticipantIds:
      (json['associatedParticipantIds'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const <String>[],
  startedAt: json['startedAt'] as String,
  endedAt: json['endedAt'] as String,
  uploadedAt: json['uploadedAt'] as String,
);

Map<String, dynamic> _$GpxTrackToJson(_GpxTrack instance) => <String, dynamic>{
  'id': instance.id,
  'instructorUid': instance.instructorUid,
  'instructorName': instance.instructorName,
  'groupId': instance.groupId,
  'groupName': instance.groupName,
  'day': instance.day,
  'storagePath': instance.storagePath,
  'simplifiedPolyline': instance.simplifiedPolyline,
  'stats': instance.stats.toJson(),
  'associatedParticipantIds': instance.associatedParticipantIds,
  'startedAt': instance.startedAt,
  'endedAt': instance.endedAt,
  'uploadedAt': instance.uploadedAt,
};

_GroupTransferNotice _$GroupTransferNoticeFromJson(Map<String, dynamic> json) =>
    _GroupTransferNotice(
      id: json['id'] as String,
      participantId: json['participantId'] as String,
      participantName: json['participantName'] as String,
      fromGroupId: json['fromGroupId'] as String?,
      fromGroupName: json['fromGroupName'] as String?,
      fromInstructorUid: json['fromInstructorUid'] as String?,
      toGroupId: json['toGroupId'] as String?,
      toGroupName: json['toGroupName'] as String?,
      movedByUid: json['movedByUid'] as String,
      movedByName: json['movedByName'] as String,
      acknowledged: json['acknowledged'] as bool? ?? false,
      createdAt: json['createdAt'] as String,
      acknowledgedAt: json['acknowledgedAt'] as String?,
    );

Map<String, dynamic> _$GroupTransferNoticeToJson(
  _GroupTransferNotice instance,
) => <String, dynamic>{
  'id': instance.id,
  'participantId': instance.participantId,
  'participantName': instance.participantName,
  'fromGroupId': instance.fromGroupId,
  'fromGroupName': instance.fromGroupName,
  'fromInstructorUid': instance.fromInstructorUid,
  'toGroupId': instance.toGroupId,
  'toGroupName': instance.toGroupName,
  'movedByUid': instance.movedByUid,
  'movedByName': instance.movedByName,
  'acknowledged': instance.acknowledged,
  'createdAt': instance.createdAt,
  'acknowledgedAt': instance.acknowledgedAt,
};
