// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'account_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AccountState {

 AccountMode get mode; AccountStatus get status; int get guestMatchCount; ImportPromptContext? get importContext; NicknameCheckStatus get nicknameCheck;/// Matches moved into the account by the import (for the menu toast).
 int get importedMatches; bool get verificationEmailSent; bool get passwordResetSent; Failure? get failure;
/// Create a copy of AccountState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AccountStateCopyWith<AccountState> get copyWith => _$AccountStateCopyWithImpl<AccountState>(this as AccountState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AccountState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AccountState&&(identical(other.mode, _this.mode) || other.mode == _this.mode)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.guestMatchCount, _this.guestMatchCount) || other.guestMatchCount == _this.guestMatchCount)&&(identical(other.importContext, _this.importContext) || other.importContext == _this.importContext)&&(identical(other.nicknameCheck, _this.nicknameCheck) || other.nicknameCheck == _this.nicknameCheck)&&(identical(other.importedMatches, _this.importedMatches) || other.importedMatches == _this.importedMatches)&&(identical(other.verificationEmailSent, _this.verificationEmailSent) || other.verificationEmailSent == _this.verificationEmailSent)&&(identical(other.passwordResetSent, _this.passwordResetSent) || other.passwordResetSent == _this.passwordResetSent)&&(identical(other.failure, _this.failure) || other.failure == _this.failure));
}


@override
int get hashCode {
  final _this = this as AccountState;
  return Object.hash(runtimeType,_this.mode,_this.status,_this.guestMatchCount,_this.importContext,_this.nicknameCheck,_this.importedMatches,_this.verificationEmailSent,_this.passwordResetSent,_this.failure);
}

@override
String toString() {
  final _this = this as AccountState;
  return 'AccountState(mode: ${_this.mode}, status: ${_this.status}, guestMatchCount: ${_this.guestMatchCount}, importContext: ${_this.importContext}, nicknameCheck: ${_this.nicknameCheck}, importedMatches: ${_this.importedMatches}, verificationEmailSent: ${_this.verificationEmailSent}, passwordResetSent: ${_this.passwordResetSent}, failure: ${_this.failure})';
}


}

/// @nodoc
abstract mixin class $AccountStateCopyWith<$Res>  {
  factory $AccountStateCopyWith(AccountState value, $Res Function(AccountState) _then) = _$AccountStateCopyWithImpl;
@useResult
$Res call({
 AccountMode mode, AccountStatus status, int guestMatchCount, ImportPromptContext? importContext, NicknameCheckStatus nicknameCheck, int importedMatches, bool verificationEmailSent, bool passwordResetSent, Failure? failure
});




}
/// @nodoc
class _$AccountStateCopyWithImpl<$Res>
    implements $AccountStateCopyWith<$Res> {
  _$AccountStateCopyWithImpl(this._self, this._then);

  final AccountState _self;
  final $Res Function(AccountState) _then;

/// Create a copy of AccountState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? mode = null,Object? status = null,Object? guestMatchCount = null,Object? importContext = freezed,Object? nicknameCheck = null,Object? importedMatches = null,Object? verificationEmailSent = null,Object? passwordResetSent = null,Object? failure = freezed,}) {
  return _then(AccountState(
mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as AccountMode,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as AccountStatus,guestMatchCount: null == guestMatchCount ? _self.guestMatchCount : guestMatchCount // ignore: cast_nullable_to_non_nullable
as int,importContext: freezed == importContext ? _self.importContext : importContext // ignore: cast_nullable_to_non_nullable
as ImportPromptContext?,nicknameCheck: null == nicknameCheck ? _self.nicknameCheck : nicknameCheck // ignore: cast_nullable_to_non_nullable
as NicknameCheckStatus,importedMatches: null == importedMatches ? _self.importedMatches : importedMatches // ignore: cast_nullable_to_non_nullable
as int,verificationEmailSent: null == verificationEmailSent ? _self.verificationEmailSent : verificationEmailSent // ignore: cast_nullable_to_non_nullable
as bool,passwordResetSent: null == passwordResetSent ? _self.passwordResetSent : passwordResetSent // ignore: cast_nullable_to_non_nullable
as bool,failure: freezed == failure ? _self.failure : failure // ignore: cast_nullable_to_non_nullable
as Failure?,
  ));
}

}


/// Adds pattern-matching-related methods to [AccountState].
extension AccountStatePatterns on AccountState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AccountState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AccountState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AccountState value)  $default,){
final _that = this;
switch (_that) {
case _AccountState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AccountState value)?  $default,){
final _that = this;
switch (_that) {
case _AccountState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( AccountMode mode,  AccountStatus status,  int guestMatchCount,  ImportPromptContext? importContext,  NicknameCheckStatus nicknameCheck,  int importedMatches,  bool verificationEmailSent,  bool passwordResetSent,  Failure? failure)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AccountState() when $default != null:
return $default(_that.mode,_that.status,_that.guestMatchCount,_that.importContext,_that.nicknameCheck,_that.importedMatches,_that.verificationEmailSent,_that.passwordResetSent,_that.failure);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( AccountMode mode,  AccountStatus status,  int guestMatchCount,  ImportPromptContext? importContext,  NicknameCheckStatus nicknameCheck,  int importedMatches,  bool verificationEmailSent,  bool passwordResetSent,  Failure? failure)  $default,) {final _that = this;
switch (_that) {
case _AccountState():
return $default(_that.mode,_that.status,_that.guestMatchCount,_that.importContext,_that.nicknameCheck,_that.importedMatches,_that.verificationEmailSent,_that.passwordResetSent,_that.failure);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( AccountMode mode,  AccountStatus status,  int guestMatchCount,  ImportPromptContext? importContext,  NicknameCheckStatus nicknameCheck,  int importedMatches,  bool verificationEmailSent,  bool passwordResetSent,  Failure? failure)?  $default,) {final _that = this;
switch (_that) {
case _AccountState() when $default != null:
return $default(_that.mode,_that.status,_that.guestMatchCount,_that.importContext,_that.nicknameCheck,_that.importedMatches,_that.verificationEmailSent,_that.passwordResetSent,_that.failure);case _:
  return null;

}
}

}

/// @nodoc


class _AccountState implements AccountState {
  const _AccountState({this.mode = AccountMode.signIn, this.status = AccountStatus.preparing, this.guestMatchCount = 0, this.importContext, this.nicknameCheck = NicknameCheckStatus.idle, this.importedMatches = 0, this.verificationEmailSent = false, this.passwordResetSent = false, this.failure});
  

@override@JsonKey() final  AccountMode mode;
@override@JsonKey() final  AccountStatus status;
@override@JsonKey() final  int guestMatchCount;
@override final  ImportPromptContext? importContext;
@override@JsonKey() final  NicknameCheckStatus nicknameCheck;
/// Matches moved into the account by the import (for the menu toast).
@override@JsonKey() final  int importedMatches;
@override@JsonKey() final  bool verificationEmailSent;
@override@JsonKey() final  bool passwordResetSent;
@override final  Failure? failure;

/// Create a copy of AccountState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AccountStateCopyWith<_AccountState> get copyWith => __$AccountStateCopyWithImpl<_AccountState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AccountState&&(identical(other.mode, mode) || other.mode == mode)&&(identical(other.status, status) || other.status == status)&&(identical(other.guestMatchCount, guestMatchCount) || other.guestMatchCount == guestMatchCount)&&(identical(other.importContext, importContext) || other.importContext == importContext)&&(identical(other.nicknameCheck, nicknameCheck) || other.nicknameCheck == nicknameCheck)&&(identical(other.importedMatches, importedMatches) || other.importedMatches == importedMatches)&&(identical(other.verificationEmailSent, verificationEmailSent) || other.verificationEmailSent == verificationEmailSent)&&(identical(other.passwordResetSent, passwordResetSent) || other.passwordResetSent == passwordResetSent)&&(identical(other.failure, failure) || other.failure == failure));
}


@override
int get hashCode {
    return Object.hash(runtimeType,mode,status,guestMatchCount,importContext,nicknameCheck,importedMatches,verificationEmailSent,passwordResetSent,failure);
}

@override
String toString() {
    return 'AccountState(mode: $mode, status: $status, guestMatchCount: $guestMatchCount, importContext: $importContext, nicknameCheck: $nicknameCheck, importedMatches: $importedMatches, verificationEmailSent: $verificationEmailSent, passwordResetSent: $passwordResetSent, failure: $failure)';
}


}

/// @nodoc
abstract mixin class _$AccountStateCopyWith<$Res> implements $AccountStateCopyWith<$Res> {
  factory _$AccountStateCopyWith(_AccountState value, $Res Function(_AccountState) _then) = __$AccountStateCopyWithImpl;
@override @useResult
$Res call({
 AccountMode mode, AccountStatus status, int guestMatchCount, ImportPromptContext? importContext, NicknameCheckStatus nicknameCheck, int importedMatches, bool verificationEmailSent, bool passwordResetSent, Failure? failure
});




}
/// @nodoc
class __$AccountStateCopyWithImpl<$Res>
    implements _$AccountStateCopyWith<$Res> {
  __$AccountStateCopyWithImpl(this._self, this._then);

  final _AccountState _self;
  final $Res Function(_AccountState) _then;

/// Create a copy of AccountState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? mode = null,Object? status = null,Object? guestMatchCount = null,Object? importContext = freezed,Object? nicknameCheck = null,Object? importedMatches = null,Object? verificationEmailSent = null,Object? passwordResetSent = null,Object? failure = freezed,}) {
  return _then(_AccountState(
mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as AccountMode,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as AccountStatus,guestMatchCount: null == guestMatchCount ? _self.guestMatchCount : guestMatchCount // ignore: cast_nullable_to_non_nullable
as int,importContext: freezed == importContext ? _self.importContext : importContext // ignore: cast_nullable_to_non_nullable
as ImportPromptContext?,nicknameCheck: null == nicknameCheck ? _self.nicknameCheck : nicknameCheck // ignore: cast_nullable_to_non_nullable
as NicknameCheckStatus,importedMatches: null == importedMatches ? _self.importedMatches : importedMatches // ignore: cast_nullable_to_non_nullable
as int,verificationEmailSent: null == verificationEmailSent ? _self.verificationEmailSent : verificationEmailSent // ignore: cast_nullable_to_non_nullable
as bool,passwordResetSent: null == passwordResetSent ? _self.passwordResetSent : passwordResetSent // ignore: cast_nullable_to_non_nullable
as bool,failure: freezed == failure ? _self.failure : failure // ignore: cast_nullable_to_non_nullable
as Failure?,
  ));
}


}

// dart format on
