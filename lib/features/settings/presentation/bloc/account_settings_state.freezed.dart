// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'account_settings_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AccountSettingsState {

 AccountSettingsStatus get status; GuestProfile? get profile; AccountInfo? get account; bool get biometricAvailable; bool get biometricEnabled; bool get verificationSent; bool get isLogoutConfirmOpen; Failure? get failure;
/// Create a copy of AccountSettingsState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AccountSettingsStateCopyWith<AccountSettingsState> get copyWith => _$AccountSettingsStateCopyWithImpl<AccountSettingsState>(this as AccountSettingsState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AccountSettingsState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AccountSettingsState&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.profile, _this.profile) || other.profile == _this.profile)&&(identical(other.account, _this.account) || other.account == _this.account)&&(identical(other.biometricAvailable, _this.biometricAvailable) || other.biometricAvailable == _this.biometricAvailable)&&(identical(other.biometricEnabled, _this.biometricEnabled) || other.biometricEnabled == _this.biometricEnabled)&&(identical(other.verificationSent, _this.verificationSent) || other.verificationSent == _this.verificationSent)&&(identical(other.isLogoutConfirmOpen, _this.isLogoutConfirmOpen) || other.isLogoutConfirmOpen == _this.isLogoutConfirmOpen)&&(identical(other.failure, _this.failure) || other.failure == _this.failure));
}


@override
int get hashCode {
  final _this = this as AccountSettingsState;
  return Object.hash(runtimeType,_this.status,_this.profile,_this.account,_this.biometricAvailable,_this.biometricEnabled,_this.verificationSent,_this.isLogoutConfirmOpen,_this.failure);
}

@override
String toString() {
  final _this = this as AccountSettingsState;
  return 'AccountSettingsState(status: ${_this.status}, profile: ${_this.profile}, account: ${_this.account}, biometricAvailable: ${_this.biometricAvailable}, biometricEnabled: ${_this.biometricEnabled}, verificationSent: ${_this.verificationSent}, isLogoutConfirmOpen: ${_this.isLogoutConfirmOpen}, failure: ${_this.failure})';
}


}

/// @nodoc
abstract mixin class $AccountSettingsStateCopyWith<$Res>  {
  factory $AccountSettingsStateCopyWith(AccountSettingsState value, $Res Function(AccountSettingsState) _then) = _$AccountSettingsStateCopyWithImpl;
@useResult
$Res call({
 AccountSettingsStatus status, GuestProfile? profile, AccountInfo? account, bool biometricAvailable, bool biometricEnabled, bool verificationSent, bool isLogoutConfirmOpen, Failure? failure
});


$GuestProfileCopyWith<$Res>? get profile;$AccountInfoCopyWith<$Res>? get account;

}
/// @nodoc
class _$AccountSettingsStateCopyWithImpl<$Res>
    implements $AccountSettingsStateCopyWith<$Res> {
  _$AccountSettingsStateCopyWithImpl(this._self, this._then);

  final AccountSettingsState _self;
  final $Res Function(AccountSettingsState) _then;

/// Create a copy of AccountSettingsState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? profile = freezed,Object? account = freezed,Object? biometricAvailable = null,Object? biometricEnabled = null,Object? verificationSent = null,Object? isLogoutConfirmOpen = null,Object? failure = freezed,}) {
  return _then(AccountSettingsState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as AccountSettingsStatus,profile: freezed == profile ? _self.profile : profile // ignore: cast_nullable_to_non_nullable
as GuestProfile?,account: freezed == account ? _self.account : account // ignore: cast_nullable_to_non_nullable
as AccountInfo?,biometricAvailable: null == biometricAvailable ? _self.biometricAvailable : biometricAvailable // ignore: cast_nullable_to_non_nullable
as bool,biometricEnabled: null == biometricEnabled ? _self.biometricEnabled : biometricEnabled // ignore: cast_nullable_to_non_nullable
as bool,verificationSent: null == verificationSent ? _self.verificationSent : verificationSent // ignore: cast_nullable_to_non_nullable
as bool,isLogoutConfirmOpen: null == isLogoutConfirmOpen ? _self.isLogoutConfirmOpen : isLogoutConfirmOpen // ignore: cast_nullable_to_non_nullable
as bool,failure: freezed == failure ? _self.failure : failure // ignore: cast_nullable_to_non_nullable
as Failure?,
  ));
}
/// Create a copy of AccountSettingsState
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
}/// Create a copy of AccountSettingsState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AccountInfoCopyWith<$Res>? get account {
    if (_self.account == null) {
    return null;
  }

  return $AccountInfoCopyWith<$Res>(_self.account!, (value) {
    return _then(_self.copyWith(account: value));
  });
}
}


/// Adds pattern-matching-related methods to [AccountSettingsState].
extension AccountSettingsStatePatterns on AccountSettingsState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AccountSettingsState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AccountSettingsState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AccountSettingsState value)  $default,){
final _that = this;
switch (_that) {
case _AccountSettingsState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AccountSettingsState value)?  $default,){
final _that = this;
switch (_that) {
case _AccountSettingsState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( AccountSettingsStatus status,  GuestProfile? profile,  AccountInfo? account,  bool biometricAvailable,  bool biometricEnabled,  bool verificationSent,  bool isLogoutConfirmOpen,  Failure? failure)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AccountSettingsState() when $default != null:
return $default(_that.status,_that.profile,_that.account,_that.biometricAvailable,_that.biometricEnabled,_that.verificationSent,_that.isLogoutConfirmOpen,_that.failure);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( AccountSettingsStatus status,  GuestProfile? profile,  AccountInfo? account,  bool biometricAvailable,  bool biometricEnabled,  bool verificationSent,  bool isLogoutConfirmOpen,  Failure? failure)  $default,) {final _that = this;
switch (_that) {
case _AccountSettingsState():
return $default(_that.status,_that.profile,_that.account,_that.biometricAvailable,_that.biometricEnabled,_that.verificationSent,_that.isLogoutConfirmOpen,_that.failure);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( AccountSettingsStatus status,  GuestProfile? profile,  AccountInfo? account,  bool biometricAvailable,  bool biometricEnabled,  bool verificationSent,  bool isLogoutConfirmOpen,  Failure? failure)?  $default,) {final _that = this;
switch (_that) {
case _AccountSettingsState() when $default != null:
return $default(_that.status,_that.profile,_that.account,_that.biometricAvailable,_that.biometricEnabled,_that.verificationSent,_that.isLogoutConfirmOpen,_that.failure);case _:
  return null;

}
}

}

/// @nodoc


class _AccountSettingsState extends AccountSettingsState {
  const _AccountSettingsState({this.status = AccountSettingsStatus.initial, this.profile, this.account, this.biometricAvailable = false, this.biometricEnabled = false, this.verificationSent = false, this.isLogoutConfirmOpen = false, this.failure}): super._();
  

@override@JsonKey() final  AccountSettingsStatus status;
@override final  GuestProfile? profile;
@override final  AccountInfo? account;
@override@JsonKey() final  bool biometricAvailable;
@override@JsonKey() final  bool biometricEnabled;
@override@JsonKey() final  bool verificationSent;
@override@JsonKey() final  bool isLogoutConfirmOpen;
@override final  Failure? failure;

/// Create a copy of AccountSettingsState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AccountSettingsStateCopyWith<_AccountSettingsState> get copyWith => __$AccountSettingsStateCopyWithImpl<_AccountSettingsState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AccountSettingsState&&(identical(other.status, status) || other.status == status)&&(identical(other.profile, profile) || other.profile == profile)&&(identical(other.account, account) || other.account == account)&&(identical(other.biometricAvailable, biometricAvailable) || other.biometricAvailable == biometricAvailable)&&(identical(other.biometricEnabled, biometricEnabled) || other.biometricEnabled == biometricEnabled)&&(identical(other.verificationSent, verificationSent) || other.verificationSent == verificationSent)&&(identical(other.isLogoutConfirmOpen, isLogoutConfirmOpen) || other.isLogoutConfirmOpen == isLogoutConfirmOpen)&&(identical(other.failure, failure) || other.failure == failure));
}


@override
int get hashCode {
    return Object.hash(runtimeType,status,profile,account,biometricAvailable,biometricEnabled,verificationSent,isLogoutConfirmOpen,failure);
}

@override
String toString() {
    return 'AccountSettingsState(status: $status, profile: $profile, account: $account, biometricAvailable: $biometricAvailable, biometricEnabled: $biometricEnabled, verificationSent: $verificationSent, isLogoutConfirmOpen: $isLogoutConfirmOpen, failure: $failure)';
}


}

/// @nodoc
abstract mixin class _$AccountSettingsStateCopyWith<$Res> implements $AccountSettingsStateCopyWith<$Res> {
  factory _$AccountSettingsStateCopyWith(_AccountSettingsState value, $Res Function(_AccountSettingsState) _then) = __$AccountSettingsStateCopyWithImpl;
@override @useResult
$Res call({
 AccountSettingsStatus status, GuestProfile? profile, AccountInfo? account, bool biometricAvailable, bool biometricEnabled, bool verificationSent, bool isLogoutConfirmOpen, Failure? failure
});


@override $GuestProfileCopyWith<$Res>? get profile;@override $AccountInfoCopyWith<$Res>? get account;

}
/// @nodoc
class __$AccountSettingsStateCopyWithImpl<$Res>
    implements _$AccountSettingsStateCopyWith<$Res> {
  __$AccountSettingsStateCopyWithImpl(this._self, this._then);

  final _AccountSettingsState _self;
  final $Res Function(_AccountSettingsState) _then;

/// Create a copy of AccountSettingsState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? profile = freezed,Object? account = freezed,Object? biometricAvailable = null,Object? biometricEnabled = null,Object? verificationSent = null,Object? isLogoutConfirmOpen = null,Object? failure = freezed,}) {
  return _then(_AccountSettingsState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as AccountSettingsStatus,profile: freezed == profile ? _self.profile : profile // ignore: cast_nullable_to_non_nullable
as GuestProfile?,account: freezed == account ? _self.account : account // ignore: cast_nullable_to_non_nullable
as AccountInfo?,biometricAvailable: null == biometricAvailable ? _self.biometricAvailable : biometricAvailable // ignore: cast_nullable_to_non_nullable
as bool,biometricEnabled: null == biometricEnabled ? _self.biometricEnabled : biometricEnabled // ignore: cast_nullable_to_non_nullable
as bool,verificationSent: null == verificationSent ? _self.verificationSent : verificationSent // ignore: cast_nullable_to_non_nullable
as bool,isLogoutConfirmOpen: null == isLogoutConfirmOpen ? _self.isLogoutConfirmOpen : isLogoutConfirmOpen // ignore: cast_nullable_to_non_nullable
as bool,failure: freezed == failure ? _self.failure : failure // ignore: cast_nullable_to_non_nullable
as Failure?,
  ));
}

/// Create a copy of AccountSettingsState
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
}/// Create a copy of AccountSettingsState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AccountInfoCopyWith<$Res>? get account {
    if (_self.account == null) {
    return null;
  }

  return $AccountInfoCopyWith<$Res>(_self.account!, (value) {
    return _then(_self.copyWith(account: value));
  });
}
}

// dart format on
