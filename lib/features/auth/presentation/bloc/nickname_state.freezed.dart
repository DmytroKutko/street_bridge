// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'nickname_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$NicknameState {

 NicknameStatus get status; NicknameCheckStatus get nicknameCheck; Failure? get failure;
/// Create a copy of NicknameState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$NicknameStateCopyWith<NicknameState> get copyWith => _$NicknameStateCopyWithImpl<NicknameState>(this as NicknameState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as NicknameState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is NicknameState&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.nicknameCheck, _this.nicknameCheck) || other.nicknameCheck == _this.nicknameCheck)&&(identical(other.failure, _this.failure) || other.failure == _this.failure));
}


@override
int get hashCode {
  final _this = this as NicknameState;
  return Object.hash(runtimeType,_this.status,_this.nicknameCheck,_this.failure);
}

@override
String toString() {
  final _this = this as NicknameState;
  return 'NicknameState(status: ${_this.status}, nicknameCheck: ${_this.nicknameCheck}, failure: ${_this.failure})';
}


}

/// @nodoc
abstract mixin class $NicknameStateCopyWith<$Res>  {
  factory $NicknameStateCopyWith(NicknameState value, $Res Function(NicknameState) _then) = _$NicknameStateCopyWithImpl;
@useResult
$Res call({
 NicknameStatus status, NicknameCheckStatus nicknameCheck, Failure? failure
});




}
/// @nodoc
class _$NicknameStateCopyWithImpl<$Res>
    implements $NicknameStateCopyWith<$Res> {
  _$NicknameStateCopyWithImpl(this._self, this._then);

  final NicknameState _self;
  final $Res Function(NicknameState) _then;

/// Create a copy of NicknameState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? nicknameCheck = null,Object? failure = freezed,}) {
  return _then(NicknameState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as NicknameStatus,nicknameCheck: null == nicknameCheck ? _self.nicknameCheck : nicknameCheck // ignore: cast_nullable_to_non_nullable
as NicknameCheckStatus,failure: freezed == failure ? _self.failure : failure // ignore: cast_nullable_to_non_nullable
as Failure?,
  ));
}

}


/// Adds pattern-matching-related methods to [NicknameState].
extension NicknameStatePatterns on NicknameState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _NicknameState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _NicknameState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _NicknameState value)  $default,){
final _that = this;
switch (_that) {
case _NicknameState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _NicknameState value)?  $default,){
final _that = this;
switch (_that) {
case _NicknameState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( NicknameStatus status,  NicknameCheckStatus nicknameCheck,  Failure? failure)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _NicknameState() when $default != null:
return $default(_that.status,_that.nicknameCheck,_that.failure);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( NicknameStatus status,  NicknameCheckStatus nicknameCheck,  Failure? failure)  $default,) {final _that = this;
switch (_that) {
case _NicknameState():
return $default(_that.status,_that.nicknameCheck,_that.failure);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( NicknameStatus status,  NicknameCheckStatus nicknameCheck,  Failure? failure)?  $default,) {final _that = this;
switch (_that) {
case _NicknameState() when $default != null:
return $default(_that.status,_that.nicknameCheck,_that.failure);case _:
  return null;

}
}

}

/// @nodoc


class _NicknameState implements NicknameState {
  const _NicknameState({this.status = NicknameStatus.idle, this.nicknameCheck = NicknameCheckStatus.idle, this.failure});
  

@override@JsonKey() final  NicknameStatus status;
@override@JsonKey() final  NicknameCheckStatus nicknameCheck;
@override final  Failure? failure;

/// Create a copy of NicknameState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$NicknameStateCopyWith<_NicknameState> get copyWith => __$NicknameStateCopyWithImpl<_NicknameState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _NicknameState&&(identical(other.status, status) || other.status == status)&&(identical(other.nicknameCheck, nicknameCheck) || other.nicknameCheck == nicknameCheck)&&(identical(other.failure, failure) || other.failure == failure));
}


@override
int get hashCode {
    return Object.hash(runtimeType,status,nicknameCheck,failure);
}

@override
String toString() {
    return 'NicknameState(status: $status, nicknameCheck: $nicknameCheck, failure: $failure)';
}


}

/// @nodoc
abstract mixin class _$NicknameStateCopyWith<$Res> implements $NicknameStateCopyWith<$Res> {
  factory _$NicknameStateCopyWith(_NicknameState value, $Res Function(_NicknameState) _then) = __$NicknameStateCopyWithImpl;
@override @useResult
$Res call({
 NicknameStatus status, NicknameCheckStatus nicknameCheck, Failure? failure
});




}
/// @nodoc
class __$NicknameStateCopyWithImpl<$Res>
    implements _$NicknameStateCopyWith<$Res> {
  __$NicknameStateCopyWithImpl(this._self, this._then);

  final _NicknameState _self;
  final $Res Function(_NicknameState) _then;

/// Create a copy of NicknameState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? nicknameCheck = null,Object? failure = freezed,}) {
  return _then(_NicknameState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as NicknameStatus,nicknameCheck: null == nicknameCheck ? _self.nicknameCheck : nicknameCheck // ignore: cast_nullable_to_non_nullable
as NicknameCheckStatus,failure: freezed == failure ? _self.failure : failure // ignore: cast_nullable_to_non_nullable
as Failure?,
  ));
}


}

// dart format on
