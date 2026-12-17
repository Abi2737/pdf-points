import 'package:freezed_annotation/freezed_annotation.dart';
import 'camp_models.dart';

part 'lift_models.freezed.dart';
part 'lift_models.g.dart';

enum LiftPricingMode {
  @JsonValue('points')
  points,
  @JsonValue('direct_ron')
  directRon,
}

enum LiftEventSource {
  @JsonValue('mobile_instructor')
  mobileInstructor,
  @JsonValue('pwa_instructor')
  pwaInstructor,
  @JsonValue('web_admin_manual')
  webAdminManual,
  @JsonValue('excel_import')
  excelImport,
}

enum CardStatus {
  @JsonValue('active')
  active,
  @JsonValue('depleted')
  depleted,
  @JsonValue('returned')
  returned,
}

@freezed
abstract class LiftEvent with _$LiftEvent {
  const factory LiftEvent({
    required String id,
    required String day,
    required String timestamp,
    required String personId,
    @Default(false) bool personIsInstructor,
    String? personGroupIdAtTime,
    required String recordedByUid,
    @Default(false) bool isGuestLift,
    @Default(LiftPricingMode.points) LiftPricingMode pricingMode,
    required String liftId,
    required String liftName,
    @Default(LiftType.other) LiftType liftType,
    required String locationName,
    @Default(0) int points,
    @Default(0) double directCostRon,
    @Default(false) bool paidDirectlyByParticipant,
    String? cardId,
    PricingCategory? cardType,
    @Default(LiftEventSource.mobileInstructor) LiftEventSource source,
    @Default(false) bool deleted,
    required String createdAt,
    String? updatedAt,
  }) = _LiftEvent;

  factory LiftEvent.fromJson(Map<String, dynamic> json) =>
      _$LiftEventFromJson(json);
}

@freezed
abstract class SkiCard with _$SkiCard {
  const factory SkiCard({
    required String id,
    required String serialNumber,
    required PricingCategory cardType,
    String? assignedInstructorUid,
    String? assignedInstructorName,
    @Default(0) int pointsBeforeCamp,
    @Default(0) int pointsLoadedInCamp,
    int? pointsAfterCampReal,
    @Default(CardStatus.active) CardStatus status,
    String? notes,
  }) = _SkiCard;

  factory SkiCard.fromJson(Map<String, dynamic> json) =>
      _$SkiCardFromJson(json);
}

@freezed
abstract class CardBalanceInfo with _$CardBalanceInfo {
  const factory CardBalanceInfo({
    required SkiCard card,
    required int pointsUsedTracked,
    required int estimatedRemaining,
    required bool isLow,
  }) = _CardBalanceInfo;
}
