import 'package:freezed_annotation/freezed_annotation.dart';

part 'camp_models.freezed.dart';
part 'camp_models.g.dart';

enum UserRole {
  @JsonValue('admin')
  admin,
  @JsonValue('camp_manager')
  campManager,
  @JsonValue('instructor')
  instructor,
}

enum CampType {
  @JsonValue('adult_ski')
  adultSki,
  @JsonValue('adult_snowboard')
  adultSnowboard,
  @JsonValue('adult_mixed')
  adultMixed,
  @JsonValue('adolescents')
  adolescents,
  @JsonValue('kids')
  kids,
  @JsonValue('ski_touring')
  skiTouring,
}

enum PricingCategory {
  @JsonValue('A')
  adult,
  @JsonValue('C')
  child,
}

enum CampStatus {
  @JsonValue('draft')
  draft,
  @JsonValue('active')
  active,
  @JsonValue('locked')
  locked,
  @JsonValue('archived')
  archived,
}

enum LiftType {
  @JsonValue('cable_car')
  cableCar,
  @JsonValue('gondola')
  gondola,
  @JsonValue('chairlift')
  chairlift,
  @JsonValue('skilift')
  skilift,
  @JsonValue('other')
  other,
}

@freezed
abstract class AppUser with _$AppUser {
  const AppUser._();

  const factory AppUser({
    required String uid,
    required UserRole role,
    required String firstName,
    required String lastName,
    required String email,
    String? phone,
    String? photoUrl,
    @Default('ro') String preferredLanguage,
    @Default(true) bool active,
    @Default(false) bool blocked,
    @Default(false) bool deactivated,
    String? deactivatedAt,
    String? deactivatedByUid,
    String? deactivatedByName,
    String? requestedCampId,
    String? requestedCampName,
    String? requestedJoinCode,
    String? requestedAt,
    String? rejectedCampName,
    String? rejectedAt,
  }) = _AppUser;

  String get fullName => '$firstName $lastName'.trim();

  bool get isAdmin => role == UserRole.admin;
  bool get isCampManager => role == UserRole.campManager;
  bool get canCreateCamps =>
      role == UserRole.admin || role == UserRole.campManager;
  bool get canApproveInstructors =>
      role == UserRole.admin || role == UserRole.campManager;
  bool get isDeactivated => !active && !blocked && deactivated;
  bool get hasPendingCampRequest =>
      !active &&
      !blocked &&
      !deactivated &&
      requestedCampId != null &&
      requestedCampId!.isNotEmpty;

  factory AppUser.fromJson(Map<String, dynamic> json) => _$AppUserFromJson(json);
}

@freezed
abstract class LiftDefinition with _$LiftDefinition {
  const factory LiftDefinition({
    required String id,
    required String name,
    String? code,
    required LiftType type,
    required int defaultPoints,
    required String locationName,
    int? verticalMeters,
    String? verifiedDay,
    String? verifiedByName,
    @Default(true) bool active,
  }) = _LiftDefinition;

  factory LiftDefinition.fromJson(Map<String, dynamic> json) =>
      _$LiftDefinitionFromJson(json);
}

@freezed
abstract class CampPricingConfig with _$CampPricingConfig {
  const factory CampPricingConfig({
    @Default(240) int officialCardPointsAdult,
    @Default(850) double officialCardPriceAdult,
    @Default(240) int officialCardPointsChild,
    @Default(460) double officialCardPriceChild,
    @Default(20) double discountPercent,
    @Default(4.2) double fixedPointPriceAdult,
    @Default(2.6) double fixedPointPriceChild,
  }) = _CampPricingConfig;

  factory CampPricingConfig.fromJson(Map<String, dynamic> json) =>
      _$CampPricingConfigFromJson(json);
}

@freezed
abstract class Camp with _$Camp {
  const Camp._();

  const factory Camp({
    required String id,
    required String name,
    required String campCode,
    required String joinCode,
    required CampType campType,
    @Default(PricingCategory.adult) PricingCategory pricingCategory,
    @Default('poiana_brasov') String locationMode,
    @Default(<String>[]) List<String> skiDays,
    @Default(CampStatus.active) CampStatus status,
    @Default(CampPricingConfig()) CampPricingConfig pricing,
    @Default(<LiftDefinition>[]) List<LiftDefinition> lifts,
    @Default(<String>[]) List<String> instructorIds,
    @Default(<String>[]) List<String> managerIds,
    @Default(false) bool allowDirectInstructorJoin,
  }) = _Camp;

  bool get isLocked => status == CampStatus.locked || status == CampStatus.archived;
  bool get isSkiTouring => campType == CampType.skiTouring;

  bool isManagedBy(AppUser? user) =>
      user != null &&
      (user.role == UserRole.admin || managerIds.contains(user.uid));

  factory Camp.fromJson(Map<String, dynamic> json) => _$CampFromJson(json);
}

@freezed
abstract class Participant with _$Participant {
  const Participant._();

  const factory Participant({
    required String id,
    @Default(0) int sortOrder,
    required String firstName,
    required String lastName,
    String? phone,
    String? email,
    PricingCategory? pricingCategoryOverride,
    String? currentGroupId,
    String? currentGroupName,
    @Default(false) bool isInstructor,
    @Default(false) bool addedByInstructor,
    String? createdByUid,
    String? createdByName,
    String? linkedUserId,
    @Default(0) double deposit,
    @Default('unsettled') String settlementStatus,
    String? comment,
  }) = _Participant;

  String get fullName => '$firstName $lastName'.trim();

  PricingCategory effectiveCategory(PricingCategory campDefault) {
    if (isInstructor) return PricingCategory.adult;
    return pricingCategoryOverride ?? campDefault;
  }

  factory Participant.fromJson(Map<String, dynamic> json) =>
      _$ParticipantFromJson(json);
}

@freezed
abstract class SkiGroup with _$SkiGroup {
  const factory SkiGroup({
    required String id,
    required String name,
    required String instructorUid,
    required String instructorName,
    String? discipline,
    String? colorHex,
    String? photoUrl,
    required String createdAt,
  }) = _SkiGroup;

  factory SkiGroup.fromJson(Map<String, dynamic> json) =>
      _$SkiGroupFromJson(json);
}
