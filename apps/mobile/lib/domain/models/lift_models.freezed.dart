// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'lift_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$LiftEvent {
  String get id;
  String get day;
  String get timestamp;
  String get personId;
  bool get personIsInstructor;
  String? get personGroupIdAtTime;
  String get recordedByUid;
  bool get isGuestLift;
  LiftPricingMode get pricingMode;
  String get liftId;
  String get liftName;
  LiftType get liftType;
  String get locationName;
  int get points;
  double get directCostRon;
  bool get paidDirectlyByParticipant;
  String? get cardId;
  PricingCategory? get cardType;
  LiftEventSource get source;
  bool get deleted;
  String get createdAt;
  String? get updatedAt;

  /// Create a copy of LiftEvent
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $LiftEventCopyWith<LiftEvent> get copyWith =>
      _$LiftEventCopyWithImpl<LiftEvent>(this as LiftEvent, _$identity);

  /// Serializes this LiftEvent to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as LiftEvent;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is LiftEvent &&
            (identical(other.id, _this.id) || other.id == _this.id) &&
            (identical(other.day, _this.day) || other.day == _this.day) &&
            (identical(other.timestamp, _this.timestamp) ||
                other.timestamp == _this.timestamp) &&
            (identical(other.personId, _this.personId) ||
                other.personId == _this.personId) &&
            (identical(other.personIsInstructor, _this.personIsInstructor) ||
                other.personIsInstructor == _this.personIsInstructor) &&
            (identical(other.personGroupIdAtTime, _this.personGroupIdAtTime) ||
                other.personGroupIdAtTime == _this.personGroupIdAtTime) &&
            (identical(other.recordedByUid, _this.recordedByUid) ||
                other.recordedByUid == _this.recordedByUid) &&
            (identical(other.isGuestLift, _this.isGuestLift) ||
                other.isGuestLift == _this.isGuestLift) &&
            (identical(other.pricingMode, _this.pricingMode) ||
                other.pricingMode == _this.pricingMode) &&
            (identical(other.liftId, _this.liftId) ||
                other.liftId == _this.liftId) &&
            (identical(other.liftName, _this.liftName) ||
                other.liftName == _this.liftName) &&
            (identical(other.liftType, _this.liftType) ||
                other.liftType == _this.liftType) &&
            (identical(other.locationName, _this.locationName) ||
                other.locationName == _this.locationName) &&
            (identical(other.points, _this.points) ||
                other.points == _this.points) &&
            (identical(other.directCostRon, _this.directCostRon) ||
                other.directCostRon == _this.directCostRon) &&
            (identical(other.paidDirectlyByParticipant,
                    _this.paidDirectlyByParticipant) ||
                other.paidDirectlyByParticipant ==
                    _this.paidDirectlyByParticipant) &&
            (identical(other.cardId, _this.cardId) ||
                other.cardId == _this.cardId) &&
            (identical(other.cardType, _this.cardType) ||
                other.cardType == _this.cardType) &&
            (identical(other.source, _this.source) ||
                other.source == _this.source) &&
            (identical(other.deleted, _this.deleted) ||
                other.deleted == _this.deleted) &&
            (identical(other.createdAt, _this.createdAt) ||
                other.createdAt == _this.createdAt) &&
            (identical(other.updatedAt, _this.updatedAt) ||
                other.updatedAt == _this.updatedAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as LiftEvent;
    return Object.hashAll([
      runtimeType,
      _this.id,
      _this.day,
      _this.timestamp,
      _this.personId,
      _this.personIsInstructor,
      _this.personGroupIdAtTime,
      _this.recordedByUid,
      _this.isGuestLift,
      _this.pricingMode,
      _this.liftId,
      _this.liftName,
      _this.liftType,
      _this.locationName,
      _this.points,
      _this.directCostRon,
      _this.paidDirectlyByParticipant,
      _this.cardId,
      _this.cardType,
      _this.source,
      _this.deleted,
      _this.createdAt,
      _this.updatedAt
    ]);
  }

  @override
  String toString() {
    final _this = this as LiftEvent;
    return 'LiftEvent(id: ${_this.id}, day: ${_this.day}, timestamp: ${_this.timestamp}, personId: ${_this.personId}, personIsInstructor: ${_this.personIsInstructor}, personGroupIdAtTime: ${_this.personGroupIdAtTime}, recordedByUid: ${_this.recordedByUid}, isGuestLift: ${_this.isGuestLift}, pricingMode: ${_this.pricingMode}, liftId: ${_this.liftId}, liftName: ${_this.liftName}, liftType: ${_this.liftType}, locationName: ${_this.locationName}, points: ${_this.points}, directCostRon: ${_this.directCostRon}, paidDirectlyByParticipant: ${_this.paidDirectlyByParticipant}, cardId: ${_this.cardId}, cardType: ${_this.cardType}, source: ${_this.source}, deleted: ${_this.deleted}, createdAt: ${_this.createdAt}, updatedAt: ${_this.updatedAt})';
  }
}

/// @nodoc
abstract mixin class $LiftEventCopyWith<$Res> {
  factory $LiftEventCopyWith(LiftEvent value, $Res Function(LiftEvent) _then) =
      _$LiftEventCopyWithImpl;
  @useResult
  $Res call(
      {String id,
      String day,
      String timestamp,
      String personId,
      bool personIsInstructor,
      String? personGroupIdAtTime,
      String recordedByUid,
      bool isGuestLift,
      LiftPricingMode pricingMode,
      String liftId,
      String liftName,
      LiftType liftType,
      String locationName,
      int points,
      double directCostRon,
      bool paidDirectlyByParticipant,
      String? cardId,
      PricingCategory? cardType,
      LiftEventSource source,
      bool deleted,
      String createdAt,
      String? updatedAt});
}

/// @nodoc
class _$LiftEventCopyWithImpl<$Res> implements $LiftEventCopyWith<$Res> {
  _$LiftEventCopyWithImpl(this._self, this._then);

  final LiftEvent _self;
  final $Res Function(LiftEvent) _then;

  /// Create a copy of LiftEvent
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? day = null,
    Object? timestamp = null,
    Object? personId = null,
    Object? personIsInstructor = null,
    Object? personGroupIdAtTime = freezed,
    Object? recordedByUid = null,
    Object? isGuestLift = null,
    Object? pricingMode = null,
    Object? liftId = null,
    Object? liftName = null,
    Object? liftType = null,
    Object? locationName = null,
    Object? points = null,
    Object? directCostRon = null,
    Object? paidDirectlyByParticipant = null,
    Object? cardId = freezed,
    Object? cardType = freezed,
    Object? source = null,
    Object? deleted = null,
    Object? createdAt = null,
    Object? updatedAt = freezed,
  }) {
    return _then(LiftEvent(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      day: null == day
          ? _self.day
          : day // ignore: cast_nullable_to_non_nullable
              as String,
      timestamp: null == timestamp
          ? _self.timestamp
          : timestamp // ignore: cast_nullable_to_non_nullable
              as String,
      personId: null == personId
          ? _self.personId
          : personId // ignore: cast_nullable_to_non_nullable
              as String,
      personIsInstructor: null == personIsInstructor
          ? _self.personIsInstructor
          : personIsInstructor // ignore: cast_nullable_to_non_nullable
              as bool,
      personGroupIdAtTime: freezed == personGroupIdAtTime
          ? _self.personGroupIdAtTime
          : personGroupIdAtTime // ignore: cast_nullable_to_non_nullable
              as String?,
      recordedByUid: null == recordedByUid
          ? _self.recordedByUid
          : recordedByUid // ignore: cast_nullable_to_non_nullable
              as String,
      isGuestLift: null == isGuestLift
          ? _self.isGuestLift
          : isGuestLift // ignore: cast_nullable_to_non_nullable
              as bool,
      pricingMode: null == pricingMode
          ? _self.pricingMode
          : pricingMode // ignore: cast_nullable_to_non_nullable
              as LiftPricingMode,
      liftId: null == liftId
          ? _self.liftId
          : liftId // ignore: cast_nullable_to_non_nullable
              as String,
      liftName: null == liftName
          ? _self.liftName
          : liftName // ignore: cast_nullable_to_non_nullable
              as String,
      liftType: null == liftType
          ? _self.liftType
          : liftType // ignore: cast_nullable_to_non_nullable
              as LiftType,
      locationName: null == locationName
          ? _self.locationName
          : locationName // ignore: cast_nullable_to_non_nullable
              as String,
      points: null == points
          ? _self.points
          : points // ignore: cast_nullable_to_non_nullable
              as int,
      directCostRon: null == directCostRon
          ? _self.directCostRon
          : directCostRon // ignore: cast_nullable_to_non_nullable
              as double,
      paidDirectlyByParticipant: null == paidDirectlyByParticipant
          ? _self.paidDirectlyByParticipant
          : paidDirectlyByParticipant // ignore: cast_nullable_to_non_nullable
              as bool,
      cardId: freezed == cardId
          ? _self.cardId
          : cardId // ignore: cast_nullable_to_non_nullable
              as String?,
      cardType: freezed == cardType
          ? _self.cardType
          : cardType // ignore: cast_nullable_to_non_nullable
              as PricingCategory?,
      source: null == source
          ? _self.source
          : source // ignore: cast_nullable_to_non_nullable
              as LiftEventSource,
      deleted: null == deleted
          ? _self.deleted
          : deleted // ignore: cast_nullable_to_non_nullable
              as bool,
      createdAt: null == createdAt
          ? _self.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as String,
      updatedAt: freezed == updatedAt
          ? _self.updatedAt
          : updatedAt // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }
}

/// Adds pattern-matching-related methods to [LiftEvent].
extension LiftEventPatterns on LiftEvent {
  /// A variant of `map` that fallback to returning `orElse`.
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case final Subclass value:
  ///     return ...;
  ///   case _:
  ///     return orElse();
  /// }
  /// ```

  @optionalTypeArgs
  TResult maybeMap<TResult extends Object?>(
    TResult Function(_LiftEvent value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _LiftEvent() when $default != null:
        return $default(_that);
      case _:
        return orElse();
    }
  }

  /// A `switch`-like method, using callbacks.
  ///
  /// Callbacks receives the raw object, upcasted.
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case final Subclass value:
  ///     return ...;
  ///   case final Subclass2 value:
  ///     return ...;
  /// }
  /// ```

  @optionalTypeArgs
  TResult map<TResult extends Object?>(
    TResult Function(_LiftEvent value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _LiftEvent():
        return $default(_that);
      case _:
        throw StateError('Unexpected subclass');
    }
  }

  /// A variant of `map` that fallback to returning `null`.
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case final Subclass value:
  ///     return ...;
  ///   case _:
  ///     return null;
  /// }
  /// ```

  @optionalTypeArgs
  TResult? mapOrNull<TResult extends Object?>(
    TResult? Function(_LiftEvent value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _LiftEvent() when $default != null:
        return $default(_that);
      case _:
        return null;
    }
  }

  /// A variant of `when` that fallback to an `orElse` callback.
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case Subclass(:final field):
  ///     return ...;
  ///   case _:
  ///     return orElse();
  /// }
  /// ```

  @optionalTypeArgs
  TResult maybeWhen<TResult extends Object?>(
    TResult Function(
            String id,
            String day,
            String timestamp,
            String personId,
            bool personIsInstructor,
            String? personGroupIdAtTime,
            String recordedByUid,
            bool isGuestLift,
            LiftPricingMode pricingMode,
            String liftId,
            String liftName,
            LiftType liftType,
            String locationName,
            int points,
            double directCostRon,
            bool paidDirectlyByParticipant,
            String? cardId,
            PricingCategory? cardType,
            LiftEventSource source,
            bool deleted,
            String createdAt,
            String? updatedAt)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _LiftEvent() when $default != null:
        return $default(
            _that.id,
            _that.day,
            _that.timestamp,
            _that.personId,
            _that.personIsInstructor,
            _that.personGroupIdAtTime,
            _that.recordedByUid,
            _that.isGuestLift,
            _that.pricingMode,
            _that.liftId,
            _that.liftName,
            _that.liftType,
            _that.locationName,
            _that.points,
            _that.directCostRon,
            _that.paidDirectlyByParticipant,
            _that.cardId,
            _that.cardType,
            _that.source,
            _that.deleted,
            _that.createdAt,
            _that.updatedAt);
      case _:
        return orElse();
    }
  }

  /// A `switch`-like method, using callbacks.
  ///
  /// As opposed to `map`, this offers destructuring.
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case Subclass(:final field):
  ///     return ...;
  ///   case Subclass2(:final field2):
  ///     return ...;
  /// }
  /// ```

  @optionalTypeArgs
  TResult when<TResult extends Object?>(
    TResult Function(
            String id,
            String day,
            String timestamp,
            String personId,
            bool personIsInstructor,
            String? personGroupIdAtTime,
            String recordedByUid,
            bool isGuestLift,
            LiftPricingMode pricingMode,
            String liftId,
            String liftName,
            LiftType liftType,
            String locationName,
            int points,
            double directCostRon,
            bool paidDirectlyByParticipant,
            String? cardId,
            PricingCategory? cardType,
            LiftEventSource source,
            bool deleted,
            String createdAt,
            String? updatedAt)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _LiftEvent():
        return $default(
            _that.id,
            _that.day,
            _that.timestamp,
            _that.personId,
            _that.personIsInstructor,
            _that.personGroupIdAtTime,
            _that.recordedByUid,
            _that.isGuestLift,
            _that.pricingMode,
            _that.liftId,
            _that.liftName,
            _that.liftType,
            _that.locationName,
            _that.points,
            _that.directCostRon,
            _that.paidDirectlyByParticipant,
            _that.cardId,
            _that.cardType,
            _that.source,
            _that.deleted,
            _that.createdAt,
            _that.updatedAt);
      case _:
        throw StateError('Unexpected subclass');
    }
  }

  /// A variant of `when` that fallback to returning `null`
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case Subclass(:final field):
  ///     return ...;
  ///   case _:
  ///     return null;
  /// }
  /// ```

  @optionalTypeArgs
  TResult? whenOrNull<TResult extends Object?>(
    TResult? Function(
            String id,
            String day,
            String timestamp,
            String personId,
            bool personIsInstructor,
            String? personGroupIdAtTime,
            String recordedByUid,
            bool isGuestLift,
            LiftPricingMode pricingMode,
            String liftId,
            String liftName,
            LiftType liftType,
            String locationName,
            int points,
            double directCostRon,
            bool paidDirectlyByParticipant,
            String? cardId,
            PricingCategory? cardType,
            LiftEventSource source,
            bool deleted,
            String createdAt,
            String? updatedAt)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _LiftEvent() when $default != null:
        return $default(
            _that.id,
            _that.day,
            _that.timestamp,
            _that.personId,
            _that.personIsInstructor,
            _that.personGroupIdAtTime,
            _that.recordedByUid,
            _that.isGuestLift,
            _that.pricingMode,
            _that.liftId,
            _that.liftName,
            _that.liftType,
            _that.locationName,
            _that.points,
            _that.directCostRon,
            _that.paidDirectlyByParticipant,
            _that.cardId,
            _that.cardType,
            _that.source,
            _that.deleted,
            _that.createdAt,
            _that.updatedAt);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _LiftEvent implements LiftEvent {
  const _LiftEvent(
      {required this.id,
      required this.day,
      required this.timestamp,
      required this.personId,
      this.personIsInstructor = false,
      this.personGroupIdAtTime,
      required this.recordedByUid,
      this.isGuestLift = false,
      this.pricingMode = LiftPricingMode.points,
      required this.liftId,
      required this.liftName,
      this.liftType = LiftType.other,
      required this.locationName,
      this.points = 0,
      this.directCostRon = 0,
      this.paidDirectlyByParticipant = false,
      this.cardId,
      this.cardType,
      this.source = LiftEventSource.mobileInstructor,
      this.deleted = false,
      required this.createdAt,
      this.updatedAt});
  factory _LiftEvent.fromJson(Map<String, dynamic> json) =>
      _$LiftEventFromJson(json);

  @override
  final String id;
  @override
  final String day;
  @override
  final String timestamp;
  @override
  final String personId;
  @override
  @JsonKey()
  final bool personIsInstructor;
  @override
  final String? personGroupIdAtTime;
  @override
  final String recordedByUid;
  @override
  @JsonKey()
  final bool isGuestLift;
  @override
  @JsonKey()
  final LiftPricingMode pricingMode;
  @override
  final String liftId;
  @override
  final String liftName;
  @override
  @JsonKey()
  final LiftType liftType;
  @override
  final String locationName;
  @override
  @JsonKey()
  final int points;
  @override
  @JsonKey()
  final double directCostRon;
  @override
  @JsonKey()
  final bool paidDirectlyByParticipant;
  @override
  final String? cardId;
  @override
  final PricingCategory? cardType;
  @override
  @JsonKey()
  final LiftEventSource source;
  @override
  @JsonKey()
  final bool deleted;
  @override
  final String createdAt;
  @override
  final String? updatedAt;

  /// Create a copy of LiftEvent
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$LiftEventCopyWith<_LiftEvent> get copyWith =>
      __$LiftEventCopyWithImpl<_LiftEvent>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$LiftEventToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _LiftEvent &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.day, day) || other.day == day) &&
            (identical(other.timestamp, timestamp) ||
                other.timestamp == timestamp) &&
            (identical(other.personId, personId) ||
                other.personId == personId) &&
            (identical(other.personIsInstructor, personIsInstructor) ||
                other.personIsInstructor == personIsInstructor) &&
            (identical(other.personGroupIdAtTime, personGroupIdAtTime) ||
                other.personGroupIdAtTime == personGroupIdAtTime) &&
            (identical(other.recordedByUid, recordedByUid) ||
                other.recordedByUid == recordedByUid) &&
            (identical(other.isGuestLift, isGuestLift) ||
                other.isGuestLift == isGuestLift) &&
            (identical(other.pricingMode, pricingMode) ||
                other.pricingMode == pricingMode) &&
            (identical(other.liftId, liftId) || other.liftId == liftId) &&
            (identical(other.liftName, liftName) ||
                other.liftName == liftName) &&
            (identical(other.liftType, liftType) ||
                other.liftType == liftType) &&
            (identical(other.locationName, locationName) ||
                other.locationName == locationName) &&
            (identical(other.points, points) || other.points == points) &&
            (identical(other.directCostRon, directCostRon) ||
                other.directCostRon == directCostRon) &&
            (identical(other.paidDirectlyByParticipant,
                    paidDirectlyByParticipant) ||
                other.paidDirectlyByParticipant == paidDirectlyByParticipant) &&
            (identical(other.cardId, cardId) || other.cardId == cardId) &&
            (identical(other.cardType, cardType) ||
                other.cardType == cardType) &&
            (identical(other.source, source) || other.source == source) &&
            (identical(other.deleted, deleted) || other.deleted == deleted) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.updatedAt, updatedAt) ||
                other.updatedAt == updatedAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hashAll([
      runtimeType,
      id,
      day,
      timestamp,
      personId,
      personIsInstructor,
      personGroupIdAtTime,
      recordedByUid,
      isGuestLift,
      pricingMode,
      liftId,
      liftName,
      liftType,
      locationName,
      points,
      directCostRon,
      paidDirectlyByParticipant,
      cardId,
      cardType,
      source,
      deleted,
      createdAt,
      updatedAt
    ]);
  }

  @override
  String toString() {
    return 'LiftEvent(id: $id, day: $day, timestamp: $timestamp, personId: $personId, personIsInstructor: $personIsInstructor, personGroupIdAtTime: $personGroupIdAtTime, recordedByUid: $recordedByUid, isGuestLift: $isGuestLift, pricingMode: $pricingMode, liftId: $liftId, liftName: $liftName, liftType: $liftType, locationName: $locationName, points: $points, directCostRon: $directCostRon, paidDirectlyByParticipant: $paidDirectlyByParticipant, cardId: $cardId, cardType: $cardType, source: $source, deleted: $deleted, createdAt: $createdAt, updatedAt: $updatedAt)';
  }
}

/// @nodoc
abstract mixin class _$LiftEventCopyWith<$Res>
    implements $LiftEventCopyWith<$Res> {
  factory _$LiftEventCopyWith(
          _LiftEvent value, $Res Function(_LiftEvent) _then) =
      __$LiftEventCopyWithImpl;
  @override
  @useResult
  $Res call(
      {String id,
      String day,
      String timestamp,
      String personId,
      bool personIsInstructor,
      String? personGroupIdAtTime,
      String recordedByUid,
      bool isGuestLift,
      LiftPricingMode pricingMode,
      String liftId,
      String liftName,
      LiftType liftType,
      String locationName,
      int points,
      double directCostRon,
      bool paidDirectlyByParticipant,
      String? cardId,
      PricingCategory? cardType,
      LiftEventSource source,
      bool deleted,
      String createdAt,
      String? updatedAt});
}

/// @nodoc
class __$LiftEventCopyWithImpl<$Res> implements _$LiftEventCopyWith<$Res> {
  __$LiftEventCopyWithImpl(this._self, this._then);

  final _LiftEvent _self;
  final $Res Function(_LiftEvent) _then;

  /// Create a copy of LiftEvent
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? day = null,
    Object? timestamp = null,
    Object? personId = null,
    Object? personIsInstructor = null,
    Object? personGroupIdAtTime = freezed,
    Object? recordedByUid = null,
    Object? isGuestLift = null,
    Object? pricingMode = null,
    Object? liftId = null,
    Object? liftName = null,
    Object? liftType = null,
    Object? locationName = null,
    Object? points = null,
    Object? directCostRon = null,
    Object? paidDirectlyByParticipant = null,
    Object? cardId = freezed,
    Object? cardType = freezed,
    Object? source = null,
    Object? deleted = null,
    Object? createdAt = null,
    Object? updatedAt = freezed,
  }) {
    return _then(_LiftEvent(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      day: null == day
          ? _self.day
          : day // ignore: cast_nullable_to_non_nullable
              as String,
      timestamp: null == timestamp
          ? _self.timestamp
          : timestamp // ignore: cast_nullable_to_non_nullable
              as String,
      personId: null == personId
          ? _self.personId
          : personId // ignore: cast_nullable_to_non_nullable
              as String,
      personIsInstructor: null == personIsInstructor
          ? _self.personIsInstructor
          : personIsInstructor // ignore: cast_nullable_to_non_nullable
              as bool,
      personGroupIdAtTime: freezed == personGroupIdAtTime
          ? _self.personGroupIdAtTime
          : personGroupIdAtTime // ignore: cast_nullable_to_non_nullable
              as String?,
      recordedByUid: null == recordedByUid
          ? _self.recordedByUid
          : recordedByUid // ignore: cast_nullable_to_non_nullable
              as String,
      isGuestLift: null == isGuestLift
          ? _self.isGuestLift
          : isGuestLift // ignore: cast_nullable_to_non_nullable
              as bool,
      pricingMode: null == pricingMode
          ? _self.pricingMode
          : pricingMode // ignore: cast_nullable_to_non_nullable
              as LiftPricingMode,
      liftId: null == liftId
          ? _self.liftId
          : liftId // ignore: cast_nullable_to_non_nullable
              as String,
      liftName: null == liftName
          ? _self.liftName
          : liftName // ignore: cast_nullable_to_non_nullable
              as String,
      liftType: null == liftType
          ? _self.liftType
          : liftType // ignore: cast_nullable_to_non_nullable
              as LiftType,
      locationName: null == locationName
          ? _self.locationName
          : locationName // ignore: cast_nullable_to_non_nullable
              as String,
      points: null == points
          ? _self.points
          : points // ignore: cast_nullable_to_non_nullable
              as int,
      directCostRon: null == directCostRon
          ? _self.directCostRon
          : directCostRon // ignore: cast_nullable_to_non_nullable
              as double,
      paidDirectlyByParticipant: null == paidDirectlyByParticipant
          ? _self.paidDirectlyByParticipant
          : paidDirectlyByParticipant // ignore: cast_nullable_to_non_nullable
              as bool,
      cardId: freezed == cardId
          ? _self.cardId
          : cardId // ignore: cast_nullable_to_non_nullable
              as String?,
      cardType: freezed == cardType
          ? _self.cardType
          : cardType // ignore: cast_nullable_to_non_nullable
              as PricingCategory?,
      source: null == source
          ? _self.source
          : source // ignore: cast_nullable_to_non_nullable
              as LiftEventSource,
      deleted: null == deleted
          ? _self.deleted
          : deleted // ignore: cast_nullable_to_non_nullable
              as bool,
      createdAt: null == createdAt
          ? _self.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as String,
      updatedAt: freezed == updatedAt
          ? _self.updatedAt
          : updatedAt // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }
}

/// @nodoc
mixin _$SkiCard {
  String get id;
  String get serialNumber;
  PricingCategory get cardType;
  String? get assignedInstructorUid;
  String? get assignedInstructorName;
  int get pointsBeforeCamp;
  int get pointsLoadedInCamp;
  int? get pointsAfterCampReal;
  CardStatus get status;
  String? get notes;

  /// Create a copy of SkiCard
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $SkiCardCopyWith<SkiCard> get copyWith =>
      _$SkiCardCopyWithImpl<SkiCard>(this as SkiCard, _$identity);

  /// Serializes this SkiCard to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as SkiCard;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is SkiCard &&
            (identical(other.id, _this.id) || other.id == _this.id) &&
            (identical(other.serialNumber, _this.serialNumber) ||
                other.serialNumber == _this.serialNumber) &&
            (identical(other.cardType, _this.cardType) ||
                other.cardType == _this.cardType) &&
            (identical(
                    other.assignedInstructorUid, _this.assignedInstructorUid) ||
                other.assignedInstructorUid == _this.assignedInstructorUid) &&
            (identical(other.assignedInstructorName,
                    _this.assignedInstructorName) ||
                other.assignedInstructorName == _this.assignedInstructorName) &&
            (identical(other.pointsBeforeCamp, _this.pointsBeforeCamp) ||
                other.pointsBeforeCamp == _this.pointsBeforeCamp) &&
            (identical(other.pointsLoadedInCamp, _this.pointsLoadedInCamp) ||
                other.pointsLoadedInCamp == _this.pointsLoadedInCamp) &&
            (identical(other.pointsAfterCampReal, _this.pointsAfterCampReal) ||
                other.pointsAfterCampReal == _this.pointsAfterCampReal) &&
            (identical(other.status, _this.status) ||
                other.status == _this.status) &&
            (identical(other.notes, _this.notes) ||
                other.notes == _this.notes));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as SkiCard;
    return Object.hash(
        runtimeType,
        _this.id,
        _this.serialNumber,
        _this.cardType,
        _this.assignedInstructorUid,
        _this.assignedInstructorName,
        _this.pointsBeforeCamp,
        _this.pointsLoadedInCamp,
        _this.pointsAfterCampReal,
        _this.status,
        _this.notes);
  }

  @override
  String toString() {
    final _this = this as SkiCard;
    return 'SkiCard(id: ${_this.id}, serialNumber: ${_this.serialNumber}, cardType: ${_this.cardType}, assignedInstructorUid: ${_this.assignedInstructorUid}, assignedInstructorName: ${_this.assignedInstructorName}, pointsBeforeCamp: ${_this.pointsBeforeCamp}, pointsLoadedInCamp: ${_this.pointsLoadedInCamp}, pointsAfterCampReal: ${_this.pointsAfterCampReal}, status: ${_this.status}, notes: ${_this.notes})';
  }
}

/// @nodoc
abstract mixin class $SkiCardCopyWith<$Res> {
  factory $SkiCardCopyWith(SkiCard value, $Res Function(SkiCard) _then) =
      _$SkiCardCopyWithImpl;
  @useResult
  $Res call(
      {String id,
      String serialNumber,
      PricingCategory cardType,
      String? assignedInstructorUid,
      String? assignedInstructorName,
      int pointsBeforeCamp,
      int pointsLoadedInCamp,
      int? pointsAfterCampReal,
      CardStatus status,
      String? notes});
}

/// @nodoc
class _$SkiCardCopyWithImpl<$Res> implements $SkiCardCopyWith<$Res> {
  _$SkiCardCopyWithImpl(this._self, this._then);

  final SkiCard _self;
  final $Res Function(SkiCard) _then;

  /// Create a copy of SkiCard
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? serialNumber = null,
    Object? cardType = null,
    Object? assignedInstructorUid = freezed,
    Object? assignedInstructorName = freezed,
    Object? pointsBeforeCamp = null,
    Object? pointsLoadedInCamp = null,
    Object? pointsAfterCampReal = freezed,
    Object? status = null,
    Object? notes = freezed,
  }) {
    return _then(SkiCard(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      serialNumber: null == serialNumber
          ? _self.serialNumber
          : serialNumber // ignore: cast_nullable_to_non_nullable
              as String,
      cardType: null == cardType
          ? _self.cardType
          : cardType // ignore: cast_nullable_to_non_nullable
              as PricingCategory,
      assignedInstructorUid: freezed == assignedInstructorUid
          ? _self.assignedInstructorUid
          : assignedInstructorUid // ignore: cast_nullable_to_non_nullable
              as String?,
      assignedInstructorName: freezed == assignedInstructorName
          ? _self.assignedInstructorName
          : assignedInstructorName // ignore: cast_nullable_to_non_nullable
              as String?,
      pointsBeforeCamp: null == pointsBeforeCamp
          ? _self.pointsBeforeCamp
          : pointsBeforeCamp // ignore: cast_nullable_to_non_nullable
              as int,
      pointsLoadedInCamp: null == pointsLoadedInCamp
          ? _self.pointsLoadedInCamp
          : pointsLoadedInCamp // ignore: cast_nullable_to_non_nullable
              as int,
      pointsAfterCampReal: freezed == pointsAfterCampReal
          ? _self.pointsAfterCampReal
          : pointsAfterCampReal // ignore: cast_nullable_to_non_nullable
              as int?,
      status: null == status
          ? _self.status
          : status // ignore: cast_nullable_to_non_nullable
              as CardStatus,
      notes: freezed == notes
          ? _self.notes
          : notes // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }
}

/// Adds pattern-matching-related methods to [SkiCard].
extension SkiCardPatterns on SkiCard {
  /// A variant of `map` that fallback to returning `orElse`.
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case final Subclass value:
  ///     return ...;
  ///   case _:
  ///     return orElse();
  /// }
  /// ```

  @optionalTypeArgs
  TResult maybeMap<TResult extends Object?>(
    TResult Function(_SkiCard value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _SkiCard() when $default != null:
        return $default(_that);
      case _:
        return orElse();
    }
  }

  /// A `switch`-like method, using callbacks.
  ///
  /// Callbacks receives the raw object, upcasted.
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case final Subclass value:
  ///     return ...;
  ///   case final Subclass2 value:
  ///     return ...;
  /// }
  /// ```

  @optionalTypeArgs
  TResult map<TResult extends Object?>(
    TResult Function(_SkiCard value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _SkiCard():
        return $default(_that);
      case _:
        throw StateError('Unexpected subclass');
    }
  }

  /// A variant of `map` that fallback to returning `null`.
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case final Subclass value:
  ///     return ...;
  ///   case _:
  ///     return null;
  /// }
  /// ```

  @optionalTypeArgs
  TResult? mapOrNull<TResult extends Object?>(
    TResult? Function(_SkiCard value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _SkiCard() when $default != null:
        return $default(_that);
      case _:
        return null;
    }
  }

  /// A variant of `when` that fallback to an `orElse` callback.
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case Subclass(:final field):
  ///     return ...;
  ///   case _:
  ///     return orElse();
  /// }
  /// ```

  @optionalTypeArgs
  TResult maybeWhen<TResult extends Object?>(
    TResult Function(
            String id,
            String serialNumber,
            PricingCategory cardType,
            String? assignedInstructorUid,
            String? assignedInstructorName,
            int pointsBeforeCamp,
            int pointsLoadedInCamp,
            int? pointsAfterCampReal,
            CardStatus status,
            String? notes)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _SkiCard() when $default != null:
        return $default(
            _that.id,
            _that.serialNumber,
            _that.cardType,
            _that.assignedInstructorUid,
            _that.assignedInstructorName,
            _that.pointsBeforeCamp,
            _that.pointsLoadedInCamp,
            _that.pointsAfterCampReal,
            _that.status,
            _that.notes);
      case _:
        return orElse();
    }
  }

  /// A `switch`-like method, using callbacks.
  ///
  /// As opposed to `map`, this offers destructuring.
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case Subclass(:final field):
  ///     return ...;
  ///   case Subclass2(:final field2):
  ///     return ...;
  /// }
  /// ```

  @optionalTypeArgs
  TResult when<TResult extends Object?>(
    TResult Function(
            String id,
            String serialNumber,
            PricingCategory cardType,
            String? assignedInstructorUid,
            String? assignedInstructorName,
            int pointsBeforeCamp,
            int pointsLoadedInCamp,
            int? pointsAfterCampReal,
            CardStatus status,
            String? notes)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _SkiCard():
        return $default(
            _that.id,
            _that.serialNumber,
            _that.cardType,
            _that.assignedInstructorUid,
            _that.assignedInstructorName,
            _that.pointsBeforeCamp,
            _that.pointsLoadedInCamp,
            _that.pointsAfterCampReal,
            _that.status,
            _that.notes);
      case _:
        throw StateError('Unexpected subclass');
    }
  }

  /// A variant of `when` that fallback to returning `null`
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case Subclass(:final field):
  ///     return ...;
  ///   case _:
  ///     return null;
  /// }
  /// ```

  @optionalTypeArgs
  TResult? whenOrNull<TResult extends Object?>(
    TResult? Function(
            String id,
            String serialNumber,
            PricingCategory cardType,
            String? assignedInstructorUid,
            String? assignedInstructorName,
            int pointsBeforeCamp,
            int pointsLoadedInCamp,
            int? pointsAfterCampReal,
            CardStatus status,
            String? notes)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _SkiCard() when $default != null:
        return $default(
            _that.id,
            _that.serialNumber,
            _that.cardType,
            _that.assignedInstructorUid,
            _that.assignedInstructorName,
            _that.pointsBeforeCamp,
            _that.pointsLoadedInCamp,
            _that.pointsAfterCampReal,
            _that.status,
            _that.notes);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _SkiCard implements SkiCard {
  const _SkiCard(
      {required this.id,
      required this.serialNumber,
      required this.cardType,
      this.assignedInstructorUid,
      this.assignedInstructorName,
      this.pointsBeforeCamp = 0,
      this.pointsLoadedInCamp = 0,
      this.pointsAfterCampReal,
      this.status = CardStatus.active,
      this.notes});
  factory _SkiCard.fromJson(Map<String, dynamic> json) =>
      _$SkiCardFromJson(json);

  @override
  final String id;
  @override
  final String serialNumber;
  @override
  final PricingCategory cardType;
  @override
  final String? assignedInstructorUid;
  @override
  final String? assignedInstructorName;
  @override
  @JsonKey()
  final int pointsBeforeCamp;
  @override
  @JsonKey()
  final int pointsLoadedInCamp;
  @override
  final int? pointsAfterCampReal;
  @override
  @JsonKey()
  final CardStatus status;
  @override
  final String? notes;

  /// Create a copy of SkiCard
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$SkiCardCopyWith<_SkiCard> get copyWith =>
      __$SkiCardCopyWithImpl<_SkiCard>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$SkiCardToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _SkiCard &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.serialNumber, serialNumber) ||
                other.serialNumber == serialNumber) &&
            (identical(other.cardType, cardType) ||
                other.cardType == cardType) &&
            (identical(other.assignedInstructorUid, assignedInstructorUid) ||
                other.assignedInstructorUid == assignedInstructorUid) &&
            (identical(other.assignedInstructorName, assignedInstructorName) ||
                other.assignedInstructorName == assignedInstructorName) &&
            (identical(other.pointsBeforeCamp, pointsBeforeCamp) ||
                other.pointsBeforeCamp == pointsBeforeCamp) &&
            (identical(other.pointsLoadedInCamp, pointsLoadedInCamp) ||
                other.pointsLoadedInCamp == pointsLoadedInCamp) &&
            (identical(other.pointsAfterCampReal, pointsAfterCampReal) ||
                other.pointsAfterCampReal == pointsAfterCampReal) &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.notes, notes) || other.notes == notes));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
        runtimeType,
        id,
        serialNumber,
        cardType,
        assignedInstructorUid,
        assignedInstructorName,
        pointsBeforeCamp,
        pointsLoadedInCamp,
        pointsAfterCampReal,
        status,
        notes);
  }

  @override
  String toString() {
    return 'SkiCard(id: $id, serialNumber: $serialNumber, cardType: $cardType, assignedInstructorUid: $assignedInstructorUid, assignedInstructorName: $assignedInstructorName, pointsBeforeCamp: $pointsBeforeCamp, pointsLoadedInCamp: $pointsLoadedInCamp, pointsAfterCampReal: $pointsAfterCampReal, status: $status, notes: $notes)';
  }
}

/// @nodoc
abstract mixin class _$SkiCardCopyWith<$Res> implements $SkiCardCopyWith<$Res> {
  factory _$SkiCardCopyWith(_SkiCard value, $Res Function(_SkiCard) _then) =
      __$SkiCardCopyWithImpl;
  @override
  @useResult
  $Res call(
      {String id,
      String serialNumber,
      PricingCategory cardType,
      String? assignedInstructorUid,
      String? assignedInstructorName,
      int pointsBeforeCamp,
      int pointsLoadedInCamp,
      int? pointsAfterCampReal,
      CardStatus status,
      String? notes});
}

/// @nodoc
class __$SkiCardCopyWithImpl<$Res> implements _$SkiCardCopyWith<$Res> {
  __$SkiCardCopyWithImpl(this._self, this._then);

  final _SkiCard _self;
  final $Res Function(_SkiCard) _then;

  /// Create a copy of SkiCard
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? serialNumber = null,
    Object? cardType = null,
    Object? assignedInstructorUid = freezed,
    Object? assignedInstructorName = freezed,
    Object? pointsBeforeCamp = null,
    Object? pointsLoadedInCamp = null,
    Object? pointsAfterCampReal = freezed,
    Object? status = null,
    Object? notes = freezed,
  }) {
    return _then(_SkiCard(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      serialNumber: null == serialNumber
          ? _self.serialNumber
          : serialNumber // ignore: cast_nullable_to_non_nullable
              as String,
      cardType: null == cardType
          ? _self.cardType
          : cardType // ignore: cast_nullable_to_non_nullable
              as PricingCategory,
      assignedInstructorUid: freezed == assignedInstructorUid
          ? _self.assignedInstructorUid
          : assignedInstructorUid // ignore: cast_nullable_to_non_nullable
              as String?,
      assignedInstructorName: freezed == assignedInstructorName
          ? _self.assignedInstructorName
          : assignedInstructorName // ignore: cast_nullable_to_non_nullable
              as String?,
      pointsBeforeCamp: null == pointsBeforeCamp
          ? _self.pointsBeforeCamp
          : pointsBeforeCamp // ignore: cast_nullable_to_non_nullable
              as int,
      pointsLoadedInCamp: null == pointsLoadedInCamp
          ? _self.pointsLoadedInCamp
          : pointsLoadedInCamp // ignore: cast_nullable_to_non_nullable
              as int,
      pointsAfterCampReal: freezed == pointsAfterCampReal
          ? _self.pointsAfterCampReal
          : pointsAfterCampReal // ignore: cast_nullable_to_non_nullable
              as int?,
      status: null == status
          ? _self.status
          : status // ignore: cast_nullable_to_non_nullable
              as CardStatus,
      notes: freezed == notes
          ? _self.notes
          : notes // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }
}

/// @nodoc
mixin _$CardBalanceInfo {
  SkiCard get card;
  int get pointsUsedTracked;
  int get estimatedRemaining;
  bool get isLow;

  /// Create a copy of CardBalanceInfo
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $CardBalanceInfoCopyWith<CardBalanceInfo> get copyWith =>
      _$CardBalanceInfoCopyWithImpl<CardBalanceInfo>(
          this as CardBalanceInfo, _$identity);

  @override
  bool operator ==(Object other) {
    final _this = this as CardBalanceInfo;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is CardBalanceInfo &&
            (identical(other.card, _this.card) || other.card == _this.card) &&
            (identical(other.pointsUsedTracked, _this.pointsUsedTracked) ||
                other.pointsUsedTracked == _this.pointsUsedTracked) &&
            (identical(other.estimatedRemaining, _this.estimatedRemaining) ||
                other.estimatedRemaining == _this.estimatedRemaining) &&
            (identical(other.isLow, _this.isLow) ||
                other.isLow == _this.isLow));
  }

  @override
  int get hashCode {
    final _this = this as CardBalanceInfo;
    return Object.hash(runtimeType, _this.card, _this.pointsUsedTracked,
        _this.estimatedRemaining, _this.isLow);
  }

  @override
  String toString() {
    final _this = this as CardBalanceInfo;
    return 'CardBalanceInfo(card: ${_this.card}, pointsUsedTracked: ${_this.pointsUsedTracked}, estimatedRemaining: ${_this.estimatedRemaining}, isLow: ${_this.isLow})';
  }
}

/// @nodoc
abstract mixin class $CardBalanceInfoCopyWith<$Res> {
  factory $CardBalanceInfoCopyWith(
          CardBalanceInfo value, $Res Function(CardBalanceInfo) _then) =
      _$CardBalanceInfoCopyWithImpl;
  @useResult
  $Res call(
      {SkiCard card,
      int pointsUsedTracked,
      int estimatedRemaining,
      bool isLow});

  $SkiCardCopyWith<$Res> get card;
}

/// @nodoc
class _$CardBalanceInfoCopyWithImpl<$Res>
    implements $CardBalanceInfoCopyWith<$Res> {
  _$CardBalanceInfoCopyWithImpl(this._self, this._then);

  final CardBalanceInfo _self;
  final $Res Function(CardBalanceInfo) _then;

  /// Create a copy of CardBalanceInfo
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? card = null,
    Object? pointsUsedTracked = null,
    Object? estimatedRemaining = null,
    Object? isLow = null,
  }) {
    return _then(CardBalanceInfo(
      card: null == card
          ? _self.card
          : card // ignore: cast_nullable_to_non_nullable
              as SkiCard,
      pointsUsedTracked: null == pointsUsedTracked
          ? _self.pointsUsedTracked
          : pointsUsedTracked // ignore: cast_nullable_to_non_nullable
              as int,
      estimatedRemaining: null == estimatedRemaining
          ? _self.estimatedRemaining
          : estimatedRemaining // ignore: cast_nullable_to_non_nullable
              as int,
      isLow: null == isLow
          ? _self.isLow
          : isLow // ignore: cast_nullable_to_non_nullable
              as bool,
    ));
  }

  /// Create a copy of CardBalanceInfo
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $SkiCardCopyWith<$Res> get card {
    return $SkiCardCopyWith<$Res>(_self.card, (value) {
      return _then(_self.copyWith(card: value));
    });
  }
}

/// Adds pattern-matching-related methods to [CardBalanceInfo].
extension CardBalanceInfoPatterns on CardBalanceInfo {
  /// A variant of `map` that fallback to returning `orElse`.
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case final Subclass value:
  ///     return ...;
  ///   case _:
  ///     return orElse();
  /// }
  /// ```

  @optionalTypeArgs
  TResult maybeMap<TResult extends Object?>(
    TResult Function(_CardBalanceInfo value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _CardBalanceInfo() when $default != null:
        return $default(_that);
      case _:
        return orElse();
    }
  }

  /// A `switch`-like method, using callbacks.
  ///
  /// Callbacks receives the raw object, upcasted.
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case final Subclass value:
  ///     return ...;
  ///   case final Subclass2 value:
  ///     return ...;
  /// }
  /// ```

  @optionalTypeArgs
  TResult map<TResult extends Object?>(
    TResult Function(_CardBalanceInfo value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _CardBalanceInfo():
        return $default(_that);
      case _:
        throw StateError('Unexpected subclass');
    }
  }

  /// A variant of `map` that fallback to returning `null`.
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case final Subclass value:
  ///     return ...;
  ///   case _:
  ///     return null;
  /// }
  /// ```

  @optionalTypeArgs
  TResult? mapOrNull<TResult extends Object?>(
    TResult? Function(_CardBalanceInfo value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _CardBalanceInfo() when $default != null:
        return $default(_that);
      case _:
        return null;
    }
  }

  /// A variant of `when` that fallback to an `orElse` callback.
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case Subclass(:final field):
  ///     return ...;
  ///   case _:
  ///     return orElse();
  /// }
  /// ```

  @optionalTypeArgs
  TResult maybeWhen<TResult extends Object?>(
    TResult Function(SkiCard card, int pointsUsedTracked,
            int estimatedRemaining, bool isLow)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _CardBalanceInfo() when $default != null:
        return $default(_that.card, _that.pointsUsedTracked,
            _that.estimatedRemaining, _that.isLow);
      case _:
        return orElse();
    }
  }

  /// A `switch`-like method, using callbacks.
  ///
  /// As opposed to `map`, this offers destructuring.
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case Subclass(:final field):
  ///     return ...;
  ///   case Subclass2(:final field2):
  ///     return ...;
  /// }
  /// ```

  @optionalTypeArgs
  TResult when<TResult extends Object?>(
    TResult Function(SkiCard card, int pointsUsedTracked,
            int estimatedRemaining, bool isLow)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _CardBalanceInfo():
        return $default(_that.card, _that.pointsUsedTracked,
            _that.estimatedRemaining, _that.isLow);
      case _:
        throw StateError('Unexpected subclass');
    }
  }

  /// A variant of `when` that fallback to returning `null`
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case Subclass(:final field):
  ///     return ...;
  ///   case _:
  ///     return null;
  /// }
  /// ```

  @optionalTypeArgs
  TResult? whenOrNull<TResult extends Object?>(
    TResult? Function(SkiCard card, int pointsUsedTracked,
            int estimatedRemaining, bool isLow)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _CardBalanceInfo() when $default != null:
        return $default(_that.card, _that.pointsUsedTracked,
            _that.estimatedRemaining, _that.isLow);
      case _:
        return null;
    }
  }
}

/// @nodoc

class _CardBalanceInfo implements CardBalanceInfo {
  const _CardBalanceInfo(
      {required this.card,
      required this.pointsUsedTracked,
      required this.estimatedRemaining,
      required this.isLow});

  @override
  final SkiCard card;
  @override
  final int pointsUsedTracked;
  @override
  final int estimatedRemaining;
  @override
  final bool isLow;

  /// Create a copy of CardBalanceInfo
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$CardBalanceInfoCopyWith<_CardBalanceInfo> get copyWith =>
      __$CardBalanceInfoCopyWithImpl<_CardBalanceInfo>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _CardBalanceInfo &&
            (identical(other.card, card) || other.card == card) &&
            (identical(other.pointsUsedTracked, pointsUsedTracked) ||
                other.pointsUsedTracked == pointsUsedTracked) &&
            (identical(other.estimatedRemaining, estimatedRemaining) ||
                other.estimatedRemaining == estimatedRemaining) &&
            (identical(other.isLow, isLow) || other.isLow == isLow));
  }

  @override
  int get hashCode {
    return Object.hash(
        runtimeType, card, pointsUsedTracked, estimatedRemaining, isLow);
  }

  @override
  String toString() {
    return 'CardBalanceInfo(card: $card, pointsUsedTracked: $pointsUsedTracked, estimatedRemaining: $estimatedRemaining, isLow: $isLow)';
  }
}

/// @nodoc
abstract mixin class _$CardBalanceInfoCopyWith<$Res>
    implements $CardBalanceInfoCopyWith<$Res> {
  factory _$CardBalanceInfoCopyWith(
          _CardBalanceInfo value, $Res Function(_CardBalanceInfo) _then) =
      __$CardBalanceInfoCopyWithImpl;
  @override
  @useResult
  $Res call(
      {SkiCard card,
      int pointsUsedTracked,
      int estimatedRemaining,
      bool isLow});

  @override
  $SkiCardCopyWith<$Res> get card;
}

/// @nodoc
class __$CardBalanceInfoCopyWithImpl<$Res>
    implements _$CardBalanceInfoCopyWith<$Res> {
  __$CardBalanceInfoCopyWithImpl(this._self, this._then);

  final _CardBalanceInfo _self;
  final $Res Function(_CardBalanceInfo) _then;

  /// Create a copy of CardBalanceInfo
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? card = null,
    Object? pointsUsedTracked = null,
    Object? estimatedRemaining = null,
    Object? isLow = null,
  }) {
    return _then(_CardBalanceInfo(
      card: null == card
          ? _self.card
          : card // ignore: cast_nullable_to_non_nullable
              as SkiCard,
      pointsUsedTracked: null == pointsUsedTracked
          ? _self.pointsUsedTracked
          : pointsUsedTracked // ignore: cast_nullable_to_non_nullable
              as int,
      estimatedRemaining: null == estimatedRemaining
          ? _self.estimatedRemaining
          : estimatedRemaining // ignore: cast_nullable_to_non_nullable
              as int,
      isLow: null == isLow
          ? _self.isLow
          : isLow // ignore: cast_nullable_to_non_nullable
              as bool,
    ));
  }

  /// Create a copy of CardBalanceInfo
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $SkiCardCopyWith<$Res> get card {
    return $SkiCardCopyWith<$Res>(_self.card, (value) {
      return _then(_self.copyWith(card: value));
    });
  }
}

// dart format on
