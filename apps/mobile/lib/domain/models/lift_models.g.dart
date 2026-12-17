// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'lift_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_LiftEvent _$LiftEventFromJson(Map<String, dynamic> json) => _LiftEvent(
      id: json['id'] as String,
      day: json['day'] as String,
      timestamp: json['timestamp'] as String,
      personId: json['personId'] as String,
      personIsInstructor: json['personIsInstructor'] as bool? ?? false,
      personGroupIdAtTime: json['personGroupIdAtTime'] as String?,
      recordedByUid: json['recordedByUid'] as String,
      isGuestLift: json['isGuestLift'] as bool? ?? false,
      pricingMode:
          $enumDecodeNullable(_$LiftPricingModeEnumMap, json['pricingMode']) ??
              LiftPricingMode.points,
      liftId: json['liftId'] as String,
      liftName: json['liftName'] as String,
      liftType: $enumDecodeNullable(_$LiftTypeEnumMap, json['liftType']) ??
          LiftType.other,
      locationName: json['locationName'] as String,
      points: (json['points'] as num?)?.toInt() ?? 0,
      directCostRon: (json['directCostRon'] as num?)?.toDouble() ?? 0,
      paidDirectlyByParticipant:
          json['paidDirectlyByParticipant'] as bool? ?? false,
      cardId: json['cardId'] as String?,
      cardType: $enumDecodeNullable(_$PricingCategoryEnumMap, json['cardType']),
      source: $enumDecodeNullable(_$LiftEventSourceEnumMap, json['source']) ??
          LiftEventSource.mobileInstructor,
      deleted: json['deleted'] as bool? ?? false,
      createdAt: json['createdAt'] as String,
      updatedAt: json['updatedAt'] as String?,
    );

Map<String, dynamic> _$LiftEventToJson(_LiftEvent instance) =>
    <String, dynamic>{
      'id': instance.id,
      'day': instance.day,
      'timestamp': instance.timestamp,
      'personId': instance.personId,
      'personIsInstructor': instance.personIsInstructor,
      'personGroupIdAtTime': instance.personGroupIdAtTime,
      'recordedByUid': instance.recordedByUid,
      'isGuestLift': instance.isGuestLift,
      'pricingMode': _$LiftPricingModeEnumMap[instance.pricingMode]!,
      'liftId': instance.liftId,
      'liftName': instance.liftName,
      'liftType': _$LiftTypeEnumMap[instance.liftType]!,
      'locationName': instance.locationName,
      'points': instance.points,
      'directCostRon': instance.directCostRon,
      'paidDirectlyByParticipant': instance.paidDirectlyByParticipant,
      'cardId': instance.cardId,
      'cardType': _$PricingCategoryEnumMap[instance.cardType],
      'source': _$LiftEventSourceEnumMap[instance.source]!,
      'deleted': instance.deleted,
      'createdAt': instance.createdAt,
      'updatedAt': instance.updatedAt,
    };

const _$LiftPricingModeEnumMap = {
  LiftPricingMode.points: 'points',
  LiftPricingMode.directRon: 'direct_ron',
};

const _$LiftTypeEnumMap = {
  LiftType.cableCar: 'cable_car',
  LiftType.gondola: 'gondola',
  LiftType.chairlift: 'chairlift',
  LiftType.skilift: 'skilift',
  LiftType.other: 'other',
};

const _$PricingCategoryEnumMap = {
  PricingCategory.adult: 'A',
  PricingCategory.child: 'C',
};

const _$LiftEventSourceEnumMap = {
  LiftEventSource.mobileInstructor: 'mobile_instructor',
  LiftEventSource.pwaInstructor: 'pwa_instructor',
  LiftEventSource.webAdminManual: 'web_admin_manual',
  LiftEventSource.excelImport: 'excel_import',
};

_SkiCard _$SkiCardFromJson(Map<String, dynamic> json) => _SkiCard(
      id: json['id'] as String,
      serialNumber: json['serialNumber'] as String,
      cardType: $enumDecode(_$PricingCategoryEnumMap, json['cardType']),
      assignedInstructorUid: json['assignedInstructorUid'] as String?,
      assignedInstructorName: json['assignedInstructorName'] as String?,
      pointsBeforeCamp: (json['pointsBeforeCamp'] as num?)?.toInt() ?? 0,
      pointsLoadedInCamp: (json['pointsLoadedInCamp'] as num?)?.toInt() ?? 0,
      pointsAfterCampReal: (json['pointsAfterCampReal'] as num?)?.toInt(),
      status: $enumDecodeNullable(_$CardStatusEnumMap, json['status']) ??
          CardStatus.active,
      notes: json['notes'] as String?,
    );

Map<String, dynamic> _$SkiCardToJson(_SkiCard instance) => <String, dynamic>{
      'id': instance.id,
      'serialNumber': instance.serialNumber,
      'cardType': _$PricingCategoryEnumMap[instance.cardType]!,
      'assignedInstructorUid': instance.assignedInstructorUid,
      'assignedInstructorName': instance.assignedInstructorName,
      'pointsBeforeCamp': instance.pointsBeforeCamp,
      'pointsLoadedInCamp': instance.pointsLoadedInCamp,
      'pointsAfterCampReal': instance.pointsAfterCampReal,
      'status': _$CardStatusEnumMap[instance.status]!,
      'notes': instance.notes,
    };

const _$CardStatusEnumMap = {
  CardStatus.active: 'active',
  CardStatus.depleted: 'depleted',
  CardStatus.returned: 'returned',
};
