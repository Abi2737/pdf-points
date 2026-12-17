// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'camp_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$AppUser {
  String get uid;
  UserRole get role;
  String get firstName;
  String get lastName;
  String get email;
  String? get phone;
  String get preferredLanguage;
  bool get active;

  /// Create a copy of AppUser
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $AppUserCopyWith<AppUser> get copyWith =>
      _$AppUserCopyWithImpl<AppUser>(this as AppUser, _$identity);

  /// Serializes this AppUser to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as AppUser;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is AppUser &&
            (identical(other.uid, _this.uid) || other.uid == _this.uid) &&
            (identical(other.role, _this.role) || other.role == _this.role) &&
            (identical(other.firstName, _this.firstName) ||
                other.firstName == _this.firstName) &&
            (identical(other.lastName, _this.lastName) ||
                other.lastName == _this.lastName) &&
            (identical(other.email, _this.email) ||
                other.email == _this.email) &&
            (identical(other.phone, _this.phone) ||
                other.phone == _this.phone) &&
            (identical(other.preferredLanguage, _this.preferredLanguage) ||
                other.preferredLanguage == _this.preferredLanguage) &&
            (identical(other.active, _this.active) ||
                other.active == _this.active));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as AppUser;
    return Object.hash(
        runtimeType,
        _this.uid,
        _this.role,
        _this.firstName,
        _this.lastName,
        _this.email,
        _this.phone,
        _this.preferredLanguage,
        _this.active);
  }

  @override
  String toString() {
    final _this = this as AppUser;
    return 'AppUser(uid: ${_this.uid}, role: ${_this.role}, firstName: ${_this.firstName}, lastName: ${_this.lastName}, email: ${_this.email}, phone: ${_this.phone}, preferredLanguage: ${_this.preferredLanguage}, active: ${_this.active})';
  }
}

/// @nodoc
abstract mixin class $AppUserCopyWith<$Res> {
  factory $AppUserCopyWith(AppUser value, $Res Function(AppUser) _then) =
      _$AppUserCopyWithImpl;
  @useResult
  $Res call(
      {String uid,
      UserRole role,
      String firstName,
      String lastName,
      String email,
      String? phone,
      String preferredLanguage,
      bool active});
}

/// @nodoc
class _$AppUserCopyWithImpl<$Res> implements $AppUserCopyWith<$Res> {
  _$AppUserCopyWithImpl(this._self, this._then);

  final AppUser _self;
  final $Res Function(AppUser) _then;

  /// Create a copy of AppUser
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? uid = null,
    Object? role = null,
    Object? firstName = null,
    Object? lastName = null,
    Object? email = null,
    Object? phone = freezed,
    Object? preferredLanguage = null,
    Object? active = null,
  }) {
    return _then(AppUser(
      uid: null == uid
          ? _self.uid
          : uid // ignore: cast_nullable_to_non_nullable
              as String,
      role: null == role
          ? _self.role
          : role // ignore: cast_nullable_to_non_nullable
              as UserRole,
      firstName: null == firstName
          ? _self.firstName
          : firstName // ignore: cast_nullable_to_non_nullable
              as String,
      lastName: null == lastName
          ? _self.lastName
          : lastName // ignore: cast_nullable_to_non_nullable
              as String,
      email: null == email
          ? _self.email
          : email // ignore: cast_nullable_to_non_nullable
              as String,
      phone: freezed == phone
          ? _self.phone
          : phone // ignore: cast_nullable_to_non_nullable
              as String?,
      preferredLanguage: null == preferredLanguage
          ? _self.preferredLanguage
          : preferredLanguage // ignore: cast_nullable_to_non_nullable
              as String,
      active: null == active
          ? _self.active
          : active // ignore: cast_nullable_to_non_nullable
              as bool,
    ));
  }
}

/// Adds pattern-matching-related methods to [AppUser].
extension AppUserPatterns on AppUser {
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
    TResult Function(_AppUser value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _AppUser() when $default != null:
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
    TResult Function(_AppUser value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _AppUser():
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
    TResult? Function(_AppUser value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _AppUser() when $default != null:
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
            String uid,
            UserRole role,
            String firstName,
            String lastName,
            String email,
            String? phone,
            String preferredLanguage,
            bool active)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _AppUser() when $default != null:
        return $default(_that.uid, _that.role, _that.firstName, _that.lastName,
            _that.email, _that.phone, _that.preferredLanguage, _that.active);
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
            String uid,
            UserRole role,
            String firstName,
            String lastName,
            String email,
            String? phone,
            String preferredLanguage,
            bool active)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _AppUser():
        return $default(_that.uid, _that.role, _that.firstName, _that.lastName,
            _that.email, _that.phone, _that.preferredLanguage, _that.active);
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
            String uid,
            UserRole role,
            String firstName,
            String lastName,
            String email,
            String? phone,
            String preferredLanguage,
            bool active)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _AppUser() when $default != null:
        return $default(_that.uid, _that.role, _that.firstName, _that.lastName,
            _that.email, _that.phone, _that.preferredLanguage, _that.active);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _AppUser extends AppUser {
  const _AppUser(
      {required this.uid,
      required this.role,
      required this.firstName,
      required this.lastName,
      required this.email,
      this.phone,
      this.preferredLanguage = 'ro',
      this.active = true})
      : super._();
  factory _AppUser.fromJson(Map<String, dynamic> json) =>
      _$AppUserFromJson(json);

  @override
  final String uid;
  @override
  final UserRole role;
  @override
  final String firstName;
  @override
  final String lastName;
  @override
  final String email;
  @override
  final String? phone;
  @override
  @JsonKey()
  final String preferredLanguage;
  @override
  @JsonKey()
  final bool active;

  /// Create a copy of AppUser
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$AppUserCopyWith<_AppUser> get copyWith =>
      __$AppUserCopyWithImpl<_AppUser>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$AppUserToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _AppUser &&
            (identical(other.uid, uid) || other.uid == uid) &&
            (identical(other.role, role) || other.role == role) &&
            (identical(other.firstName, firstName) ||
                other.firstName == firstName) &&
            (identical(other.lastName, lastName) ||
                other.lastName == lastName) &&
            (identical(other.email, email) || other.email == email) &&
            (identical(other.phone, phone) || other.phone == phone) &&
            (identical(other.preferredLanguage, preferredLanguage) ||
                other.preferredLanguage == preferredLanguage) &&
            (identical(other.active, active) || other.active == active));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(runtimeType, uid, role, firstName, lastName, email,
        phone, preferredLanguage, active);
  }

  @override
  String toString() {
    return 'AppUser(uid: $uid, role: $role, firstName: $firstName, lastName: $lastName, email: $email, phone: $phone, preferredLanguage: $preferredLanguage, active: $active)';
  }
}

/// @nodoc
abstract mixin class _$AppUserCopyWith<$Res> implements $AppUserCopyWith<$Res> {
  factory _$AppUserCopyWith(_AppUser value, $Res Function(_AppUser) _then) =
      __$AppUserCopyWithImpl;
  @override
  @useResult
  $Res call(
      {String uid,
      UserRole role,
      String firstName,
      String lastName,
      String email,
      String? phone,
      String preferredLanguage,
      bool active});
}

/// @nodoc
class __$AppUserCopyWithImpl<$Res> implements _$AppUserCopyWith<$Res> {
  __$AppUserCopyWithImpl(this._self, this._then);

  final _AppUser _self;
  final $Res Function(_AppUser) _then;

  /// Create a copy of AppUser
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? uid = null,
    Object? role = null,
    Object? firstName = null,
    Object? lastName = null,
    Object? email = null,
    Object? phone = freezed,
    Object? preferredLanguage = null,
    Object? active = null,
  }) {
    return _then(_AppUser(
      uid: null == uid
          ? _self.uid
          : uid // ignore: cast_nullable_to_non_nullable
              as String,
      role: null == role
          ? _self.role
          : role // ignore: cast_nullable_to_non_nullable
              as UserRole,
      firstName: null == firstName
          ? _self.firstName
          : firstName // ignore: cast_nullable_to_non_nullable
              as String,
      lastName: null == lastName
          ? _self.lastName
          : lastName // ignore: cast_nullable_to_non_nullable
              as String,
      email: null == email
          ? _self.email
          : email // ignore: cast_nullable_to_non_nullable
              as String,
      phone: freezed == phone
          ? _self.phone
          : phone // ignore: cast_nullable_to_non_nullable
              as String?,
      preferredLanguage: null == preferredLanguage
          ? _self.preferredLanguage
          : preferredLanguage // ignore: cast_nullable_to_non_nullable
              as String,
      active: null == active
          ? _self.active
          : active // ignore: cast_nullable_to_non_nullable
              as bool,
    ));
  }
}

/// @nodoc
mixin _$LiftDefinition {
  String get id;
  String get name;
  String? get code;
  LiftType get type;
  int get defaultPoints;
  String get locationName;
  int? get verticalMeters;
  bool get active;

  /// Create a copy of LiftDefinition
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $LiftDefinitionCopyWith<LiftDefinition> get copyWith =>
      _$LiftDefinitionCopyWithImpl<LiftDefinition>(
          this as LiftDefinition, _$identity);

  /// Serializes this LiftDefinition to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as LiftDefinition;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is LiftDefinition &&
            (identical(other.id, _this.id) || other.id == _this.id) &&
            (identical(other.name, _this.name) || other.name == _this.name) &&
            (identical(other.code, _this.code) || other.code == _this.code) &&
            (identical(other.type, _this.type) || other.type == _this.type) &&
            (identical(other.defaultPoints, _this.defaultPoints) ||
                other.defaultPoints == _this.defaultPoints) &&
            (identical(other.locationName, _this.locationName) ||
                other.locationName == _this.locationName) &&
            (identical(other.verticalMeters, _this.verticalMeters) ||
                other.verticalMeters == _this.verticalMeters) &&
            (identical(other.active, _this.active) ||
                other.active == _this.active));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as LiftDefinition;
    return Object.hash(
        runtimeType,
        _this.id,
        _this.name,
        _this.code,
        _this.type,
        _this.defaultPoints,
        _this.locationName,
        _this.verticalMeters,
        _this.active);
  }

  @override
  String toString() {
    final _this = this as LiftDefinition;
    return 'LiftDefinition(id: ${_this.id}, name: ${_this.name}, code: ${_this.code}, type: ${_this.type}, defaultPoints: ${_this.defaultPoints}, locationName: ${_this.locationName}, verticalMeters: ${_this.verticalMeters}, active: ${_this.active})';
  }
}

/// @nodoc
abstract mixin class $LiftDefinitionCopyWith<$Res> {
  factory $LiftDefinitionCopyWith(
          LiftDefinition value, $Res Function(LiftDefinition) _then) =
      _$LiftDefinitionCopyWithImpl;
  @useResult
  $Res call(
      {String id,
      String name,
      String? code,
      LiftType type,
      int defaultPoints,
      String locationName,
      int? verticalMeters,
      bool active});
}

/// @nodoc
class _$LiftDefinitionCopyWithImpl<$Res>
    implements $LiftDefinitionCopyWith<$Res> {
  _$LiftDefinitionCopyWithImpl(this._self, this._then);

  final LiftDefinition _self;
  final $Res Function(LiftDefinition) _then;

  /// Create a copy of LiftDefinition
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? code = freezed,
    Object? type = null,
    Object? defaultPoints = null,
    Object? locationName = null,
    Object? verticalMeters = freezed,
    Object? active = null,
  }) {
    return _then(LiftDefinition(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      name: null == name
          ? _self.name
          : name // ignore: cast_nullable_to_non_nullable
              as String,
      code: freezed == code
          ? _self.code
          : code // ignore: cast_nullable_to_non_nullable
              as String?,
      type: null == type
          ? _self.type
          : type // ignore: cast_nullable_to_non_nullable
              as LiftType,
      defaultPoints: null == defaultPoints
          ? _self.defaultPoints
          : defaultPoints // ignore: cast_nullable_to_non_nullable
              as int,
      locationName: null == locationName
          ? _self.locationName
          : locationName // ignore: cast_nullable_to_non_nullable
              as String,
      verticalMeters: freezed == verticalMeters
          ? _self.verticalMeters
          : verticalMeters // ignore: cast_nullable_to_non_nullable
              as int?,
      active: null == active
          ? _self.active
          : active // ignore: cast_nullable_to_non_nullable
              as bool,
    ));
  }
}

/// Adds pattern-matching-related methods to [LiftDefinition].
extension LiftDefinitionPatterns on LiftDefinition {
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
    TResult Function(_LiftDefinition value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _LiftDefinition() when $default != null:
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
    TResult Function(_LiftDefinition value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _LiftDefinition():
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
    TResult? Function(_LiftDefinition value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _LiftDefinition() when $default != null:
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
            String name,
            String? code,
            LiftType type,
            int defaultPoints,
            String locationName,
            int? verticalMeters,
            bool active)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _LiftDefinition() when $default != null:
        return $default(
            _that.id,
            _that.name,
            _that.code,
            _that.type,
            _that.defaultPoints,
            _that.locationName,
            _that.verticalMeters,
            _that.active);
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
            String name,
            String? code,
            LiftType type,
            int defaultPoints,
            String locationName,
            int? verticalMeters,
            bool active)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _LiftDefinition():
        return $default(
            _that.id,
            _that.name,
            _that.code,
            _that.type,
            _that.defaultPoints,
            _that.locationName,
            _that.verticalMeters,
            _that.active);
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
            String name,
            String? code,
            LiftType type,
            int defaultPoints,
            String locationName,
            int? verticalMeters,
            bool active)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _LiftDefinition() when $default != null:
        return $default(
            _that.id,
            _that.name,
            _that.code,
            _that.type,
            _that.defaultPoints,
            _that.locationName,
            _that.verticalMeters,
            _that.active);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _LiftDefinition implements LiftDefinition {
  const _LiftDefinition(
      {required this.id,
      required this.name,
      this.code,
      required this.type,
      required this.defaultPoints,
      required this.locationName,
      this.verticalMeters,
      this.active = true});
  factory _LiftDefinition.fromJson(Map<String, dynamic> json) =>
      _$LiftDefinitionFromJson(json);

  @override
  final String id;
  @override
  final String name;
  @override
  final String? code;
  @override
  final LiftType type;
  @override
  final int defaultPoints;
  @override
  final String locationName;
  @override
  final int? verticalMeters;
  @override
  @JsonKey()
  final bool active;

  /// Create a copy of LiftDefinition
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$LiftDefinitionCopyWith<_LiftDefinition> get copyWith =>
      __$LiftDefinitionCopyWithImpl<_LiftDefinition>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$LiftDefinitionToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _LiftDefinition &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.code, code) || other.code == code) &&
            (identical(other.type, type) || other.type == type) &&
            (identical(other.defaultPoints, defaultPoints) ||
                other.defaultPoints == defaultPoints) &&
            (identical(other.locationName, locationName) ||
                other.locationName == locationName) &&
            (identical(other.verticalMeters, verticalMeters) ||
                other.verticalMeters == verticalMeters) &&
            (identical(other.active, active) || other.active == active));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(runtimeType, id, name, code, type, defaultPoints,
        locationName, verticalMeters, active);
  }

  @override
  String toString() {
    return 'LiftDefinition(id: $id, name: $name, code: $code, type: $type, defaultPoints: $defaultPoints, locationName: $locationName, verticalMeters: $verticalMeters, active: $active)';
  }
}

/// @nodoc
abstract mixin class _$LiftDefinitionCopyWith<$Res>
    implements $LiftDefinitionCopyWith<$Res> {
  factory _$LiftDefinitionCopyWith(
          _LiftDefinition value, $Res Function(_LiftDefinition) _then) =
      __$LiftDefinitionCopyWithImpl;
  @override
  @useResult
  $Res call(
      {String id,
      String name,
      String? code,
      LiftType type,
      int defaultPoints,
      String locationName,
      int? verticalMeters,
      bool active});
}

/// @nodoc
class __$LiftDefinitionCopyWithImpl<$Res>
    implements _$LiftDefinitionCopyWith<$Res> {
  __$LiftDefinitionCopyWithImpl(this._self, this._then);

  final _LiftDefinition _self;
  final $Res Function(_LiftDefinition) _then;

  /// Create a copy of LiftDefinition
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? code = freezed,
    Object? type = null,
    Object? defaultPoints = null,
    Object? locationName = null,
    Object? verticalMeters = freezed,
    Object? active = null,
  }) {
    return _then(_LiftDefinition(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      name: null == name
          ? _self.name
          : name // ignore: cast_nullable_to_non_nullable
              as String,
      code: freezed == code
          ? _self.code
          : code // ignore: cast_nullable_to_non_nullable
              as String?,
      type: null == type
          ? _self.type
          : type // ignore: cast_nullable_to_non_nullable
              as LiftType,
      defaultPoints: null == defaultPoints
          ? _self.defaultPoints
          : defaultPoints // ignore: cast_nullable_to_non_nullable
              as int,
      locationName: null == locationName
          ? _self.locationName
          : locationName // ignore: cast_nullable_to_non_nullable
              as String,
      verticalMeters: freezed == verticalMeters
          ? _self.verticalMeters
          : verticalMeters // ignore: cast_nullable_to_non_nullable
              as int?,
      active: null == active
          ? _self.active
          : active // ignore: cast_nullable_to_non_nullable
              as bool,
    ));
  }
}

/// @nodoc
mixin _$CampPricingConfig {
  int get officialCardPointsAdult;
  double get officialCardPriceAdult;
  int get officialCardPointsChild;
  double get officialCardPriceChild;
  double get discountPercent;
  double get fixedPointPriceAdult;
  double get fixedPointPriceChild;

  /// Create a copy of CampPricingConfig
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $CampPricingConfigCopyWith<CampPricingConfig> get copyWith =>
      _$CampPricingConfigCopyWithImpl<CampPricingConfig>(
          this as CampPricingConfig, _$identity);

  /// Serializes this CampPricingConfig to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as CampPricingConfig;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is CampPricingConfig &&
            (identical(other.officialCardPointsAdult,
                    _this.officialCardPointsAdult) ||
                other.officialCardPointsAdult ==
                    _this.officialCardPointsAdult) &&
            (identical(other.officialCardPriceAdult,
                    _this.officialCardPriceAdult) ||
                other.officialCardPriceAdult == _this.officialCardPriceAdult) &&
            (identical(other.officialCardPointsChild,
                    _this.officialCardPointsChild) ||
                other.officialCardPointsChild ==
                    _this.officialCardPointsChild) &&
            (identical(other.officialCardPriceChild,
                    _this.officialCardPriceChild) ||
                other.officialCardPriceChild == _this.officialCardPriceChild) &&
            (identical(other.discountPercent, _this.discountPercent) ||
                other.discountPercent == _this.discountPercent) &&
            (identical(
                    other.fixedPointPriceAdult, _this.fixedPointPriceAdult) ||
                other.fixedPointPriceAdult == _this.fixedPointPriceAdult) &&
            (identical(
                    other.fixedPointPriceChild, _this.fixedPointPriceChild) ||
                other.fixedPointPriceChild == _this.fixedPointPriceChild));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as CampPricingConfig;
    return Object.hash(
        runtimeType,
        _this.officialCardPointsAdult,
        _this.officialCardPriceAdult,
        _this.officialCardPointsChild,
        _this.officialCardPriceChild,
        _this.discountPercent,
        _this.fixedPointPriceAdult,
        _this.fixedPointPriceChild);
  }

  @override
  String toString() {
    final _this = this as CampPricingConfig;
    return 'CampPricingConfig(officialCardPointsAdult: ${_this.officialCardPointsAdult}, officialCardPriceAdult: ${_this.officialCardPriceAdult}, officialCardPointsChild: ${_this.officialCardPointsChild}, officialCardPriceChild: ${_this.officialCardPriceChild}, discountPercent: ${_this.discountPercent}, fixedPointPriceAdult: ${_this.fixedPointPriceAdult}, fixedPointPriceChild: ${_this.fixedPointPriceChild})';
  }
}

/// @nodoc
abstract mixin class $CampPricingConfigCopyWith<$Res> {
  factory $CampPricingConfigCopyWith(
          CampPricingConfig value, $Res Function(CampPricingConfig) _then) =
      _$CampPricingConfigCopyWithImpl;
  @useResult
  $Res call(
      {int officialCardPointsAdult,
      double officialCardPriceAdult,
      int officialCardPointsChild,
      double officialCardPriceChild,
      double discountPercent,
      double fixedPointPriceAdult,
      double fixedPointPriceChild});
}

/// @nodoc
class _$CampPricingConfigCopyWithImpl<$Res>
    implements $CampPricingConfigCopyWith<$Res> {
  _$CampPricingConfigCopyWithImpl(this._self, this._then);

  final CampPricingConfig _self;
  final $Res Function(CampPricingConfig) _then;

  /// Create a copy of CampPricingConfig
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? officialCardPointsAdult = null,
    Object? officialCardPriceAdult = null,
    Object? officialCardPointsChild = null,
    Object? officialCardPriceChild = null,
    Object? discountPercent = null,
    Object? fixedPointPriceAdult = null,
    Object? fixedPointPriceChild = null,
  }) {
    return _then(CampPricingConfig(
      officialCardPointsAdult: null == officialCardPointsAdult
          ? _self.officialCardPointsAdult
          : officialCardPointsAdult // ignore: cast_nullable_to_non_nullable
              as int,
      officialCardPriceAdult: null == officialCardPriceAdult
          ? _self.officialCardPriceAdult
          : officialCardPriceAdult // ignore: cast_nullable_to_non_nullable
              as double,
      officialCardPointsChild: null == officialCardPointsChild
          ? _self.officialCardPointsChild
          : officialCardPointsChild // ignore: cast_nullable_to_non_nullable
              as int,
      officialCardPriceChild: null == officialCardPriceChild
          ? _self.officialCardPriceChild
          : officialCardPriceChild // ignore: cast_nullable_to_non_nullable
              as double,
      discountPercent: null == discountPercent
          ? _self.discountPercent
          : discountPercent // ignore: cast_nullable_to_non_nullable
              as double,
      fixedPointPriceAdult: null == fixedPointPriceAdult
          ? _self.fixedPointPriceAdult
          : fixedPointPriceAdult // ignore: cast_nullable_to_non_nullable
              as double,
      fixedPointPriceChild: null == fixedPointPriceChild
          ? _self.fixedPointPriceChild
          : fixedPointPriceChild // ignore: cast_nullable_to_non_nullable
              as double,
    ));
  }
}

/// Adds pattern-matching-related methods to [CampPricingConfig].
extension CampPricingConfigPatterns on CampPricingConfig {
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
    TResult Function(_CampPricingConfig value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _CampPricingConfig() when $default != null:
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
    TResult Function(_CampPricingConfig value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _CampPricingConfig():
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
    TResult? Function(_CampPricingConfig value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _CampPricingConfig() when $default != null:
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
            int officialCardPointsAdult,
            double officialCardPriceAdult,
            int officialCardPointsChild,
            double officialCardPriceChild,
            double discountPercent,
            double fixedPointPriceAdult,
            double fixedPointPriceChild)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _CampPricingConfig() when $default != null:
        return $default(
            _that.officialCardPointsAdult,
            _that.officialCardPriceAdult,
            _that.officialCardPointsChild,
            _that.officialCardPriceChild,
            _that.discountPercent,
            _that.fixedPointPriceAdult,
            _that.fixedPointPriceChild);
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
            int officialCardPointsAdult,
            double officialCardPriceAdult,
            int officialCardPointsChild,
            double officialCardPriceChild,
            double discountPercent,
            double fixedPointPriceAdult,
            double fixedPointPriceChild)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _CampPricingConfig():
        return $default(
            _that.officialCardPointsAdult,
            _that.officialCardPriceAdult,
            _that.officialCardPointsChild,
            _that.officialCardPriceChild,
            _that.discountPercent,
            _that.fixedPointPriceAdult,
            _that.fixedPointPriceChild);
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
            int officialCardPointsAdult,
            double officialCardPriceAdult,
            int officialCardPointsChild,
            double officialCardPriceChild,
            double discountPercent,
            double fixedPointPriceAdult,
            double fixedPointPriceChild)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _CampPricingConfig() when $default != null:
        return $default(
            _that.officialCardPointsAdult,
            _that.officialCardPriceAdult,
            _that.officialCardPointsChild,
            _that.officialCardPriceChild,
            _that.discountPercent,
            _that.fixedPointPriceAdult,
            _that.fixedPointPriceChild);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _CampPricingConfig implements CampPricingConfig {
  const _CampPricingConfig(
      {this.officialCardPointsAdult = 240,
      this.officialCardPriceAdult = 850,
      this.officialCardPointsChild = 240,
      this.officialCardPriceChild = 460,
      this.discountPercent = 20,
      this.fixedPointPriceAdult = 4.2,
      this.fixedPointPriceChild = 2.6});
  factory _CampPricingConfig.fromJson(Map<String, dynamic> json) =>
      _$CampPricingConfigFromJson(json);

  @override
  @JsonKey()
  final int officialCardPointsAdult;
  @override
  @JsonKey()
  final double officialCardPriceAdult;
  @override
  @JsonKey()
  final int officialCardPointsChild;
  @override
  @JsonKey()
  final double officialCardPriceChild;
  @override
  @JsonKey()
  final double discountPercent;
  @override
  @JsonKey()
  final double fixedPointPriceAdult;
  @override
  @JsonKey()
  final double fixedPointPriceChild;

  /// Create a copy of CampPricingConfig
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$CampPricingConfigCopyWith<_CampPricingConfig> get copyWith =>
      __$CampPricingConfigCopyWithImpl<_CampPricingConfig>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$CampPricingConfigToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _CampPricingConfig &&
            (identical(
                    other.officialCardPointsAdult, officialCardPointsAdult) ||
                other.officialCardPointsAdult == officialCardPointsAdult) &&
            (identical(other.officialCardPriceAdult, officialCardPriceAdult) ||
                other.officialCardPriceAdult == officialCardPriceAdult) &&
            (identical(
                    other.officialCardPointsChild, officialCardPointsChild) ||
                other.officialCardPointsChild == officialCardPointsChild) &&
            (identical(other.officialCardPriceChild, officialCardPriceChild) ||
                other.officialCardPriceChild == officialCardPriceChild) &&
            (identical(other.discountPercent, discountPercent) ||
                other.discountPercent == discountPercent) &&
            (identical(other.fixedPointPriceAdult, fixedPointPriceAdult) ||
                other.fixedPointPriceAdult == fixedPointPriceAdult) &&
            (identical(other.fixedPointPriceChild, fixedPointPriceChild) ||
                other.fixedPointPriceChild == fixedPointPriceChild));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
        runtimeType,
        officialCardPointsAdult,
        officialCardPriceAdult,
        officialCardPointsChild,
        officialCardPriceChild,
        discountPercent,
        fixedPointPriceAdult,
        fixedPointPriceChild);
  }

  @override
  String toString() {
    return 'CampPricingConfig(officialCardPointsAdult: $officialCardPointsAdult, officialCardPriceAdult: $officialCardPriceAdult, officialCardPointsChild: $officialCardPointsChild, officialCardPriceChild: $officialCardPriceChild, discountPercent: $discountPercent, fixedPointPriceAdult: $fixedPointPriceAdult, fixedPointPriceChild: $fixedPointPriceChild)';
  }
}

/// @nodoc
abstract mixin class _$CampPricingConfigCopyWith<$Res>
    implements $CampPricingConfigCopyWith<$Res> {
  factory _$CampPricingConfigCopyWith(
          _CampPricingConfig value, $Res Function(_CampPricingConfig) _then) =
      __$CampPricingConfigCopyWithImpl;
  @override
  @useResult
  $Res call(
      {int officialCardPointsAdult,
      double officialCardPriceAdult,
      int officialCardPointsChild,
      double officialCardPriceChild,
      double discountPercent,
      double fixedPointPriceAdult,
      double fixedPointPriceChild});
}

/// @nodoc
class __$CampPricingConfigCopyWithImpl<$Res>
    implements _$CampPricingConfigCopyWith<$Res> {
  __$CampPricingConfigCopyWithImpl(this._self, this._then);

  final _CampPricingConfig _self;
  final $Res Function(_CampPricingConfig) _then;

  /// Create a copy of CampPricingConfig
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? officialCardPointsAdult = null,
    Object? officialCardPriceAdult = null,
    Object? officialCardPointsChild = null,
    Object? officialCardPriceChild = null,
    Object? discountPercent = null,
    Object? fixedPointPriceAdult = null,
    Object? fixedPointPriceChild = null,
  }) {
    return _then(_CampPricingConfig(
      officialCardPointsAdult: null == officialCardPointsAdult
          ? _self.officialCardPointsAdult
          : officialCardPointsAdult // ignore: cast_nullable_to_non_nullable
              as int,
      officialCardPriceAdult: null == officialCardPriceAdult
          ? _self.officialCardPriceAdult
          : officialCardPriceAdult // ignore: cast_nullable_to_non_nullable
              as double,
      officialCardPointsChild: null == officialCardPointsChild
          ? _self.officialCardPointsChild
          : officialCardPointsChild // ignore: cast_nullable_to_non_nullable
              as int,
      officialCardPriceChild: null == officialCardPriceChild
          ? _self.officialCardPriceChild
          : officialCardPriceChild // ignore: cast_nullable_to_non_nullable
              as double,
      discountPercent: null == discountPercent
          ? _self.discountPercent
          : discountPercent // ignore: cast_nullable_to_non_nullable
              as double,
      fixedPointPriceAdult: null == fixedPointPriceAdult
          ? _self.fixedPointPriceAdult
          : fixedPointPriceAdult // ignore: cast_nullable_to_non_nullable
              as double,
      fixedPointPriceChild: null == fixedPointPriceChild
          ? _self.fixedPointPriceChild
          : fixedPointPriceChild // ignore: cast_nullable_to_non_nullable
              as double,
    ));
  }
}

/// @nodoc
mixin _$Camp {
  String get id;
  String get name;
  String get campCode;
  String get joinCode;
  CampType get campType;
  PricingCategory get pricingCategory;
  String get locationMode;
  List<String> get skiDays;
  CampStatus get status;
  CampPricingConfig get pricing;
  List<LiftDefinition> get lifts;
  List<String> get instructorIds;

  /// Create a copy of Camp
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $CampCopyWith<Camp> get copyWith =>
      _$CampCopyWithImpl<Camp>(this as Camp, _$identity);

  /// Serializes this Camp to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as Camp;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is Camp &&
            (identical(other.id, _this.id) || other.id == _this.id) &&
            (identical(other.name, _this.name) || other.name == _this.name) &&
            (identical(other.campCode, _this.campCode) ||
                other.campCode == _this.campCode) &&
            (identical(other.joinCode, _this.joinCode) ||
                other.joinCode == _this.joinCode) &&
            (identical(other.campType, _this.campType) ||
                other.campType == _this.campType) &&
            (identical(other.pricingCategory, _this.pricingCategory) ||
                other.pricingCategory == _this.pricingCategory) &&
            (identical(other.locationMode, _this.locationMode) ||
                other.locationMode == _this.locationMode) &&
            const DeepCollectionEquality()
                .equals(other.skiDays, _this.skiDays) &&
            (identical(other.status, _this.status) ||
                other.status == _this.status) &&
            (identical(other.pricing, _this.pricing) ||
                other.pricing == _this.pricing) &&
            const DeepCollectionEquality().equals(other.lifts, _this.lifts) &&
            const DeepCollectionEquality()
                .equals(other.instructorIds, _this.instructorIds));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as Camp;
    return Object.hash(
        runtimeType,
        _this.id,
        _this.name,
        _this.campCode,
        _this.joinCode,
        _this.campType,
        _this.pricingCategory,
        _this.locationMode,
        const DeepCollectionEquality().hash(_this.skiDays),
        _this.status,
        _this.pricing,
        const DeepCollectionEquality().hash(_this.lifts),
        const DeepCollectionEquality().hash(_this.instructorIds));
  }

  @override
  String toString() {
    final _this = this as Camp;
    return 'Camp(id: ${_this.id}, name: ${_this.name}, campCode: ${_this.campCode}, joinCode: ${_this.joinCode}, campType: ${_this.campType}, pricingCategory: ${_this.pricingCategory}, locationMode: ${_this.locationMode}, skiDays: ${_this.skiDays}, status: ${_this.status}, pricing: ${_this.pricing}, lifts: ${_this.lifts}, instructorIds: ${_this.instructorIds})';
  }
}

/// @nodoc
abstract mixin class $CampCopyWith<$Res> {
  factory $CampCopyWith(Camp value, $Res Function(Camp) _then) =
      _$CampCopyWithImpl;
  @useResult
  $Res call(
      {String id,
      String name,
      String campCode,
      String joinCode,
      CampType campType,
      PricingCategory pricingCategory,
      String locationMode,
      List<String> skiDays,
      CampStatus status,
      CampPricingConfig pricing,
      List<LiftDefinition> lifts,
      List<String> instructorIds});

  $CampPricingConfigCopyWith<$Res> get pricing;
}

/// @nodoc
class _$CampCopyWithImpl<$Res> implements $CampCopyWith<$Res> {
  _$CampCopyWithImpl(this._self, this._then);

  final Camp _self;
  final $Res Function(Camp) _then;

  /// Create a copy of Camp
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? campCode = null,
    Object? joinCode = null,
    Object? campType = null,
    Object? pricingCategory = null,
    Object? locationMode = null,
    Object? skiDays = null,
    Object? status = null,
    Object? pricing = null,
    Object? lifts = null,
    Object? instructorIds = null,
  }) {
    return _then(Camp(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      name: null == name
          ? _self.name
          : name // ignore: cast_nullable_to_non_nullable
              as String,
      campCode: null == campCode
          ? _self.campCode
          : campCode // ignore: cast_nullable_to_non_nullable
              as String,
      joinCode: null == joinCode
          ? _self.joinCode
          : joinCode // ignore: cast_nullable_to_non_nullable
              as String,
      campType: null == campType
          ? _self.campType
          : campType // ignore: cast_nullable_to_non_nullable
              as CampType,
      pricingCategory: null == pricingCategory
          ? _self.pricingCategory
          : pricingCategory // ignore: cast_nullable_to_non_nullable
              as PricingCategory,
      locationMode: null == locationMode
          ? _self.locationMode
          : locationMode // ignore: cast_nullable_to_non_nullable
              as String,
      skiDays: null == skiDays
          ? _self.skiDays
          : skiDays // ignore: cast_nullable_to_non_nullable
              as List<String>,
      status: null == status
          ? _self.status
          : status // ignore: cast_nullable_to_non_nullable
              as CampStatus,
      pricing: null == pricing
          ? _self.pricing
          : pricing // ignore: cast_nullable_to_non_nullable
              as CampPricingConfig,
      lifts: null == lifts
          ? _self.lifts
          : lifts // ignore: cast_nullable_to_non_nullable
              as List<LiftDefinition>,
      instructorIds: null == instructorIds
          ? _self.instructorIds
          : instructorIds // ignore: cast_nullable_to_non_nullable
              as List<String>,
    ));
  }

  /// Create a copy of Camp
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $CampPricingConfigCopyWith<$Res> get pricing {
    return $CampPricingConfigCopyWith<$Res>(_self.pricing, (value) {
      return _then(_self.copyWith(pricing: value));
    });
  }
}

/// Adds pattern-matching-related methods to [Camp].
extension CampPatterns on Camp {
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
    TResult Function(_Camp value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _Camp() when $default != null:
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
    TResult Function(_Camp value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _Camp():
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
    TResult? Function(_Camp value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _Camp() when $default != null:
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
            String name,
            String campCode,
            String joinCode,
            CampType campType,
            PricingCategory pricingCategory,
            String locationMode,
            List<String> skiDays,
            CampStatus status,
            CampPricingConfig pricing,
            List<LiftDefinition> lifts,
            List<String> instructorIds)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _Camp() when $default != null:
        return $default(
            _that.id,
            _that.name,
            _that.campCode,
            _that.joinCode,
            _that.campType,
            _that.pricingCategory,
            _that.locationMode,
            _that.skiDays,
            _that.status,
            _that.pricing,
            _that.lifts,
            _that.instructorIds);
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
            String name,
            String campCode,
            String joinCode,
            CampType campType,
            PricingCategory pricingCategory,
            String locationMode,
            List<String> skiDays,
            CampStatus status,
            CampPricingConfig pricing,
            List<LiftDefinition> lifts,
            List<String> instructorIds)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _Camp():
        return $default(
            _that.id,
            _that.name,
            _that.campCode,
            _that.joinCode,
            _that.campType,
            _that.pricingCategory,
            _that.locationMode,
            _that.skiDays,
            _that.status,
            _that.pricing,
            _that.lifts,
            _that.instructorIds);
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
            String name,
            String campCode,
            String joinCode,
            CampType campType,
            PricingCategory pricingCategory,
            String locationMode,
            List<String> skiDays,
            CampStatus status,
            CampPricingConfig pricing,
            List<LiftDefinition> lifts,
            List<String> instructorIds)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _Camp() when $default != null:
        return $default(
            _that.id,
            _that.name,
            _that.campCode,
            _that.joinCode,
            _that.campType,
            _that.pricingCategory,
            _that.locationMode,
            _that.skiDays,
            _that.status,
            _that.pricing,
            _that.lifts,
            _that.instructorIds);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _Camp extends Camp {
  const _Camp(
      {required this.id,
      required this.name,
      required this.campCode,
      required this.joinCode,
      required this.campType,
      this.pricingCategory = PricingCategory.adult,
      this.locationMode = 'poiana_brasov',
      List<String> skiDays = const <String>[],
      this.status = CampStatus.active,
      this.pricing = const CampPricingConfig(),
      List<LiftDefinition> lifts = const <LiftDefinition>[],
      List<String> instructorIds = const <String>[]})
      : _skiDays = skiDays,
        _lifts = lifts,
        _instructorIds = instructorIds,
        super._();
  factory _Camp.fromJson(Map<String, dynamic> json) => _$CampFromJson(json);

  @override
  final String id;
  @override
  final String name;
  @override
  final String campCode;
  @override
  final String joinCode;
  @override
  final CampType campType;
  @override
  @JsonKey()
  final PricingCategory pricingCategory;
  @override
  @JsonKey()
  final String locationMode;
  final List<String> _skiDays;
  @override
  @JsonKey()
  List<String> get skiDays {
    if (_skiDays is EqualUnmodifiableListView) return _skiDays;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_skiDays);
  }

  @override
  @JsonKey()
  final CampStatus status;
  @override
  @JsonKey()
  final CampPricingConfig pricing;
  final List<LiftDefinition> _lifts;
  @override
  @JsonKey()
  List<LiftDefinition> get lifts {
    if (_lifts is EqualUnmodifiableListView) return _lifts;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_lifts);
  }

  final List<String> _instructorIds;
  @override
  @JsonKey()
  List<String> get instructorIds {
    if (_instructorIds is EqualUnmodifiableListView) return _instructorIds;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_instructorIds);
  }

  /// Create a copy of Camp
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$CampCopyWith<_Camp> get copyWith =>
      __$CampCopyWithImpl<_Camp>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$CampToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _Camp &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.campCode, campCode) ||
                other.campCode == campCode) &&
            (identical(other.joinCode, joinCode) ||
                other.joinCode == joinCode) &&
            (identical(other.campType, campType) ||
                other.campType == campType) &&
            (identical(other.pricingCategory, pricingCategory) ||
                other.pricingCategory == pricingCategory) &&
            (identical(other.locationMode, locationMode) ||
                other.locationMode == locationMode) &&
            const DeepCollectionEquality().equals(other.skiDays, _skiDays) &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.pricing, pricing) || other.pricing == pricing) &&
            const DeepCollectionEquality().equals(other.lifts, _lifts) &&
            const DeepCollectionEquality()
                .equals(other.instructorIds, _instructorIds));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
        runtimeType,
        id,
        name,
        campCode,
        joinCode,
        campType,
        pricingCategory,
        locationMode,
        const DeepCollectionEquality().hash(_skiDays),
        status,
        pricing,
        const DeepCollectionEquality().hash(_lifts),
        const DeepCollectionEquality().hash(_instructorIds));
  }

  @override
  String toString() {
    return 'Camp(id: $id, name: $name, campCode: $campCode, joinCode: $joinCode, campType: $campType, pricingCategory: $pricingCategory, locationMode: $locationMode, skiDays: $skiDays, status: $status, pricing: $pricing, lifts: $lifts, instructorIds: $instructorIds)';
  }
}

/// @nodoc
abstract mixin class _$CampCopyWith<$Res> implements $CampCopyWith<$Res> {
  factory _$CampCopyWith(_Camp value, $Res Function(_Camp) _then) =
      __$CampCopyWithImpl;
  @override
  @useResult
  $Res call(
      {String id,
      String name,
      String campCode,
      String joinCode,
      CampType campType,
      PricingCategory pricingCategory,
      String locationMode,
      List<String> skiDays,
      CampStatus status,
      CampPricingConfig pricing,
      List<LiftDefinition> lifts,
      List<String> instructorIds});

  @override
  $CampPricingConfigCopyWith<$Res> get pricing;
}

/// @nodoc
class __$CampCopyWithImpl<$Res> implements _$CampCopyWith<$Res> {
  __$CampCopyWithImpl(this._self, this._then);

  final _Camp _self;
  final $Res Function(_Camp) _then;

  /// Create a copy of Camp
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? campCode = null,
    Object? joinCode = null,
    Object? campType = null,
    Object? pricingCategory = null,
    Object? locationMode = null,
    Object? skiDays = null,
    Object? status = null,
    Object? pricing = null,
    Object? lifts = null,
    Object? instructorIds = null,
  }) {
    return _then(_Camp(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      name: null == name
          ? _self.name
          : name // ignore: cast_nullable_to_non_nullable
              as String,
      campCode: null == campCode
          ? _self.campCode
          : campCode // ignore: cast_nullable_to_non_nullable
              as String,
      joinCode: null == joinCode
          ? _self.joinCode
          : joinCode // ignore: cast_nullable_to_non_nullable
              as String,
      campType: null == campType
          ? _self.campType
          : campType // ignore: cast_nullable_to_non_nullable
              as CampType,
      pricingCategory: null == pricingCategory
          ? _self.pricingCategory
          : pricingCategory // ignore: cast_nullable_to_non_nullable
              as PricingCategory,
      locationMode: null == locationMode
          ? _self.locationMode
          : locationMode // ignore: cast_nullable_to_non_nullable
              as String,
      skiDays: null == skiDays
          ? _self._skiDays
          : skiDays // ignore: cast_nullable_to_non_nullable
              as List<String>,
      status: null == status
          ? _self.status
          : status // ignore: cast_nullable_to_non_nullable
              as CampStatus,
      pricing: null == pricing
          ? _self.pricing
          : pricing // ignore: cast_nullable_to_non_nullable
              as CampPricingConfig,
      lifts: null == lifts
          ? _self._lifts
          : lifts // ignore: cast_nullable_to_non_nullable
              as List<LiftDefinition>,
      instructorIds: null == instructorIds
          ? _self._instructorIds
          : instructorIds // ignore: cast_nullable_to_non_nullable
              as List<String>,
    ));
  }

  /// Create a copy of Camp
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $CampPricingConfigCopyWith<$Res> get pricing {
    return $CampPricingConfigCopyWith<$Res>(_self.pricing, (value) {
      return _then(_self.copyWith(pricing: value));
    });
  }
}

/// @nodoc
mixin _$Participant {
  String get id;
  int get sortOrder;
  String get firstName;
  String get lastName;
  String? get phone;
  String? get email;
  PricingCategory? get pricingCategoryOverride;
  String? get currentGroupId;
  String? get currentGroupName;
  bool get isInstructor;
  String? get linkedUserId;
  double get deposit;
  String get settlementStatus;
  String? get comment;

  /// Create a copy of Participant
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ParticipantCopyWith<Participant> get copyWith =>
      _$ParticipantCopyWithImpl<Participant>(this as Participant, _$identity);

  /// Serializes this Participant to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as Participant;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is Participant &&
            (identical(other.id, _this.id) || other.id == _this.id) &&
            (identical(other.sortOrder, _this.sortOrder) ||
                other.sortOrder == _this.sortOrder) &&
            (identical(other.firstName, _this.firstName) ||
                other.firstName == _this.firstName) &&
            (identical(other.lastName, _this.lastName) ||
                other.lastName == _this.lastName) &&
            (identical(other.phone, _this.phone) ||
                other.phone == _this.phone) &&
            (identical(other.email, _this.email) ||
                other.email == _this.email) &&
            (identical(other.pricingCategoryOverride,
                    _this.pricingCategoryOverride) ||
                other.pricingCategoryOverride ==
                    _this.pricingCategoryOverride) &&
            (identical(other.currentGroupId, _this.currentGroupId) ||
                other.currentGroupId == _this.currentGroupId) &&
            (identical(other.currentGroupName, _this.currentGroupName) ||
                other.currentGroupName == _this.currentGroupName) &&
            (identical(other.isInstructor, _this.isInstructor) ||
                other.isInstructor == _this.isInstructor) &&
            (identical(other.linkedUserId, _this.linkedUserId) ||
                other.linkedUserId == _this.linkedUserId) &&
            (identical(other.deposit, _this.deposit) ||
                other.deposit == _this.deposit) &&
            (identical(other.settlementStatus, _this.settlementStatus) ||
                other.settlementStatus == _this.settlementStatus) &&
            (identical(other.comment, _this.comment) ||
                other.comment == _this.comment));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as Participant;
    return Object.hash(
        runtimeType,
        _this.id,
        _this.sortOrder,
        _this.firstName,
        _this.lastName,
        _this.phone,
        _this.email,
        _this.pricingCategoryOverride,
        _this.currentGroupId,
        _this.currentGroupName,
        _this.isInstructor,
        _this.linkedUserId,
        _this.deposit,
        _this.settlementStatus,
        _this.comment);
  }

  @override
  String toString() {
    final _this = this as Participant;
    return 'Participant(id: ${_this.id}, sortOrder: ${_this.sortOrder}, firstName: ${_this.firstName}, lastName: ${_this.lastName}, phone: ${_this.phone}, email: ${_this.email}, pricingCategoryOverride: ${_this.pricingCategoryOverride}, currentGroupId: ${_this.currentGroupId}, currentGroupName: ${_this.currentGroupName}, isInstructor: ${_this.isInstructor}, linkedUserId: ${_this.linkedUserId}, deposit: ${_this.deposit}, settlementStatus: ${_this.settlementStatus}, comment: ${_this.comment})';
  }
}

/// @nodoc
abstract mixin class $ParticipantCopyWith<$Res> {
  factory $ParticipantCopyWith(
          Participant value, $Res Function(Participant) _then) =
      _$ParticipantCopyWithImpl;
  @useResult
  $Res call(
      {String id,
      int sortOrder,
      String firstName,
      String lastName,
      String? phone,
      String? email,
      PricingCategory? pricingCategoryOverride,
      String? currentGroupId,
      String? currentGroupName,
      bool isInstructor,
      String? linkedUserId,
      double deposit,
      String settlementStatus,
      String? comment});
}

/// @nodoc
class _$ParticipantCopyWithImpl<$Res> implements $ParticipantCopyWith<$Res> {
  _$ParticipantCopyWithImpl(this._self, this._then);

  final Participant _self;
  final $Res Function(Participant) _then;

  /// Create a copy of Participant
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? sortOrder = null,
    Object? firstName = null,
    Object? lastName = null,
    Object? phone = freezed,
    Object? email = freezed,
    Object? pricingCategoryOverride = freezed,
    Object? currentGroupId = freezed,
    Object? currentGroupName = freezed,
    Object? isInstructor = null,
    Object? linkedUserId = freezed,
    Object? deposit = null,
    Object? settlementStatus = null,
    Object? comment = freezed,
  }) {
    return _then(Participant(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      sortOrder: null == sortOrder
          ? _self.sortOrder
          : sortOrder // ignore: cast_nullable_to_non_nullable
              as int,
      firstName: null == firstName
          ? _self.firstName
          : firstName // ignore: cast_nullable_to_non_nullable
              as String,
      lastName: null == lastName
          ? _self.lastName
          : lastName // ignore: cast_nullable_to_non_nullable
              as String,
      phone: freezed == phone
          ? _self.phone
          : phone // ignore: cast_nullable_to_non_nullable
              as String?,
      email: freezed == email
          ? _self.email
          : email // ignore: cast_nullable_to_non_nullable
              as String?,
      pricingCategoryOverride: freezed == pricingCategoryOverride
          ? _self.pricingCategoryOverride
          : pricingCategoryOverride // ignore: cast_nullable_to_non_nullable
              as PricingCategory?,
      currentGroupId: freezed == currentGroupId
          ? _self.currentGroupId
          : currentGroupId // ignore: cast_nullable_to_non_nullable
              as String?,
      currentGroupName: freezed == currentGroupName
          ? _self.currentGroupName
          : currentGroupName // ignore: cast_nullable_to_non_nullable
              as String?,
      isInstructor: null == isInstructor
          ? _self.isInstructor
          : isInstructor // ignore: cast_nullable_to_non_nullable
              as bool,
      linkedUserId: freezed == linkedUserId
          ? _self.linkedUserId
          : linkedUserId // ignore: cast_nullable_to_non_nullable
              as String?,
      deposit: null == deposit
          ? _self.deposit
          : deposit // ignore: cast_nullable_to_non_nullable
              as double,
      settlementStatus: null == settlementStatus
          ? _self.settlementStatus
          : settlementStatus // ignore: cast_nullable_to_non_nullable
              as String,
      comment: freezed == comment
          ? _self.comment
          : comment // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }
}

/// Adds pattern-matching-related methods to [Participant].
extension ParticipantPatterns on Participant {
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
    TResult Function(_Participant value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _Participant() when $default != null:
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
    TResult Function(_Participant value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _Participant():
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
    TResult? Function(_Participant value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _Participant() when $default != null:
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
            int sortOrder,
            String firstName,
            String lastName,
            String? phone,
            String? email,
            PricingCategory? pricingCategoryOverride,
            String? currentGroupId,
            String? currentGroupName,
            bool isInstructor,
            String? linkedUserId,
            double deposit,
            String settlementStatus,
            String? comment)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _Participant() when $default != null:
        return $default(
            _that.id,
            _that.sortOrder,
            _that.firstName,
            _that.lastName,
            _that.phone,
            _that.email,
            _that.pricingCategoryOverride,
            _that.currentGroupId,
            _that.currentGroupName,
            _that.isInstructor,
            _that.linkedUserId,
            _that.deposit,
            _that.settlementStatus,
            _that.comment);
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
            int sortOrder,
            String firstName,
            String lastName,
            String? phone,
            String? email,
            PricingCategory? pricingCategoryOverride,
            String? currentGroupId,
            String? currentGroupName,
            bool isInstructor,
            String? linkedUserId,
            double deposit,
            String settlementStatus,
            String? comment)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _Participant():
        return $default(
            _that.id,
            _that.sortOrder,
            _that.firstName,
            _that.lastName,
            _that.phone,
            _that.email,
            _that.pricingCategoryOverride,
            _that.currentGroupId,
            _that.currentGroupName,
            _that.isInstructor,
            _that.linkedUserId,
            _that.deposit,
            _that.settlementStatus,
            _that.comment);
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
            int sortOrder,
            String firstName,
            String lastName,
            String? phone,
            String? email,
            PricingCategory? pricingCategoryOverride,
            String? currentGroupId,
            String? currentGroupName,
            bool isInstructor,
            String? linkedUserId,
            double deposit,
            String settlementStatus,
            String? comment)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _Participant() when $default != null:
        return $default(
            _that.id,
            _that.sortOrder,
            _that.firstName,
            _that.lastName,
            _that.phone,
            _that.email,
            _that.pricingCategoryOverride,
            _that.currentGroupId,
            _that.currentGroupName,
            _that.isInstructor,
            _that.linkedUserId,
            _that.deposit,
            _that.settlementStatus,
            _that.comment);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _Participant extends Participant {
  const _Participant(
      {required this.id,
      this.sortOrder = 0,
      required this.firstName,
      required this.lastName,
      this.phone,
      this.email,
      this.pricingCategoryOverride,
      this.currentGroupId,
      this.currentGroupName,
      this.isInstructor = false,
      this.linkedUserId,
      this.deposit = 0,
      this.settlementStatus = 'unsettled',
      this.comment})
      : super._();
  factory _Participant.fromJson(Map<String, dynamic> json) =>
      _$ParticipantFromJson(json);

  @override
  final String id;
  @override
  @JsonKey()
  final int sortOrder;
  @override
  final String firstName;
  @override
  final String lastName;
  @override
  final String? phone;
  @override
  final String? email;
  @override
  final PricingCategory? pricingCategoryOverride;
  @override
  final String? currentGroupId;
  @override
  final String? currentGroupName;
  @override
  @JsonKey()
  final bool isInstructor;
  @override
  final String? linkedUserId;
  @override
  @JsonKey()
  final double deposit;
  @override
  @JsonKey()
  final String settlementStatus;
  @override
  final String? comment;

  /// Create a copy of Participant
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$ParticipantCopyWith<_Participant> get copyWith =>
      __$ParticipantCopyWithImpl<_Participant>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$ParticipantToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _Participant &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.sortOrder, sortOrder) ||
                other.sortOrder == sortOrder) &&
            (identical(other.firstName, firstName) ||
                other.firstName == firstName) &&
            (identical(other.lastName, lastName) ||
                other.lastName == lastName) &&
            (identical(other.phone, phone) || other.phone == phone) &&
            (identical(other.email, email) || other.email == email) &&
            (identical(
                    other.pricingCategoryOverride, pricingCategoryOverride) ||
                other.pricingCategoryOverride == pricingCategoryOverride) &&
            (identical(other.currentGroupId, currentGroupId) ||
                other.currentGroupId == currentGroupId) &&
            (identical(other.currentGroupName, currentGroupName) ||
                other.currentGroupName == currentGroupName) &&
            (identical(other.isInstructor, isInstructor) ||
                other.isInstructor == isInstructor) &&
            (identical(other.linkedUserId, linkedUserId) ||
                other.linkedUserId == linkedUserId) &&
            (identical(other.deposit, deposit) || other.deposit == deposit) &&
            (identical(other.settlementStatus, settlementStatus) ||
                other.settlementStatus == settlementStatus) &&
            (identical(other.comment, comment) || other.comment == comment));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
        runtimeType,
        id,
        sortOrder,
        firstName,
        lastName,
        phone,
        email,
        pricingCategoryOverride,
        currentGroupId,
        currentGroupName,
        isInstructor,
        linkedUserId,
        deposit,
        settlementStatus,
        comment);
  }

  @override
  String toString() {
    return 'Participant(id: $id, sortOrder: $sortOrder, firstName: $firstName, lastName: $lastName, phone: $phone, email: $email, pricingCategoryOverride: $pricingCategoryOverride, currentGroupId: $currentGroupId, currentGroupName: $currentGroupName, isInstructor: $isInstructor, linkedUserId: $linkedUserId, deposit: $deposit, settlementStatus: $settlementStatus, comment: $comment)';
  }
}

/// @nodoc
abstract mixin class _$ParticipantCopyWith<$Res>
    implements $ParticipantCopyWith<$Res> {
  factory _$ParticipantCopyWith(
          _Participant value, $Res Function(_Participant) _then) =
      __$ParticipantCopyWithImpl;
  @override
  @useResult
  $Res call(
      {String id,
      int sortOrder,
      String firstName,
      String lastName,
      String? phone,
      String? email,
      PricingCategory? pricingCategoryOverride,
      String? currentGroupId,
      String? currentGroupName,
      bool isInstructor,
      String? linkedUserId,
      double deposit,
      String settlementStatus,
      String? comment});
}

/// @nodoc
class __$ParticipantCopyWithImpl<$Res> implements _$ParticipantCopyWith<$Res> {
  __$ParticipantCopyWithImpl(this._self, this._then);

  final _Participant _self;
  final $Res Function(_Participant) _then;

  /// Create a copy of Participant
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? sortOrder = null,
    Object? firstName = null,
    Object? lastName = null,
    Object? phone = freezed,
    Object? email = freezed,
    Object? pricingCategoryOverride = freezed,
    Object? currentGroupId = freezed,
    Object? currentGroupName = freezed,
    Object? isInstructor = null,
    Object? linkedUserId = freezed,
    Object? deposit = null,
    Object? settlementStatus = null,
    Object? comment = freezed,
  }) {
    return _then(_Participant(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      sortOrder: null == sortOrder
          ? _self.sortOrder
          : sortOrder // ignore: cast_nullable_to_non_nullable
              as int,
      firstName: null == firstName
          ? _self.firstName
          : firstName // ignore: cast_nullable_to_non_nullable
              as String,
      lastName: null == lastName
          ? _self.lastName
          : lastName // ignore: cast_nullable_to_non_nullable
              as String,
      phone: freezed == phone
          ? _self.phone
          : phone // ignore: cast_nullable_to_non_nullable
              as String?,
      email: freezed == email
          ? _self.email
          : email // ignore: cast_nullable_to_non_nullable
              as String?,
      pricingCategoryOverride: freezed == pricingCategoryOverride
          ? _self.pricingCategoryOverride
          : pricingCategoryOverride // ignore: cast_nullable_to_non_nullable
              as PricingCategory?,
      currentGroupId: freezed == currentGroupId
          ? _self.currentGroupId
          : currentGroupId // ignore: cast_nullable_to_non_nullable
              as String?,
      currentGroupName: freezed == currentGroupName
          ? _self.currentGroupName
          : currentGroupName // ignore: cast_nullable_to_non_nullable
              as String?,
      isInstructor: null == isInstructor
          ? _self.isInstructor
          : isInstructor // ignore: cast_nullable_to_non_nullable
              as bool,
      linkedUserId: freezed == linkedUserId
          ? _self.linkedUserId
          : linkedUserId // ignore: cast_nullable_to_non_nullable
              as String?,
      deposit: null == deposit
          ? _self.deposit
          : deposit // ignore: cast_nullable_to_non_nullable
              as double,
      settlementStatus: null == settlementStatus
          ? _self.settlementStatus
          : settlementStatus // ignore: cast_nullable_to_non_nullable
              as String,
      comment: freezed == comment
          ? _self.comment
          : comment // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }
}

/// @nodoc
mixin _$SkiGroup {
  String get id;
  String get name;
  String get instructorUid;
  String get instructorName;
  String? get discipline;
  String? get colorHex;
  String get createdAt;

  /// Create a copy of SkiGroup
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $SkiGroupCopyWith<SkiGroup> get copyWith =>
      _$SkiGroupCopyWithImpl<SkiGroup>(this as SkiGroup, _$identity);

  /// Serializes this SkiGroup to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as SkiGroup;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is SkiGroup &&
            (identical(other.id, _this.id) || other.id == _this.id) &&
            (identical(other.name, _this.name) || other.name == _this.name) &&
            (identical(other.instructorUid, _this.instructorUid) ||
                other.instructorUid == _this.instructorUid) &&
            (identical(other.instructorName, _this.instructorName) ||
                other.instructorName == _this.instructorName) &&
            (identical(other.discipline, _this.discipline) ||
                other.discipline == _this.discipline) &&
            (identical(other.colorHex, _this.colorHex) ||
                other.colorHex == _this.colorHex) &&
            (identical(other.createdAt, _this.createdAt) ||
                other.createdAt == _this.createdAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as SkiGroup;
    return Object.hash(
        runtimeType,
        _this.id,
        _this.name,
        _this.instructorUid,
        _this.instructorName,
        _this.discipline,
        _this.colorHex,
        _this.createdAt);
  }

  @override
  String toString() {
    final _this = this as SkiGroup;
    return 'SkiGroup(id: ${_this.id}, name: ${_this.name}, instructorUid: ${_this.instructorUid}, instructorName: ${_this.instructorName}, discipline: ${_this.discipline}, colorHex: ${_this.colorHex}, createdAt: ${_this.createdAt})';
  }
}

/// @nodoc
abstract mixin class $SkiGroupCopyWith<$Res> {
  factory $SkiGroupCopyWith(SkiGroup value, $Res Function(SkiGroup) _then) =
      _$SkiGroupCopyWithImpl;
  @useResult
  $Res call(
      {String id,
      String name,
      String instructorUid,
      String instructorName,
      String? discipline,
      String? colorHex,
      String createdAt});
}

/// @nodoc
class _$SkiGroupCopyWithImpl<$Res> implements $SkiGroupCopyWith<$Res> {
  _$SkiGroupCopyWithImpl(this._self, this._then);

  final SkiGroup _self;
  final $Res Function(SkiGroup) _then;

  /// Create a copy of SkiGroup
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? instructorUid = null,
    Object? instructorName = null,
    Object? discipline = freezed,
    Object? colorHex = freezed,
    Object? createdAt = null,
  }) {
    return _then(SkiGroup(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      name: null == name
          ? _self.name
          : name // ignore: cast_nullable_to_non_nullable
              as String,
      instructorUid: null == instructorUid
          ? _self.instructorUid
          : instructorUid // ignore: cast_nullable_to_non_nullable
              as String,
      instructorName: null == instructorName
          ? _self.instructorName
          : instructorName // ignore: cast_nullable_to_non_nullable
              as String,
      discipline: freezed == discipline
          ? _self.discipline
          : discipline // ignore: cast_nullable_to_non_nullable
              as String?,
      colorHex: freezed == colorHex
          ? _self.colorHex
          : colorHex // ignore: cast_nullable_to_non_nullable
              as String?,
      createdAt: null == createdAt
          ? _self.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as String,
    ));
  }
}

/// Adds pattern-matching-related methods to [SkiGroup].
extension SkiGroupPatterns on SkiGroup {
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
    TResult Function(_SkiGroup value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _SkiGroup() when $default != null:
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
    TResult Function(_SkiGroup value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _SkiGroup():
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
    TResult? Function(_SkiGroup value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _SkiGroup() when $default != null:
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
            String name,
            String instructorUid,
            String instructorName,
            String? discipline,
            String? colorHex,
            String createdAt)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _SkiGroup() when $default != null:
        return $default(
            _that.id,
            _that.name,
            _that.instructorUid,
            _that.instructorName,
            _that.discipline,
            _that.colorHex,
            _that.createdAt);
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
            String name,
            String instructorUid,
            String instructorName,
            String? discipline,
            String? colorHex,
            String createdAt)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _SkiGroup():
        return $default(
            _that.id,
            _that.name,
            _that.instructorUid,
            _that.instructorName,
            _that.discipline,
            _that.colorHex,
            _that.createdAt);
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
            String name,
            String instructorUid,
            String instructorName,
            String? discipline,
            String? colorHex,
            String createdAt)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _SkiGroup() when $default != null:
        return $default(
            _that.id,
            _that.name,
            _that.instructorUid,
            _that.instructorName,
            _that.discipline,
            _that.colorHex,
            _that.createdAt);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _SkiGroup implements SkiGroup {
  const _SkiGroup(
      {required this.id,
      required this.name,
      required this.instructorUid,
      required this.instructorName,
      this.discipline,
      this.colorHex,
      required this.createdAt});
  factory _SkiGroup.fromJson(Map<String, dynamic> json) =>
      _$SkiGroupFromJson(json);

  @override
  final String id;
  @override
  final String name;
  @override
  final String instructorUid;
  @override
  final String instructorName;
  @override
  final String? discipline;
  @override
  final String? colorHex;
  @override
  final String createdAt;

  /// Create a copy of SkiGroup
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$SkiGroupCopyWith<_SkiGroup> get copyWith =>
      __$SkiGroupCopyWithImpl<_SkiGroup>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$SkiGroupToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _SkiGroup &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.instructorUid, instructorUid) ||
                other.instructorUid == instructorUid) &&
            (identical(other.instructorName, instructorName) ||
                other.instructorName == instructorName) &&
            (identical(other.discipline, discipline) ||
                other.discipline == discipline) &&
            (identical(other.colorHex, colorHex) ||
                other.colorHex == colorHex) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(runtimeType, id, name, instructorUid, instructorName,
        discipline, colorHex, createdAt);
  }

  @override
  String toString() {
    return 'SkiGroup(id: $id, name: $name, instructorUid: $instructorUid, instructorName: $instructorName, discipline: $discipline, colorHex: $colorHex, createdAt: $createdAt)';
  }
}

/// @nodoc
abstract mixin class _$SkiGroupCopyWith<$Res>
    implements $SkiGroupCopyWith<$Res> {
  factory _$SkiGroupCopyWith(_SkiGroup value, $Res Function(_SkiGroup) _then) =
      __$SkiGroupCopyWithImpl;
  @override
  @useResult
  $Res call(
      {String id,
      String name,
      String instructorUid,
      String instructorName,
      String? discipline,
      String? colorHex,
      String createdAt});
}

/// @nodoc
class __$SkiGroupCopyWithImpl<$Res> implements _$SkiGroupCopyWith<$Res> {
  __$SkiGroupCopyWithImpl(this._self, this._then);

  final _SkiGroup _self;
  final $Res Function(_SkiGroup) _then;

  /// Create a copy of SkiGroup
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? instructorUid = null,
    Object? instructorName = null,
    Object? discipline = freezed,
    Object? colorHex = freezed,
    Object? createdAt = null,
  }) {
    return _then(_SkiGroup(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      name: null == name
          ? _self.name
          : name // ignore: cast_nullable_to_non_nullable
              as String,
      instructorUid: null == instructorUid
          ? _self.instructorUid
          : instructorUid // ignore: cast_nullable_to_non_nullable
              as String,
      instructorName: null == instructorName
          ? _self.instructorName
          : instructorName // ignore: cast_nullable_to_non_nullable
              as String,
      discipline: freezed == discipline
          ? _self.discipline
          : discipline // ignore: cast_nullable_to_non_nullable
              as String?,
      colorHex: freezed == colorHex
          ? _self.colorHex
          : colorHex // ignore: cast_nullable_to_non_nullable
              as String?,
      createdAt: null == createdAt
          ? _self.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as String,
    ));
  }
}

// dart format on
