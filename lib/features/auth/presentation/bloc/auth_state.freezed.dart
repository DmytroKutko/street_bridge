// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'auth_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AuthState {

 AuthStatus get status;/// Device-cached profile while [AuthStatus.loading], then the authoritative
/// `/profiles/ensure` profile once [AuthStatus.authenticated].
 GuestProfile? get profile;/// The player declined the biometric offer (show the "change it anytime
/// in Settings" hint on the menu).
 bool get biometricDeclined;/// Enabling biometric unlock was not confirmed by the system prompt.
 bool get biometricEnableFailed; Failure? get failure;
/// Create a copy of AuthState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AuthStateCopyWith<AuthState> get copyWith => _$AuthStateCopyWithImpl<AuthState>(this as AuthState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AuthState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AuthState&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.profile, _this.profile) || other.profile == _this.profile)&&(identical(other.biometricDeclined, _this.biometricDeclined) || other.biometricDeclined == _this.biometricDeclined)&&(identical(other.biometricEnableFailed, _this.biometricEnableFailed) || other.biometricEnableFailed == _this.biometricEnableFailed)&&(identical(other.failure, _this.failure) || other.failure == _this.failure));
}


@override
int get hashCode {
  final _this = this as AuthState;
  return Object.hash(runtimeType,_this.status,_this.profile,_this.biometricDeclined,_this.biometricEnableFailed,_this.failure);
}

@override
String toString() {
  final _this = this as AuthState;
  return 'AuthState(status: ${_this.status}, profile: ${_this.profile}, biometricDeclined: ${_this.biometricDeclined}, biometricEnableFailed: ${_this.biometricEnableFailed}, failure: ${_this.failure})';
}


}

/// @nodoc
abstract mixin class $AuthStateCopyWith<$Res>  {
  factory $AuthStateCopyWith(AuthState value, $Res Function(AuthState) _then) = _$AuthStateCopyWithImpl;
@useResult
$Res call({
 AuthStatus status, GuestProfile? profile, bool biometricDeclined, bool biometricEnableFailed, Failure? failure
});


$GuestProfileCopyWith<$Res>? get profile;

}
/// @nodoc
class _$AuthStateCopyWithImpl<$Res>
    implements $AuthStateCopyWith<$Res> {
  _$AuthStateCopyWithImpl(this._self, this._then);

  final AuthState _self;
  final $Res Function(AuthState) _then;

/// Create a copy of AuthState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? profile = freezed,Object? biometricDeclined = null,Object? biometricEnableFailed = null,Object? failure = freezed,}) {
  return _then(AuthState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as AuthStatus,profile: freezed == profile ? _self.profile : profile // ignore: cast_nullable_to_non_nullable
as GuestProfile?,biometricDeclined: null == biometricDeclined ? _self.biometricDeclined : biometricDeclined // ignore: cast_nullable_to_non_nullable
as bool,biometricEnableFailed: null == biometricEnableFailed ? _self.biometricEnableFailed : biometricEnableFailed // ignore: cast_nullable_to_non_nullable
as bool,failure: freezed == failure ? _self.failure : failure // ignore: cast_nullable_to_non_nullable
as Failure?,
  ));
}
/// Create a copy of AuthState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GuestProfileCopyWith<$Res>? get profile {
    if (_self.profile == null) {
    return null;
  }

  return $GuestProfileCopyWith<$Res>(_self.profile!, (value) {
    return _then(_self.copyWith(profile: value));
  });
}
}


/// Adds pattern-matching-related methods to [AuthState].
extension AuthStatePatterns on AuthState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AuthState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AuthState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AuthState value)  $default,){
final _that = this;
switch (_that) {
case _AuthState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AuthState value)?  $default,){
final _that = this;
switch (_that) {
case _AuthState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( AuthStatus status,  GuestProfile? profile,  bool biometricDeclined,  bool biometricEnableFailed,  Failure? failure)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AuthState() when $default != null:
return $default(_that.status,_that.profile,_that.biometricDeclined,_that.biometricEnableFailed,_that.failure);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( AuthStatus status,  GuestProfile? profile,  bool biometricDeclined,  bool biometricEnableFailed,  Failure? failure)  $default,) {final _that = this;
switch (_that) {
case _AuthState():
return $default(_that.status,_that.profile,_that.biometricDeclined,_that.biometricEnableFailed,_that.failure);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( AuthStatus status,  GuestProfile? profile,  bool biometricDeclined,  bool biometricEnableFailed,  Failure? failure)?  $default,) {final _that = this;
switch (_that) {
case _AuthState() when $default != null:
return $default(_that.status,_that.profile,_that.biometricDeclined,_that.biometricEnableFailed,_that.failure);case _:
  return null;

}
}

}

/// @nodoc


class _AuthState implements AuthState {
  const _AuthState({this.status = AuthStatus.initial, this.profile, this.biometricDeclined = false, this.biometricEnableFailed = false, this.failure});
  

@override@JsonKey() final  AuthStatus status;
/// Device-cached profile while [AuthStatus.loading], then the authoritative
/// `/profiles/ensure` profile once [AuthStatus.authenticated].
@override final  GuestProfile? profile;
/// The player declined the biometric offer (show the "change it anytime
/// in Settings" hint on the menu).
@override@JsonKey() final  bool biometricDeclined;
/// Enabling biometric unlock was not confirmed by the system prompt.
@override@JsonKey() final  bool biometricEnableFailed;
@override final  Failure? failure;

/// Create a copy of AuthState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AuthStateCopyWith<_AuthState> get copyWith => __$AuthStateCopyWithImpl<_AuthState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AuthState&&(identical(other.status, status) || other.status == status)&&(identical(other.profile, profile) || other.profile == profile)&&(identical(other.biometricDeclined, biometricDeclined) || other.biometricDeclined == biometricDeclined)&&(identical(other.biometricEnableFailed, biometricEnableFailed) || other.biometricEnableFailed == biometricEnableFailed)&&(identical(other.failure, failure) || other.failure == failure));
}


@override
int get hashCode {
    return Object.hash(runtimeType,status,profile,biometricDeclined,biometricEnableFailed,failure);
}

@override
String toString() {
    return 'AuthState(status: $status, profile: $profile, biometricDeclined: $biometricDeclined, biometricEnableFailed: $biometricEnableFailed, failure: $failure)';
}


}

/// @nodoc
abstract mixin class _$AuthStateCopyWith<$Res> implements $AuthStateCopyWith<$Res> {
  factory _$AuthStateCopyWith(_AuthState value, $Res Function(_AuthState) _then) = __$AuthStateCopyWithImpl;
@override @useResult
$Res call({
 AuthStatus status, GuestProfile? profile, bool biometricDeclined, bool biometricEnableFailed, Failure? failure
});


@override $GuestProfileCopyWith<$Res>? get profile;

}
/// @nodoc
class __$AuthStateCopyWithImpl<$Res>
    implements _$AuthStateCopyWith<$Res> {
  __$AuthStateCopyWithImpl(this._self, this._then);

  final _AuthState _self;
  final $Res Function(_AuthState) _then;

/// Create a copy of AuthState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? profile = freezed,Object? biometricDeclined = null,Object? biometricEnableFailed = null,Object? failure = freezed,}) {
  return _then(_AuthState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as AuthStatus,profile: freezed == profile ? _self.profile : profile // ignore: cast_nullable_to_non_nullable
as GuestProfile?,biometricDeclined: null == biometricDeclined ? _self.biometricDeclined : biometricDeclined // ignore: cast_nullable_to_non_nullable
as bool,biometricEnableFailed: null == biometricEnableFailed ? _self.biometricEnableFailed : biometricEnableFailed // ignore: cast_nullable_to_non_nullable
as bool,failure: freezed == failure ? _self.failure : failure // ignore: cast_nullable_to_non_nullable
as Failure?,
  ));
}

/// Create a copy of AuthState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GuestProfileCopyWith<$Res>? get profile {
    if (_self.profile == null) {
    return null;
  }

  return $GuestProfileCopyWith<$Res>(_self.profile!, (value) {
    return _then(_self.copyWith(profile: value));
  });
}
}

// dart format on
