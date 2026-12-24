// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'camp_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_AppUser _$AppUserFromJson(Map<String, dynamic> json) => _AppUser(
  uid: json['uid'] as String,
  role: $enumDecode(_$UserRoleEnumMap, json['role']),
  firstName: json['firstName'] as String,
  lastName: json['lastName'] as String,
  email: json['email'] as String,
  phone: json['phone'] as String?,
  photoUrl: json['photoUrl'] as String?,
  preferredLanguage: json['preferredLanguage'] as String? ?? 'ro',
  active: json['active'] as bool? ?? true,
  blocked: json['blocked'] as bool? ?? false,
  deactivated: json['deactivated'] as bool? ?? false,
  deactivatedAt: json['deactivatedAt'] as String?,
  deactivatedByUid: json['deactivatedByUid'] as String?,
  deactivatedByName: json['deactivatedByName'] as String?,
  requestedCampId: json['requestedCampId'] as String?,
  requestedCampName: json['requestedCampName'] as String?,
  requestedJoinCode: json['requestedJoinCode'] as String?,
  requestedAt: json['requestedAt'] as String?,
  rejectedCampName: json['rejectedCampName'] as String?,
  rejectedAt: json['rejectedAt'] as String?,
);

Map<String, dynamic> _$AppUserToJson(_AppUser instance) => <String, dynamic>{
  'uid': instance.uid,
  'role': _$UserRoleEnumMap[instance.role]!,
  'firstName': instance.firstName,
  'lastName': instance.lastName,
  'email': instance.email,
  'phone': instance.phone,
  'photoUrl': instance.photoUrl,
  'preferredLanguage': instance.preferredLanguage,
  'active': instance.active,
  'blocked': instance.blocked,
  'deactivated': instance.deactivated,
  'deactivatedAt': instance.deactivatedAt,
  'deactivatedByUid': instance.deactivatedByUid,
  'deactivatedByName': instance.deactivatedByName,
  'requestedCampId': instance.requestedCampId,
  'requestedCampName': instance.requestedCampName,
  'requestedJoinCode': instance.requestedJoinCode,
  'requestedAt': instance.requestedAt,
  'rejectedCampName': instance.rejectedCampName,
  'rejectedAt': instance.rejectedAt,
};

const _$UserRoleEnumMap = {
  UserRole.admin: 'admin',
  UserRole.campManager: 'camp_manager',
  UserRole.instructor: 'instructor',
};

_LiftDefinition _$LiftDefinitionFromJson(Map<String, dynamic> json) =>
    _LiftDefinition(
      id: json['id'] as String,
      name: json['name'] as String,
      code: json['code'] as String?,
      type: $enumDecode(_$LiftTypeEnumMap, json['type']),
      defaultPoints: (json['defaultPoints'] as num).toInt(),
      locationName: json['locationName'] as String,
      verticalMeters: (json['verticalMeters'] as num?)?.toInt(),
      verifiedDay: json['verifiedDay'] as String?,
      verifiedByName: json['verifiedByName'] as String?,
      active: json['active'] as bool? ?? true,
    );

Map<String, dynamic> _$LiftDefinitionToJson(_LiftDefinition instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'code': instance.code,
      'type': _$LiftTypeEnumMap[instance.type]!,
      'defaultPoints': instance.defaultPoints,
      'locationName': instance.locationName,
      'verticalMeters': instance.verticalMeters,
      'verifiedDay': instance.verifiedDay,
      'verifiedByName': instance.verifiedByName,
      'active': instance.active,
    };

const _$LiftTypeEnumMap = {
  LiftType.cableCar: 'cable_car',
  LiftType.gondola: 'gondola',
  LiftType.chairlift: 'chairlift',
  LiftType.skilift: 'skilift',
  LiftType.other: 'other',
};

_CampPricingConfig _$CampPricingConfigFromJson(Map<String, dynamic> json) =>
    _CampPricingConfig(
      officialCardPointsAdult:
          (json['officialCardPointsAdult'] as num?)?.toInt() ?? 240,
      officialCardPriceAdult:
          (json['officialCardPriceAdult'] as num?)?.toDouble() ?? 850,
      officialCardPointsChild:
          (json['officialCardPointsChild'] as num?)?.toInt() ?? 240,
      officialCardPriceChild:
          (json['officialCardPriceChild'] as num?)?.toDouble() ?? 460,
      discountPercent: (json['discountPercent'] as num?)?.toDouble() ?? 20,
      fixedPointPriceAdult:
          (json['fixedPointPriceAdult'] as num?)?.toDouble() ?? 4.2,
      fixedPointPriceChild:
          (json['fixedPointPriceChild'] as num?)?.toDouble() ?? 2.6,
    );

Map<String, dynamic> _$CampPricingConfigToJson(_CampPricingConfig instance) =>
    <String, dynamic>{
      'officialCardPointsAdult': instance.officialCardPointsAdult,
      'officialCardPriceAdult': instance.officialCardPriceAdult,
      'officialCardPointsChild': instance.officialCardPointsChild,
      'officialCardPriceChild': instance.officialCardPriceChild,
      'discountPercent': instance.discountPercent,
      'fixedPointPriceAdult': instance.fixedPointPriceAdult,
      'fixedPointPriceChild': instance.fixedPointPriceChild,
    };

_Camp _$CampFromJson(Map<String, dynamic> json) => _Camp(
  id: json['id'] as String,
  name: json['name'] as String,
  campCode: json['campCode'] as String,
  joinCode: json['joinCode'] as String,
  campType: $enumDecode(_$CampTypeEnumMap, json['campType']),
  pricingCategory:
      $enumDecodeNullable(_$PricingCategoryEnumMap, json['pricingCategory']) ??
      PricingCategory.adult,
  locationMode: json['locationMode'] as String? ?? 'poiana_brasov',
  skiDays:
      (json['skiDays'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const <String>[],
  status:
      $enumDecodeNullable(_$CampStatusEnumMap, json['status']) ??
      CampStatus.active,
  pricing: json['pricing'] == null
      ? const CampPricingConfig()
      : CampPricingConfig.fromJson(json['pricing'] as Map<String, dynamic>),
  lifts:
      (json['lifts'] as List<dynamic>?)
          ?.map((e) => LiftDefinition.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <LiftDefinition>[],
  instructorIds:
      (json['instructorIds'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const <String>[],
  managerIds:
      (json['managerIds'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const <String>[],
  allowDirectInstructorJoin:
      json['allowDirectInstructorJoin'] as bool? ?? false,
);

Map<String, dynamic> _$CampToJson(_Camp instance) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'campCode': instance.campCode,
  'joinCode': instance.joinCode,
  'campType': _$CampTypeEnumMap[instance.campType]!,
  'pricingCategory': _$PricingCategoryEnumMap[instance.pricingCategory]!,
  'locationMode': instance.locationMode,
  'skiDays': instance.skiDays,
  'status': _$CampStatusEnumMap[instance.status]!,
  'pricing': instance.pricing.toJson(),
  'lifts': instance.lifts.map((e) => e.toJson()).toList(),
  'instructorIds': instance.instructorIds,
  'managerIds': instance.managerIds,
  'allowDirectInstructorJoin': instance.allowDirectInstructorJoin,
};

const _$CampTypeEnumMap = {
  CampType.adultSki: 'adult_ski',
  CampType.adultSnowboard: 'adult_snowboard',
  CampType.adultMixed: 'adult_mixed',
  CampType.adolescents: 'adolescents',
  CampType.kids: 'kids',
  CampType.skiTouring: 'ski_touring',
};

const _$PricingCategoryEnumMap = {
  PricingCategory.adult: 'A',
  PricingCategory.child: 'C',
};

const _$CampStatusEnumMap = {
  CampStatus.draft: 'draft',
  CampStatus.active: 'active',
  CampStatus.locked: 'locked',
  CampStatus.archived: 'archived',
};

_Participant _$ParticipantFromJson(Map<String, dynamic> json) => _Participant(
  id: json['id'] as String,
  sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
  firstName: json['firstName'] as String,
  lastName: json['lastName'] as String,
  phone: json['phone'] as String?,
  email: json['email'] as String?,
  pricingCategoryOverride: $enumDecodeNullable(
    _$PricingCategoryEnumMap,
    json['pricingCategoryOverride'],
  ),
  currentGroupId: json['currentGroupId'] as String?,
  currentGroupName: json['currentGroupName'] as String?,
  isInstructor: json['isInstructor'] as bool? ?? false,
  addedByInstructor: json['addedByInstructor'] as bool? ?? false,
  createdByUid: json['createdByUid'] as String?,
  createdByName: json['createdByName'] as String?,
  linkedUserId: json['linkedUserId'] as String?,
  deposit: (json['deposit'] as num?)?.toDouble() ?? 0,
  settlementStatus: json['settlementStatus'] as String? ?? 'unsettled',
  comment: json['comment'] as String?,
);

Map<String, dynamic> _$ParticipantToJson(_Participant instance) =>
    <String, dynamic>{
      'id': instance.id,
      'sortOrder': instance.sortOrder,
      'firstName': instance.firstName,
      'lastName': instance.lastName,
      'phone': instance.phone,
      'email': instance.email,
      'pricingCategoryOverride':
          _$PricingCategoryEnumMap[instance.pricingCategoryOverride],
      'currentGroupId': instance.currentGroupId,
      'currentGroupName': instance.currentGroupName,
      'isInstructor': instance.isInstructor,
      'addedByInstructor': instance.addedByInstructor,
      'createdByUid': instance.createdByUid,
      'createdByName': instance.createdByName,
      'linkedUserId': instance.linkedUserId,
      'deposit': instance.deposit,
      'settlementStatus': instance.settlementStatus,
      'comment': instance.comment,
    };

_SkiGroup _$SkiGroupFromJson(Map<String, dynamic> json) => _SkiGroup(
  id: json['id'] as String,
  name: json['name'] as String,
  instructorUid: json['instructorUid'] as String,
  instructorName: json['instructorName'] as String,
  discipline: json['discipline'] as String?,
  colorHex: json['colorHex'] as String?,
  photoUrl: json['photoUrl'] as String?,
  createdAt: json['createdAt'] as String,
);

Map<String, dynamic> _$SkiGroupToJson(_SkiGroup instance) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'instructorUid': instance.instructorUid,
  'instructorName': instance.instructorName,
  'discipline': instance.discipline,
  'colorHex': instance.colorHex,
  'photoUrl': instance.photoUrl,
  'createdAt': instance.createdAt,
};
