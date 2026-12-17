// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'tracking_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$CampAlert {

 String get id; AlertType get type; String get createdByUid; String get createdByName; String? get participantId; String? get participantName; String get message; double? get lat; double? get lng; String get status; String get createdAt; String? get resolvedAt;
/// Create a copy of CampAlert
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CampAlertCopyWith<CampAlert> get copyWith => _$CampAlertCopyWithImpl<CampAlert>(this as CampAlert, _$identity);

  /// Serializes this CampAlert to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as CampAlert;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CampAlert&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.type, _this.type) || other.type == _this.type)&&(identical(other.createdByUid, _this.createdByUid) || other.createdByUid == _this.createdByUid)&&(identical(other.createdByName, _this.createdByName) || other.createdByName == _this.createdByName)&&(identical(other.participantId, _this.participantId) || other.participantId == _this.participantId)&&(identical(other.participantName, _this.participantName) || other.participantName == _this.participantName)&&(identical(other.message, _this.message) || other.message == _this.message)&&(identical(other.lat, _this.lat) || other.lat == _this.lat)&&(identical(other.lng, _this.lng) || other.lng == _this.lng)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.resolvedAt, _this.resolvedAt) || other.resolvedAt == _this.resolvedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CampAlert;
  return Object.hash(runtimeType,_this.id,_this.type,_this.createdByUid,_this.createdByName,_this.participantId,_this.participantName,_this.message,_this.lat,_this.lng,_this.status,_this.createdAt,_this.resolvedAt);
}

@override
String toString() {
  final _this = this as CampAlert;
  return 'CampAlert(id: ${_this.id}, type: ${_this.type}, createdByUid: ${_this.createdByUid}, createdByName: ${_this.createdByName}, participantId: ${_this.participantId}, participantName: ${_this.participantName}, message: ${_this.message}, lat: ${_this.lat}, lng: ${_this.lng}, status: ${_this.status}, createdAt: ${_this.createdAt}, resolvedAt: ${_this.resolvedAt})';
}


}

/// @nodoc
abstract mixin class $CampAlertCopyWith<$Res>  {
  factory $CampAlertCopyWith(CampAlert value, $Res Function(CampAlert) _then) = _$CampAlertCopyWithImpl;
@useResult
$Res call({
 String id, AlertType type, String createdByUid, String createdByName, String? participantId, String? participantName, String message, double? lat, double? lng, String status, String createdAt, String? resolvedAt
});




}
/// @nodoc
class _$CampAlertCopyWithImpl<$Res>
    implements $CampAlertCopyWith<$Res> {
  _$CampAlertCopyWithImpl(this._self, this._then);

  final CampAlert _self;
  final $Res Function(CampAlert) _then;

/// Create a copy of CampAlert
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? type = null,Object? createdByUid = null,Object? createdByName = null,Object? participantId = freezed,Object? participantName = freezed,Object? message = null,Object? lat = freezed,Object? lng = freezed,Object? status = null,Object? createdAt = null,Object? resolvedAt = freezed,}) {
  return _then(CampAlert(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as AlertType,createdByUid: null == createdByUid ? _self.createdByUid : createdByUid // ignore: cast_nullable_to_non_nullable
as String,createdByName: null == createdByName ? _self.createdByName : createdByName // ignore: cast_nullable_to_non_nullable
as String,participantId: freezed == participantId ? _self.participantId : participantId // ignore: cast_nullable_to_non_nullable
as String?,participantName: freezed == participantName ? _self.participantName : participantName // ignore: cast_nullable_to_non_nullable
as String?,message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,lat: freezed == lat ? _self.lat : lat // ignore: cast_nullable_to_non_nullable
as double?,lng: freezed == lng ? _self.lng : lng // ignore: cast_nullable_to_non_nullable
as double?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as String,resolvedAt: freezed == resolvedAt ? _self.resolvedAt : resolvedAt // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [CampAlert].
extension CampAlertPatterns on CampAlert {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CampAlert value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CampAlert() when $default != null:
return $default(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CampAlert value)  $default,){
final _that = this;
switch (_that) {
case _CampAlert():
return $default(_that);case _:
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CampAlert value)?  $default,){
final _that = this;
switch (_that) {
case _CampAlert() when $default != null:
return $default(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  AlertType type,  String createdByUid,  String createdByName,  String? participantId,  String? participantName,  String message,  double? lat,  double? lng,  String status,  String createdAt,  String? resolvedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CampAlert() when $default != null:
return $default(_that.id,_that.type,_that.createdByUid,_that.createdByName,_that.participantId,_that.participantName,_that.message,_that.lat,_that.lng,_that.status,_that.createdAt,_that.resolvedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  AlertType type,  String createdByUid,  String createdByName,  String? participantId,  String? participantName,  String message,  double? lat,  double? lng,  String status,  String createdAt,  String? resolvedAt)  $default,) {final _that = this;
switch (_that) {
case _CampAlert():
return $default(_that.id,_that.type,_that.createdByUid,_that.createdByName,_that.participantId,_that.participantName,_that.message,_that.lat,_that.lng,_that.status,_that.createdAt,_that.resolvedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  AlertType type,  String createdByUid,  String createdByName,  String? participantId,  String? participantName,  String message,  double? lat,  double? lng,  String status,  String createdAt,  String? resolvedAt)?  $default,) {final _that = this;
switch (_that) {
case _CampAlert() when $default != null:
return $default(_that.id,_that.type,_that.createdByUid,_that.createdByName,_that.participantId,_that.participantName,_that.message,_that.lat,_that.lng,_that.status,_that.createdAt,_that.resolvedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CampAlert implements CampAlert {
  const _CampAlert({required this.id, required this.type, required this.createdByUid, required this.createdByName, this.participantId, this.participantName, required this.message, this.lat, this.lng, this.status = 'open', required this.createdAt, this.resolvedAt});
  factory _CampAlert.fromJson(Map<String, dynamic> json) => _$CampAlertFromJson(json);

@override final  String id;
@override final  AlertType type;
@override final  String createdByUid;
@override final  String createdByName;
@override final  String? participantId;
@override final  String? participantName;
@override final  String message;
@override final  double? lat;
@override final  double? lng;
@override@JsonKey() final  String status;
@override final  String createdAt;
@override final  String? resolvedAt;

/// Create a copy of CampAlert
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CampAlertCopyWith<_CampAlert> get copyWith => __$CampAlertCopyWithImpl<_CampAlert>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CampAlertToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CampAlert&&(identical(other.id, id) || other.id == id)&&(identical(other.type, type) || other.type == type)&&(identical(other.createdByUid, createdByUid) || other.createdByUid == createdByUid)&&(identical(other.createdByName, createdByName) || other.createdByName == createdByName)&&(identical(other.participantId, participantId) || other.participantId == participantId)&&(identical(other.participantName, participantName) || other.participantName == participantName)&&(identical(other.message, message) || other.message == message)&&(identical(other.lat, lat) || other.lat == lat)&&(identical(other.lng, lng) || other.lng == lng)&&(identical(other.status, status) || other.status == status)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.resolvedAt, resolvedAt) || other.resolvedAt == resolvedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,type,createdByUid,createdByName,participantId,participantName,message,lat,lng,status,createdAt,resolvedAt);
}

@override
String toString() {
    return 'CampAlert(id: $id, type: $type, createdByUid: $createdByUid, createdByName: $createdByName, participantId: $participantId, participantName: $participantName, message: $message, lat: $lat, lng: $lng, status: $status, createdAt: $createdAt, resolvedAt: $resolvedAt)';
}


}

/// @nodoc
abstract mixin class _$CampAlertCopyWith<$Res> implements $CampAlertCopyWith<$Res> {
  factory _$CampAlertCopyWith(_CampAlert value, $Res Function(_CampAlert) _then) = __$CampAlertCopyWithImpl;
@override @useResult
$Res call({
 String id, AlertType type, String createdByUid, String createdByName, String? participantId, String? participantName, String message, double? lat, double? lng, String status, String createdAt, String? resolvedAt
});




}
/// @nodoc
class __$CampAlertCopyWithImpl<$Res>
    implements _$CampAlertCopyWith<$Res> {
  __$CampAlertCopyWithImpl(this._self, this._then);

  final _CampAlert _self;
  final $Res Function(_CampAlert) _then;

/// Create a copy of CampAlert
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? type = null,Object? createdByUid = null,Object? createdByName = null,Object? participantId = freezed,Object? participantName = freezed,Object? message = null,Object? lat = freezed,Object? lng = freezed,Object? status = null,Object? createdAt = null,Object? resolvedAt = freezed,}) {
  return _then(_CampAlert(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as AlertType,createdByUid: null == createdByUid ? _self.createdByUid : createdByUid // ignore: cast_nullable_to_non_nullable
as String,createdByName: null == createdByName ? _self.createdByName : createdByName // ignore: cast_nullable_to_non_nullable
as String,participantId: freezed == participantId ? _self.participantId : participantId // ignore: cast_nullable_to_non_nullable
as String?,participantName: freezed == participantName ? _self.participantName : participantName // ignore: cast_nullable_to_non_nullable
as String?,message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,lat: freezed == lat ? _self.lat : lat // ignore: cast_nullable_to_non_nullable
as double?,lng: freezed == lng ? _self.lng : lng // ignore: cast_nullable_to_non_nullable
as double?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as String,resolvedAt: freezed == resolvedAt ? _self.resolvedAt : resolvedAt // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$LiveLocation {

 String get instructorUid; String get instructorName; String? get groupName; double get lat; double get lng; double get accuracyMeters; double? get altitudeMeters; int? get batteryPercent; TrackingMode get mode; String? get lastLiftName; String get updatedAt;
/// Create a copy of LiveLocation
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LiveLocationCopyWith<LiveLocation> get copyWith => _$LiveLocationCopyWithImpl<LiveLocation>(this as LiveLocation, _$identity);

  /// Serializes this LiveLocation to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as LiveLocation;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LiveLocation&&(identical(other.instructorUid, _this.instructorUid) || other.instructorUid == _this.instructorUid)&&(identical(other.instructorName, _this.instructorName) || other.instructorName == _this.instructorName)&&(identical(other.groupName, _this.groupName) || other.groupName == _this.groupName)&&(identical(other.lat, _this.lat) || other.lat == _this.lat)&&(identical(other.lng, _this.lng) || other.lng == _this.lng)&&(identical(other.accuracyMeters, _this.accuracyMeters) || other.accuracyMeters == _this.accuracyMeters)&&(identical(other.altitudeMeters, _this.altitudeMeters) || other.altitudeMeters == _this.altitudeMeters)&&(identical(other.batteryPercent, _this.batteryPercent) || other.batteryPercent == _this.batteryPercent)&&(identical(other.mode, _this.mode) || other.mode == _this.mode)&&(identical(other.lastLiftName, _this.lastLiftName) || other.lastLiftName == _this.lastLiftName)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as LiveLocation;
  return Object.hash(runtimeType,_this.instructorUid,_this.instructorName,_this.groupName,_this.lat,_this.lng,_this.accuracyMeters,_this.altitudeMeters,_this.batteryPercent,_this.mode,_this.lastLiftName,_this.updatedAt);
}

@override
String toString() {
  final _this = this as LiveLocation;
  return 'LiveLocation(instructorUid: ${_this.instructorUid}, instructorName: ${_this.instructorName}, groupName: ${_this.groupName}, lat: ${_this.lat}, lng: ${_this.lng}, accuracyMeters: ${_this.accuracyMeters}, altitudeMeters: ${_this.altitudeMeters}, batteryPercent: ${_this.batteryPercent}, mode: ${_this.mode}, lastLiftName: ${_this.lastLiftName}, updatedAt: ${_this.updatedAt})';
}


}

/// @nodoc
abstract mixin class $LiveLocationCopyWith<$Res>  {
  factory $LiveLocationCopyWith(LiveLocation value, $Res Function(LiveLocation) _then) = _$LiveLocationCopyWithImpl;
@useResult
$Res call({
 String instructorUid, String instructorName, String? groupName, double lat, double lng, double accuracyMeters, double? altitudeMeters, int? batteryPercent, TrackingMode mode, String? lastLiftName, String updatedAt
});




}
/// @nodoc
class _$LiveLocationCopyWithImpl<$Res>
    implements $LiveLocationCopyWith<$Res> {
  _$LiveLocationCopyWithImpl(this._self, this._then);

  final LiveLocation _self;
  final $Res Function(LiveLocation) _then;

/// Create a copy of LiveLocation
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? instructorUid = null,Object? instructorName = null,Object? groupName = freezed,Object? lat = null,Object? lng = null,Object? accuracyMeters = null,Object? altitudeMeters = freezed,Object? batteryPercent = freezed,Object? mode = null,Object? lastLiftName = freezed,Object? updatedAt = null,}) {
  return _then(LiveLocation(
instructorUid: null == instructorUid ? _self.instructorUid : instructorUid // ignore: cast_nullable_to_non_nullable
as String,instructorName: null == instructorName ? _self.instructorName : instructorName // ignore: cast_nullable_to_non_nullable
as String,groupName: freezed == groupName ? _self.groupName : groupName // ignore: cast_nullable_to_non_nullable
as String?,lat: null == lat ? _self.lat : lat // ignore: cast_nullable_to_non_nullable
as double,lng: null == lng ? _self.lng : lng // ignore: cast_nullable_to_non_nullable
as double,accuracyMeters: null == accuracyMeters ? _self.accuracyMeters : accuracyMeters // ignore: cast_nullable_to_non_nullable
as double,altitudeMeters: freezed == altitudeMeters ? _self.altitudeMeters : altitudeMeters // ignore: cast_nullable_to_non_nullable
as double?,batteryPercent: freezed == batteryPercent ? _self.batteryPercent : batteryPercent // ignore: cast_nullable_to_non_nullable
as int?,mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as TrackingMode,lastLiftName: freezed == lastLiftName ? _self.lastLiftName : lastLiftName // ignore: cast_nullable_to_non_nullable
as String?,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [LiveLocation].
extension LiveLocationPatterns on LiveLocation {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LiveLocation value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LiveLocation() when $default != null:
return $default(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LiveLocation value)  $default,){
final _that = this;
switch (_that) {
case _LiveLocation():
return $default(_that);case _:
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LiveLocation value)?  $default,){
final _that = this;
switch (_that) {
case _LiveLocation() when $default != null:
return $default(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String instructorUid,  String instructorName,  String? groupName,  double lat,  double lng,  double accuracyMeters,  double? altitudeMeters,  int? batteryPercent,  TrackingMode mode,  String? lastLiftName,  String updatedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _LiveLocation() when $default != null:
return $default(_that.instructorUid,_that.instructorName,_that.groupName,_that.lat,_that.lng,_that.accuracyMeters,_that.altitudeMeters,_that.batteryPercent,_that.mode,_that.lastLiftName,_that.updatedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String instructorUid,  String instructorName,  String? groupName,  double lat,  double lng,  double accuracyMeters,  double? altitudeMeters,  int? batteryPercent,  TrackingMode mode,  String? lastLiftName,  String updatedAt)  $default,) {final _that = this;
switch (_that) {
case _LiveLocation():
return $default(_that.instructorUid,_that.instructorName,_that.groupName,_that.lat,_that.lng,_that.accuracyMeters,_that.altitudeMeters,_that.batteryPercent,_that.mode,_that.lastLiftName,_that.updatedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String instructorUid,  String instructorName,  String? groupName,  double lat,  double lng,  double accuracyMeters,  double? altitudeMeters,  int? batteryPercent,  TrackingMode mode,  String? lastLiftName,  String updatedAt)?  $default,) {final _that = this;
switch (_that) {
case _LiveLocation() when $default != null:
return $default(_that.instructorUid,_that.instructorName,_that.groupName,_that.lat,_that.lng,_that.accuracyMeters,_that.altitudeMeters,_that.batteryPercent,_that.mode,_that.lastLiftName,_that.updatedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _LiveLocation implements LiveLocation {
  const _LiveLocation({required this.instructorUid, required this.instructorName, this.groupName, required this.lat, required this.lng, this.accuracyMeters = 25, this.altitudeMeters, this.batteryPercent, this.mode = TrackingMode.hybrid, this.lastLiftName, required this.updatedAt});
  factory _LiveLocation.fromJson(Map<String, dynamic> json) => _$LiveLocationFromJson(json);

@override final  String instructorUid;
@override final  String instructorName;
@override final  String? groupName;
@override final  double lat;
@override final  double lng;
@override@JsonKey() final  double accuracyMeters;
@override final  double? altitudeMeters;
@override final  int? batteryPercent;
@override@JsonKey() final  TrackingMode mode;
@override final  String? lastLiftName;
@override final  String updatedAt;

/// Create a copy of LiveLocation
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LiveLocationCopyWith<_LiveLocation> get copyWith => __$LiveLocationCopyWithImpl<_LiveLocation>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$LiveLocationToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _LiveLocation&&(identical(other.instructorUid, instructorUid) || other.instructorUid == instructorUid)&&(identical(other.instructorName, instructorName) || other.instructorName == instructorName)&&(identical(other.groupName, groupName) || other.groupName == groupName)&&(identical(other.lat, lat) || other.lat == lat)&&(identical(other.lng, lng) || other.lng == lng)&&(identical(other.accuracyMeters, accuracyMeters) || other.accuracyMeters == accuracyMeters)&&(identical(other.altitudeMeters, altitudeMeters) || other.altitudeMeters == altitudeMeters)&&(identical(other.batteryPercent, batteryPercent) || other.batteryPercent == batteryPercent)&&(identical(other.mode, mode) || other.mode == mode)&&(identical(other.lastLiftName, lastLiftName) || other.lastLiftName == lastLiftName)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,instructorUid,instructorName,groupName,lat,lng,accuracyMeters,altitudeMeters,batteryPercent,mode,lastLiftName,updatedAt);
}

@override
String toString() {
    return 'LiveLocation(instructorUid: $instructorUid, instructorName: $instructorName, groupName: $groupName, lat: $lat, lng: $lng, accuracyMeters: $accuracyMeters, altitudeMeters: $altitudeMeters, batteryPercent: $batteryPercent, mode: $mode, lastLiftName: $lastLiftName, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class _$LiveLocationCopyWith<$Res> implements $LiveLocationCopyWith<$Res> {
  factory _$LiveLocationCopyWith(_LiveLocation value, $Res Function(_LiveLocation) _then) = __$LiveLocationCopyWithImpl;
@override @useResult
$Res call({
 String instructorUid, String instructorName, String? groupName, double lat, double lng, double accuracyMeters, double? altitudeMeters, int? batteryPercent, TrackingMode mode, String? lastLiftName, String updatedAt
});




}
/// @nodoc
class __$LiveLocationCopyWithImpl<$Res>
    implements _$LiveLocationCopyWith<$Res> {
  __$LiveLocationCopyWithImpl(this._self, this._then);

  final _LiveLocation _self;
  final $Res Function(_LiveLocation) _then;

/// Create a copy of LiveLocation
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? instructorUid = null,Object? instructorName = null,Object? groupName = freezed,Object? lat = null,Object? lng = null,Object? accuracyMeters = null,Object? altitudeMeters = freezed,Object? batteryPercent = freezed,Object? mode = null,Object? lastLiftName = freezed,Object? updatedAt = null,}) {
  return _then(_LiveLocation(
instructorUid: null == instructorUid ? _self.instructorUid : instructorUid // ignore: cast_nullable_to_non_nullable
as String,instructorName: null == instructorName ? _self.instructorName : instructorName // ignore: cast_nullable_to_non_nullable
as String,groupName: freezed == groupName ? _self.groupName : groupName // ignore: cast_nullable_to_non_nullable
as String?,lat: null == lat ? _self.lat : lat // ignore: cast_nullable_to_non_nullable
as double,lng: null == lng ? _self.lng : lng // ignore: cast_nullable_to_non_nullable
as double,accuracyMeters: null == accuracyMeters ? _self.accuracyMeters : accuracyMeters // ignore: cast_nullable_to_non_nullable
as double,altitudeMeters: freezed == altitudeMeters ? _self.altitudeMeters : altitudeMeters // ignore: cast_nullable_to_non_nullable
as double?,batteryPercent: freezed == batteryPercent ? _self.batteryPercent : batteryPercent // ignore: cast_nullable_to_non_nullable
as int?,mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as TrackingMode,lastLiftName: freezed == lastLiftName ? _self.lastLiftName : lastLiftName // ignore: cast_nullable_to_non_nullable
as String?,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$GpxTrackStats {

 double get distanceKm; double get verticalDropM; double get verticalAscentM; double get maxSpeedKmh; int get durationMinutes; int get liftCount;
/// Create a copy of GpxTrackStats
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GpxTrackStatsCopyWith<GpxTrackStats> get copyWith => _$GpxTrackStatsCopyWithImpl<GpxTrackStats>(this as GpxTrackStats, _$identity);

  /// Serializes this GpxTrackStats to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as GpxTrackStats;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GpxTrackStats&&(identical(other.distanceKm, _this.distanceKm) || other.distanceKm == _this.distanceKm)&&(identical(other.verticalDropM, _this.verticalDropM) || other.verticalDropM == _this.verticalDropM)&&(identical(other.verticalAscentM, _this.verticalAscentM) || other.verticalAscentM == _this.verticalAscentM)&&(identical(other.maxSpeedKmh, _this.maxSpeedKmh) || other.maxSpeedKmh == _this.maxSpeedKmh)&&(identical(other.durationMinutes, _this.durationMinutes) || other.durationMinutes == _this.durationMinutes)&&(identical(other.liftCount, _this.liftCount) || other.liftCount == _this.liftCount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as GpxTrackStats;
  return Object.hash(runtimeType,_this.distanceKm,_this.verticalDropM,_this.verticalAscentM,_this.maxSpeedKmh,_this.durationMinutes,_this.liftCount);
}

@override
String toString() {
  final _this = this as GpxTrackStats;
  return 'GpxTrackStats(distanceKm: ${_this.distanceKm}, verticalDropM: ${_this.verticalDropM}, verticalAscentM: ${_this.verticalAscentM}, maxSpeedKmh: ${_this.maxSpeedKmh}, durationMinutes: ${_this.durationMinutes}, liftCount: ${_this.liftCount})';
}


}

/// @nodoc
abstract mixin class $GpxTrackStatsCopyWith<$Res>  {
  factory $GpxTrackStatsCopyWith(GpxTrackStats value, $Res Function(GpxTrackStats) _then) = _$GpxTrackStatsCopyWithImpl;
@useResult
$Res call({
 double distanceKm, double verticalDropM, double verticalAscentM, double maxSpeedKmh, int durationMinutes, int liftCount
});




}
/// @nodoc
class _$GpxTrackStatsCopyWithImpl<$Res>
    implements $GpxTrackStatsCopyWith<$Res> {
  _$GpxTrackStatsCopyWithImpl(this._self, this._then);

  final GpxTrackStats _self;
  final $Res Function(GpxTrackStats) _then;

/// Create a copy of GpxTrackStats
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? distanceKm = null,Object? verticalDropM = null,Object? verticalAscentM = null,Object? maxSpeedKmh = null,Object? durationMinutes = null,Object? liftCount = null,}) {
  return _then(GpxTrackStats(
distanceKm: null == distanceKm ? _self.distanceKm : distanceKm // ignore: cast_nullable_to_non_nullable
as double,verticalDropM: null == verticalDropM ? _self.verticalDropM : verticalDropM // ignore: cast_nullable_to_non_nullable
as double,verticalAscentM: null == verticalAscentM ? _self.verticalAscentM : verticalAscentM // ignore: cast_nullable_to_non_nullable
as double,maxSpeedKmh: null == maxSpeedKmh ? _self.maxSpeedKmh : maxSpeedKmh // ignore: cast_nullable_to_non_nullable
as double,durationMinutes: null == durationMinutes ? _self.durationMinutes : durationMinutes // ignore: cast_nullable_to_non_nullable
as int,liftCount: null == liftCount ? _self.liftCount : liftCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [GpxTrackStats].
extension GpxTrackStatsPatterns on GpxTrackStats {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _GpxTrackStats value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _GpxTrackStats() when $default != null:
return $default(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _GpxTrackStats value)  $default,){
final _that = this;
switch (_that) {
case _GpxTrackStats():
return $default(_that);case _:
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _GpxTrackStats value)?  $default,){
final _that = this;
switch (_that) {
case _GpxTrackStats() when $default != null:
return $default(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( double distanceKm,  double verticalDropM,  double verticalAscentM,  double maxSpeedKmh,  int durationMinutes,  int liftCount)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _GpxTrackStats() when $default != null:
return $default(_that.distanceKm,_that.verticalDropM,_that.verticalAscentM,_that.maxSpeedKmh,_that.durationMinutes,_that.liftCount);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( double distanceKm,  double verticalDropM,  double verticalAscentM,  double maxSpeedKmh,  int durationMinutes,  int liftCount)  $default,) {final _that = this;
switch (_that) {
case _GpxTrackStats():
return $default(_that.distanceKm,_that.verticalDropM,_that.verticalAscentM,_that.maxSpeedKmh,_that.durationMinutes,_that.liftCount);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( double distanceKm,  double verticalDropM,  double verticalAscentM,  double maxSpeedKmh,  int durationMinutes,  int liftCount)?  $default,) {final _that = this;
switch (_that) {
case _GpxTrackStats() when $default != null:
return $default(_that.distanceKm,_that.verticalDropM,_that.verticalAscentM,_that.maxSpeedKmh,_that.durationMinutes,_that.liftCount);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _GpxTrackStats implements GpxTrackStats {
  const _GpxTrackStats({this.distanceKm = 0, this.verticalDropM = 0, this.verticalAscentM = 0, this.maxSpeedKmh = 0, this.durationMinutes = 0, this.liftCount = 0});
  factory _GpxTrackStats.fromJson(Map<String, dynamic> json) => _$GpxTrackStatsFromJson(json);

@override@JsonKey() final  double distanceKm;
@override@JsonKey() final  double verticalDropM;
@override@JsonKey() final  double verticalAscentM;
@override@JsonKey() final  double maxSpeedKmh;
@override@JsonKey() final  int durationMinutes;
@override@JsonKey() final  int liftCount;

/// Create a copy of GpxTrackStats
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GpxTrackStatsCopyWith<_GpxTrackStats> get copyWith => __$GpxTrackStatsCopyWithImpl<_GpxTrackStats>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$GpxTrackStatsToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GpxTrackStats&&(identical(other.distanceKm, distanceKm) || other.distanceKm == distanceKm)&&(identical(other.verticalDropM, verticalDropM) || other.verticalDropM == verticalDropM)&&(identical(other.verticalAscentM, verticalAscentM) || other.verticalAscentM == verticalAscentM)&&(identical(other.maxSpeedKmh, maxSpeedKmh) || other.maxSpeedKmh == maxSpeedKmh)&&(identical(other.durationMinutes, durationMinutes) || other.durationMinutes == durationMinutes)&&(identical(other.liftCount, liftCount) || other.liftCount == liftCount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,distanceKm,verticalDropM,verticalAscentM,maxSpeedKmh,durationMinutes,liftCount);
}

@override
String toString() {
    return 'GpxTrackStats(distanceKm: $distanceKm, verticalDropM: $verticalDropM, verticalAscentM: $verticalAscentM, maxSpeedKmh: $maxSpeedKmh, durationMinutes: $durationMinutes, liftCount: $liftCount)';
}


}

/// @nodoc
abstract mixin class _$GpxTrackStatsCopyWith<$Res> implements $GpxTrackStatsCopyWith<$Res> {
  factory _$GpxTrackStatsCopyWith(_GpxTrackStats value, $Res Function(_GpxTrackStats) _then) = __$GpxTrackStatsCopyWithImpl;
@override @useResult
$Res call({
 double distanceKm, double verticalDropM, double verticalAscentM, double maxSpeedKmh, int durationMinutes, int liftCount
});




}
/// @nodoc
class __$GpxTrackStatsCopyWithImpl<$Res>
    implements _$GpxTrackStatsCopyWith<$Res> {
  __$GpxTrackStatsCopyWithImpl(this._self, this._then);

  final _GpxTrackStats _self;
  final $Res Function(_GpxTrackStats) _then;

/// Create a copy of GpxTrackStats
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? distanceKm = null,Object? verticalDropM = null,Object? verticalAscentM = null,Object? maxSpeedKmh = null,Object? durationMinutes = null,Object? liftCount = null,}) {
  return _then(_GpxTrackStats(
distanceKm: null == distanceKm ? _self.distanceKm : distanceKm // ignore: cast_nullable_to_non_nullable
as double,verticalDropM: null == verticalDropM ? _self.verticalDropM : verticalDropM // ignore: cast_nullable_to_non_nullable
as double,verticalAscentM: null == verticalAscentM ? _self.verticalAscentM : verticalAscentM // ignore: cast_nullable_to_non_nullable
as double,maxSpeedKmh: null == maxSpeedKmh ? _self.maxSpeedKmh : maxSpeedKmh // ignore: cast_nullable_to_non_nullable
as double,durationMinutes: null == durationMinutes ? _self.durationMinutes : durationMinutes // ignore: cast_nullable_to_non_nullable
as int,liftCount: null == liftCount ? _self.liftCount : liftCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$GpxTrack {

 String get id; String get instructorUid; String get instructorName; String? get groupId; String? get groupName; String get day; String get storagePath; String get simplifiedPolyline; GpxTrackStats get stats; List<String> get associatedParticipantIds; String get startedAt; String get endedAt; String get uploadedAt;
/// Create a copy of GpxTrack
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GpxTrackCopyWith<GpxTrack> get copyWith => _$GpxTrackCopyWithImpl<GpxTrack>(this as GpxTrack, _$identity);

  /// Serializes this GpxTrack to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as GpxTrack;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GpxTrack&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.instructorUid, _this.instructorUid) || other.instructorUid == _this.instructorUid)&&(identical(other.instructorName, _this.instructorName) || other.instructorName == _this.instructorName)&&(identical(other.groupId, _this.groupId) || other.groupId == _this.groupId)&&(identical(other.groupName, _this.groupName) || other.groupName == _this.groupName)&&(identical(other.day, _this.day) || other.day == _this.day)&&(identical(other.storagePath, _this.storagePath) || other.storagePath == _this.storagePath)&&(identical(other.simplifiedPolyline, _this.simplifiedPolyline) || other.simplifiedPolyline == _this.simplifiedPolyline)&&(identical(other.stats, _this.stats) || other.stats == _this.stats)&&const DeepCollectionEquality().equals(other.associatedParticipantIds, _this.associatedParticipantIds)&&(identical(other.startedAt, _this.startedAt) || other.startedAt == _this.startedAt)&&(identical(other.endedAt, _this.endedAt) || other.endedAt == _this.endedAt)&&(identical(other.uploadedAt, _this.uploadedAt) || other.uploadedAt == _this.uploadedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as GpxTrack;
  return Object.hash(runtimeType,_this.id,_this.instructorUid,_this.instructorName,_this.groupId,_this.groupName,_this.day,_this.storagePath,_this.simplifiedPolyline,_this.stats,const DeepCollectionEquality().hash(_this.associatedParticipantIds),_this.startedAt,_this.endedAt,_this.uploadedAt);
}

@override
String toString() {
  final _this = this as GpxTrack;
  return 'GpxTrack(id: ${_this.id}, instructorUid: ${_this.instructorUid}, instructorName: ${_this.instructorName}, groupId: ${_this.groupId}, groupName: ${_this.groupName}, day: ${_this.day}, storagePath: ${_this.storagePath}, simplifiedPolyline: ${_this.simplifiedPolyline}, stats: ${_this.stats}, associatedParticipantIds: ${_this.associatedParticipantIds}, startedAt: ${_this.startedAt}, endedAt: ${_this.endedAt}, uploadedAt: ${_this.uploadedAt})';
}


}

/// @nodoc
abstract mixin class $GpxTrackCopyWith<$Res>  {
  factory $GpxTrackCopyWith(GpxTrack value, $Res Function(GpxTrack) _then) = _$GpxTrackCopyWithImpl;
@useResult
$Res call({
 String id, String instructorUid, String instructorName, String? groupId, String? groupName, String day, String storagePath, String simplifiedPolyline, GpxTrackStats stats, List<String> associatedParticipantIds, String startedAt, String endedAt, String uploadedAt
});


$GpxTrackStatsCopyWith<$Res> get stats;

}
/// @nodoc
class _$GpxTrackCopyWithImpl<$Res>
    implements $GpxTrackCopyWith<$Res> {
  _$GpxTrackCopyWithImpl(this._self, this._then);

  final GpxTrack _self;
  final $Res Function(GpxTrack) _then;

/// Create a copy of GpxTrack
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? instructorUid = null,Object? instructorName = null,Object? groupId = freezed,Object? groupName = freezed,Object? day = null,Object? storagePath = null,Object? simplifiedPolyline = null,Object? stats = null,Object? associatedParticipantIds = null,Object? startedAt = null,Object? endedAt = null,Object? uploadedAt = null,}) {
  return _then(GpxTrack(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,instructorUid: null == instructorUid ? _self.instructorUid : instructorUid // ignore: cast_nullable_to_non_nullable
as String,instructorName: null == instructorName ? _self.instructorName : instructorName // ignore: cast_nullable_to_non_nullable
as String,groupId: freezed == groupId ? _self.groupId : groupId // ignore: cast_nullable_to_non_nullable
as String?,groupName: freezed == groupName ? _self.groupName : groupName // ignore: cast_nullable_to_non_nullable
as String?,day: null == day ? _self.day : day // ignore: cast_nullable_to_non_nullable
as String,storagePath: null == storagePath ? _self.storagePath : storagePath // ignore: cast_nullable_to_non_nullable
as String,simplifiedPolyline: null == simplifiedPolyline ? _self.simplifiedPolyline : simplifiedPolyline // ignore: cast_nullable_to_non_nullable
as String,stats: null == stats ? _self.stats : stats // ignore: cast_nullable_to_non_nullable
as GpxTrackStats,associatedParticipantIds: null == associatedParticipantIds ? _self.associatedParticipantIds : associatedParticipantIds // ignore: cast_nullable_to_non_nullable
as List<String>,startedAt: null == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as String,endedAt: null == endedAt ? _self.endedAt : endedAt // ignore: cast_nullable_to_non_nullable
as String,uploadedAt: null == uploadedAt ? _self.uploadedAt : uploadedAt // ignore: cast_nullable_to_non_nullable
as String,
  ));
}
/// Create a copy of GpxTrack
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GpxTrackStatsCopyWith<$Res> get stats {
  
  return $GpxTrackStatsCopyWith<$Res>(_self.stats, (value) {
    return _then(_self.copyWith(stats: value));
  });
}
}


/// Adds pattern-matching-related methods to [GpxTrack].
extension GpxTrackPatterns on GpxTrack {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _GpxTrack value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _GpxTrack() when $default != null:
return $default(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _GpxTrack value)  $default,){
final _that = this;
switch (_that) {
case _GpxTrack():
return $default(_that);case _:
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _GpxTrack value)?  $default,){
final _that = this;
switch (_that) {
case _GpxTrack() when $default != null:
return $default(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String instructorUid,  String instructorName,  String? groupId,  String? groupName,  String day,  String storagePath,  String simplifiedPolyline,  GpxTrackStats stats,  List<String> associatedParticipantIds,  String startedAt,  String endedAt,  String uploadedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _GpxTrack() when $default != null:
return $default(_that.id,_that.instructorUid,_that.instructorName,_that.groupId,_that.groupName,_that.day,_that.storagePath,_that.simplifiedPolyline,_that.stats,_that.associatedParticipantIds,_that.startedAt,_that.endedAt,_that.uploadedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String instructorUid,  String instructorName,  String? groupId,  String? groupName,  String day,  String storagePath,  String simplifiedPolyline,  GpxTrackStats stats,  List<String> associatedParticipantIds,  String startedAt,  String endedAt,  String uploadedAt)  $default,) {final _that = this;
switch (_that) {
case _GpxTrack():
return $default(_that.id,_that.instructorUid,_that.instructorName,_that.groupId,_that.groupName,_that.day,_that.storagePath,_that.simplifiedPolyline,_that.stats,_that.associatedParticipantIds,_that.startedAt,_that.endedAt,_that.uploadedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String instructorUid,  String instructorName,  String? groupId,  String? groupName,  String day,  String storagePath,  String simplifiedPolyline,  GpxTrackStats stats,  List<String> associatedParticipantIds,  String startedAt,  String endedAt,  String uploadedAt)?  $default,) {final _that = this;
switch (_that) {
case _GpxTrack() when $default != null:
return $default(_that.id,_that.instructorUid,_that.instructorName,_that.groupId,_that.groupName,_that.day,_that.storagePath,_that.simplifiedPolyline,_that.stats,_that.associatedParticipantIds,_that.startedAt,_that.endedAt,_that.uploadedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _GpxTrack implements GpxTrack {
  const _GpxTrack({required this.id, required this.instructorUid, required this.instructorName, this.groupId, this.groupName, required this.day, required this.storagePath, this.simplifiedPolyline = '', this.stats = const GpxTrackStats(),  List<String> associatedParticipantIds = const <String>[], required this.startedAt, required this.endedAt, required this.uploadedAt}): _associatedParticipantIds = associatedParticipantIds;
  factory _GpxTrack.fromJson(Map<String, dynamic> json) => _$GpxTrackFromJson(json);

@override final  String id;
@override final  String instructorUid;
@override final  String instructorName;
@override final  String? groupId;
@override final  String? groupName;
@override final  String day;
@override final  String storagePath;
@override@JsonKey() final  String simplifiedPolyline;
@override@JsonKey() final  GpxTrackStats stats;
 final  List<String> _associatedParticipantIds;
@override@JsonKey() List<String> get associatedParticipantIds {
  if (_associatedParticipantIds is EqualUnmodifiableListView) return _associatedParticipantIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_associatedParticipantIds);
}

@override final  String startedAt;
@override final  String endedAt;
@override final  String uploadedAt;

/// Create a copy of GpxTrack
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GpxTrackCopyWith<_GpxTrack> get copyWith => __$GpxTrackCopyWithImpl<_GpxTrack>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$GpxTrackToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GpxTrack&&(identical(other.id, id) || other.id == id)&&(identical(other.instructorUid, instructorUid) || other.instructorUid == instructorUid)&&(identical(other.instructorName, instructorName) || other.instructorName == instructorName)&&(identical(other.groupId, groupId) || other.groupId == groupId)&&(identical(other.groupName, groupName) || other.groupName == groupName)&&(identical(other.day, day) || other.day == day)&&(identical(other.storagePath, storagePath) || other.storagePath == storagePath)&&(identical(other.simplifiedPolyline, simplifiedPolyline) || other.simplifiedPolyline == simplifiedPolyline)&&(identical(other.stats, stats) || other.stats == stats)&&const DeepCollectionEquality().equals(other.associatedParticipantIds, _associatedParticipantIds)&&(identical(other.startedAt, startedAt) || other.startedAt == startedAt)&&(identical(other.endedAt, endedAt) || other.endedAt == endedAt)&&(identical(other.uploadedAt, uploadedAt) || other.uploadedAt == uploadedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,instructorUid,instructorName,groupId,groupName,day,storagePath,simplifiedPolyline,stats,const DeepCollectionEquality().hash(_associatedParticipantIds),startedAt,endedAt,uploadedAt);
}

@override
String toString() {
    return 'GpxTrack(id: $id, instructorUid: $instructorUid, instructorName: $instructorName, groupId: $groupId, groupName: $groupName, day: $day, storagePath: $storagePath, simplifiedPolyline: $simplifiedPolyline, stats: $stats, associatedParticipantIds: $associatedParticipantIds, startedAt: $startedAt, endedAt: $endedAt, uploadedAt: $uploadedAt)';
}


}

/// @nodoc
abstract mixin class _$GpxTrackCopyWith<$Res> implements $GpxTrackCopyWith<$Res> {
  factory _$GpxTrackCopyWith(_GpxTrack value, $Res Function(_GpxTrack) _then) = __$GpxTrackCopyWithImpl;
@override @useResult
$Res call({
 String id, String instructorUid, String instructorName, String? groupId, String? groupName, String day, String storagePath, String simplifiedPolyline, GpxTrackStats stats, List<String> associatedParticipantIds, String startedAt, String endedAt, String uploadedAt
});


@override $GpxTrackStatsCopyWith<$Res> get stats;

}
/// @nodoc
class __$GpxTrackCopyWithImpl<$Res>
    implements _$GpxTrackCopyWith<$Res> {
  __$GpxTrackCopyWithImpl(this._self, this._then);

  final _GpxTrack _self;
  final $Res Function(_GpxTrack) _then;

/// Create a copy of GpxTrack
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? instructorUid = null,Object? instructorName = null,Object? groupId = freezed,Object? groupName = freezed,Object? day = null,Object? storagePath = null,Object? simplifiedPolyline = null,Object? stats = null,Object? associatedParticipantIds = null,Object? startedAt = null,Object? endedAt = null,Object? uploadedAt = null,}) {
  return _then(_GpxTrack(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,instructorUid: null == instructorUid ? _self.instructorUid : instructorUid // ignore: cast_nullable_to_non_nullable
as String,instructorName: null == instructorName ? _self.instructorName : instructorName // ignore: cast_nullable_to_non_nullable
as String,groupId: freezed == groupId ? _self.groupId : groupId // ignore: cast_nullable_to_non_nullable
as String?,groupName: freezed == groupName ? _self.groupName : groupName // ignore: cast_nullable_to_non_nullable
as String?,day: null == day ? _self.day : day // ignore: cast_nullable_to_non_nullable
as String,storagePath: null == storagePath ? _self.storagePath : storagePath // ignore: cast_nullable_to_non_nullable
as String,simplifiedPolyline: null == simplifiedPolyline ? _self.simplifiedPolyline : simplifiedPolyline // ignore: cast_nullable_to_non_nullable
as String,stats: null == stats ? _self.stats : stats // ignore: cast_nullable_to_non_nullable
as GpxTrackStats,associatedParticipantIds: null == associatedParticipantIds ? _self._associatedParticipantIds : associatedParticipantIds // ignore: cast_nullable_to_non_nullable
as List<String>,startedAt: null == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as String,endedAt: null == endedAt ? _self.endedAt : endedAt // ignore: cast_nullable_to_non_nullable
as String,uploadedAt: null == uploadedAt ? _self.uploadedAt : uploadedAt // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

/// Create a copy of GpxTrack
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GpxTrackStatsCopyWith<$Res> get stats {
  
  return $GpxTrackStatsCopyWith<$Res>(_self.stats, (value) {
    return _then(_self.copyWith(stats: value));
  });
}
}


/// @nodoc
mixin _$GroupTransferNotice {

 String get id; String get participantId; String get participantName; String? get fromGroupId; String? get fromGroupName; String? get fromInstructorUid; String? get toGroupId; String? get toGroupName; String get movedByUid; String get movedByName; bool get acknowledged; String get createdAt; String? get acknowledgedAt;
/// Create a copy of GroupTransferNotice
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GroupTransferNoticeCopyWith<GroupTransferNotice> get copyWith => _$GroupTransferNoticeCopyWithImpl<GroupTransferNotice>(this as GroupTransferNotice, _$identity);

  /// Serializes this GroupTransferNotice to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as GroupTransferNotice;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GroupTransferNotice&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.participantId, _this.participantId) || other.participantId == _this.participantId)&&(identical(other.participantName, _this.participantName) || other.participantName == _this.participantName)&&(identical(other.fromGroupId, _this.fromGroupId) || other.fromGroupId == _this.fromGroupId)&&(identical(other.fromGroupName, _this.fromGroupName) || other.fromGroupName == _this.fromGroupName)&&(identical(other.fromInstructorUid, _this.fromInstructorUid) || other.fromInstructorUid == _this.fromInstructorUid)&&(identical(other.toGroupId, _this.toGroupId) || other.toGroupId == _this.toGroupId)&&(identical(other.toGroupName, _this.toGroupName) || other.toGroupName == _this.toGroupName)&&(identical(other.movedByUid, _this.movedByUid) || other.movedByUid == _this.movedByUid)&&(identical(other.movedByName, _this.movedByName) || other.movedByName == _this.movedByName)&&(identical(other.acknowledged, _this.acknowledged) || other.acknowledged == _this.acknowledged)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.acknowledgedAt, _this.acknowledgedAt) || other.acknowledgedAt == _this.acknowledgedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as GroupTransferNotice;
  return Object.hash(runtimeType,_this.id,_this.participantId,_this.participantName,_this.fromGroupId,_this.fromGroupName,_this.fromInstructorUid,_this.toGroupId,_this.toGroupName,_this.movedByUid,_this.movedByName,_this.acknowledged,_this.createdAt,_this.acknowledgedAt);
}

@override
String toString() {
  final _this = this as GroupTransferNotice;
  return 'GroupTransferNotice(id: ${_this.id}, participantId: ${_this.participantId}, participantName: ${_this.participantName}, fromGroupId: ${_this.fromGroupId}, fromGroupName: ${_this.fromGroupName}, fromInstructorUid: ${_this.fromInstructorUid}, toGroupId: ${_this.toGroupId}, toGroupName: ${_this.toGroupName}, movedByUid: ${_this.movedByUid}, movedByName: ${_this.movedByName}, acknowledged: ${_this.acknowledged}, createdAt: ${_this.createdAt}, acknowledgedAt: ${_this.acknowledgedAt})';
}


}

/// @nodoc
abstract mixin class $GroupTransferNoticeCopyWith<$Res>  {
  factory $GroupTransferNoticeCopyWith(GroupTransferNotice value, $Res Function(GroupTransferNotice) _then) = _$GroupTransferNoticeCopyWithImpl;
@useResult
$Res call({
 String id, String participantId, String participantName, String? fromGroupId, String? fromGroupName, String? fromInstructorUid, String? toGroupId, String? toGroupName, String movedByUid, String movedByName, bool acknowledged, String createdAt, String? acknowledgedAt
});




}
/// @nodoc
class _$GroupTransferNoticeCopyWithImpl<$Res>
    implements $GroupTransferNoticeCopyWith<$Res> {
  _$GroupTransferNoticeCopyWithImpl(this._self, this._then);

  final GroupTransferNotice _self;
  final $Res Function(GroupTransferNotice) _then;

/// Create a copy of GroupTransferNotice
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? participantId = null,Object? participantName = null,Object? fromGroupId = freezed,Object? fromGroupName = freezed,Object? fromInstructorUid = freezed,Object? toGroupId = freezed,Object? toGroupName = freezed,Object? movedByUid = null,Object? movedByName = null,Object? acknowledged = null,Object? createdAt = null,Object? acknowledgedAt = freezed,}) {
  return _then(GroupTransferNotice(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,participantId: null == participantId ? _self.participantId : participantId // ignore: cast_nullable_to_non_nullable
as String,participantName: null == participantName ? _self.participantName : participantName // ignore: cast_nullable_to_non_nullable
as String,fromGroupId: freezed == fromGroupId ? _self.fromGroupId : fromGroupId // ignore: cast_nullable_to_non_nullable
as String?,fromGroupName: freezed == fromGroupName ? _self.fromGroupName : fromGroupName // ignore: cast_nullable_to_non_nullable
as String?,fromInstructorUid: freezed == fromInstructorUid ? _self.fromInstructorUid : fromInstructorUid // ignore: cast_nullable_to_non_nullable
as String?,toGroupId: freezed == toGroupId ? _self.toGroupId : toGroupId // ignore: cast_nullable_to_non_nullable
as String?,toGroupName: freezed == toGroupName ? _self.toGroupName : toGroupName // ignore: cast_nullable_to_non_nullable
as String?,movedByUid: null == movedByUid ? _self.movedByUid : movedByUid // ignore: cast_nullable_to_non_nullable
as String,movedByName: null == movedByName ? _self.movedByName : movedByName // ignore: cast_nullable_to_non_nullable
as String,acknowledged: null == acknowledged ? _self.acknowledged : acknowledged // ignore: cast_nullable_to_non_nullable
as bool,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as String,acknowledgedAt: freezed == acknowledgedAt ? _self.acknowledgedAt : acknowledgedAt // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [GroupTransferNotice].
extension GroupTransferNoticePatterns on GroupTransferNotice {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _GroupTransferNotice value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _GroupTransferNotice() when $default != null:
return $default(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _GroupTransferNotice value)  $default,){
final _that = this;
switch (_that) {
case _GroupTransferNotice():
return $default(_that);case _:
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _GroupTransferNotice value)?  $default,){
final _that = this;
switch (_that) {
case _GroupTransferNotice() when $default != null:
return $default(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String participantId,  String participantName,  String? fromGroupId,  String? fromGroupName,  String? fromInstructorUid,  String? toGroupId,  String? toGroupName,  String movedByUid,  String movedByName,  bool acknowledged,  String createdAt,  String? acknowledgedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _GroupTransferNotice() when $default != null:
return $default(_that.id,_that.participantId,_that.participantName,_that.fromGroupId,_that.fromGroupName,_that.fromInstructorUid,_that.toGroupId,_that.toGroupName,_that.movedByUid,_that.movedByName,_that.acknowledged,_that.createdAt,_that.acknowledgedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String participantId,  String participantName,  String? fromGroupId,  String? fromGroupName,  String? fromInstructorUid,  String? toGroupId,  String? toGroupName,  String movedByUid,  String movedByName,  bool acknowledged,  String createdAt,  String? acknowledgedAt)  $default,) {final _that = this;
switch (_that) {
case _GroupTransferNotice():
return $default(_that.id,_that.participantId,_that.participantName,_that.fromGroupId,_that.fromGroupName,_that.fromInstructorUid,_that.toGroupId,_that.toGroupName,_that.movedByUid,_that.movedByName,_that.acknowledged,_that.createdAt,_that.acknowledgedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String participantId,  String participantName,  String? fromGroupId,  String? fromGroupName,  String? fromInstructorUid,  String? toGroupId,  String? toGroupName,  String movedByUid,  String movedByName,  bool acknowledged,  String createdAt,  String? acknowledgedAt)?  $default,) {final _that = this;
switch (_that) {
case _GroupTransferNotice() when $default != null:
return $default(_that.id,_that.participantId,_that.participantName,_that.fromGroupId,_that.fromGroupName,_that.fromInstructorUid,_that.toGroupId,_that.toGroupName,_that.movedByUid,_that.movedByName,_that.acknowledged,_that.createdAt,_that.acknowledgedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _GroupTransferNotice implements GroupTransferNotice {
  const _GroupTransferNotice({required this.id, required this.participantId, required this.participantName, this.fromGroupId, this.fromGroupName, this.fromInstructorUid, this.toGroupId, this.toGroupName, required this.movedByUid, required this.movedByName, this.acknowledged = false, required this.createdAt, this.acknowledgedAt});
  factory _GroupTransferNotice.fromJson(Map<String, dynamic> json) => _$GroupTransferNoticeFromJson(json);

@override final  String id;
@override final  String participantId;
@override final  String participantName;
@override final  String? fromGroupId;
@override final  String? fromGroupName;
@override final  String? fromInstructorUid;
@override final  String? toGroupId;
@override final  String? toGroupName;
@override final  String movedByUid;
@override final  String movedByName;
@override@JsonKey() final  bool acknowledged;
@override final  String createdAt;
@override final  String? acknowledgedAt;

/// Create a copy of GroupTransferNotice
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GroupTransferNoticeCopyWith<_GroupTransferNotice> get copyWith => __$GroupTransferNoticeCopyWithImpl<_GroupTransferNotice>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$GroupTransferNoticeToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GroupTransferNotice&&(identical(other.id, id) || other.id == id)&&(identical(other.participantId, participantId) || other.participantId == participantId)&&(identical(other.participantName, participantName) || other.participantName == participantName)&&(identical(other.fromGroupId, fromGroupId) || other.fromGroupId == fromGroupId)&&(identical(other.fromGroupName, fromGroupName) || other.fromGroupName == fromGroupName)&&(identical(other.fromInstructorUid, fromInstructorUid) || other.fromInstructorUid == fromInstructorUid)&&(identical(other.toGroupId, toGroupId) || other.toGroupId == toGroupId)&&(identical(other.toGroupName, toGroupName) || other.toGroupName == toGroupName)&&(identical(other.movedByUid, movedByUid) || other.movedByUid == movedByUid)&&(identical(other.movedByName, movedByName) || other.movedByName == movedByName)&&(identical(other.acknowledged, acknowledged) || other.acknowledged == acknowledged)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.acknowledgedAt, acknowledgedAt) || other.acknowledgedAt == acknowledgedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,participantId,participantName,fromGroupId,fromGroupName,fromInstructorUid,toGroupId,toGroupName,movedByUid,movedByName,acknowledged,createdAt,acknowledgedAt);
}

@override
String toString() {
    return 'GroupTransferNotice(id: $id, participantId: $participantId, participantName: $participantName, fromGroupId: $fromGroupId, fromGroupName: $fromGroupName, fromInstructorUid: $fromInstructorUid, toGroupId: $toGroupId, toGroupName: $toGroupName, movedByUid: $movedByUid, movedByName: $movedByName, acknowledged: $acknowledged, createdAt: $createdAt, acknowledgedAt: $acknowledgedAt)';
}


}

/// @nodoc
abstract mixin class _$GroupTransferNoticeCopyWith<$Res> implements $GroupTransferNoticeCopyWith<$Res> {
  factory _$GroupTransferNoticeCopyWith(_GroupTransferNotice value, $Res Function(_GroupTransferNotice) _then) = __$GroupTransferNoticeCopyWithImpl;
@override @useResult
$Res call({
 String id, String participantId, String participantName, String? fromGroupId, String? fromGroupName, String? fromInstructorUid, String? toGroupId, String? toGroupName, String movedByUid, String movedByName, bool acknowledged, String createdAt, String? acknowledgedAt
});




}
/// @nodoc
class __$GroupTransferNoticeCopyWithImpl<$Res>
    implements _$GroupTransferNoticeCopyWith<$Res> {
  __$GroupTransferNoticeCopyWithImpl(this._self, this._then);

  final _GroupTransferNotice _self;
  final $Res Function(_GroupTransferNotice) _then;

/// Create a copy of GroupTransferNotice
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? participantId = null,Object? participantName = null,Object? fromGroupId = freezed,Object? fromGroupName = freezed,Object? fromInstructorUid = freezed,Object? toGroupId = freezed,Object? toGroupName = freezed,Object? movedByUid = null,Object? movedByName = null,Object? acknowledged = null,Object? createdAt = null,Object? acknowledgedAt = freezed,}) {
  return _then(_GroupTransferNotice(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,participantId: null == participantId ? _self.participantId : participantId // ignore: cast_nullable_to_non_nullable
as String,participantName: null == participantName ? _self.participantName : participantName // ignore: cast_nullable_to_non_nullable
as String,fromGroupId: freezed == fromGroupId ? _self.fromGroupId : fromGroupId // ignore: cast_nullable_to_non_nullable
as String?,fromGroupName: freezed == fromGroupName ? _self.fromGroupName : fromGroupName // ignore: cast_nullable_to_non_nullable
as String?,fromInstructorUid: freezed == fromInstructorUid ? _self.fromInstructorUid : fromInstructorUid // ignore: cast_nullable_to_non_nullable
as String?,toGroupId: freezed == toGroupId ? _self.toGroupId : toGroupId // ignore: cast_nullable_to_non_nullable
as String?,toGroupName: freezed == toGroupName ? _self.toGroupName : toGroupName // ignore: cast_nullable_to_non_nullable
as String?,movedByUid: null == movedByUid ? _self.movedByUid : movedByUid // ignore: cast_nullable_to_non_nullable
as String,movedByName: null == movedByName ? _self.movedByName : movedByName // ignore: cast_nullable_to_non_nullable
as String,acknowledged: null == acknowledged ? _self.acknowledged : acknowledged // ignore: cast_nullable_to_non_nullable
as bool,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as String,acknowledgedAt: freezed == acknowledgedAt ? _self.acknowledgedAt : acknowledgedAt // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
