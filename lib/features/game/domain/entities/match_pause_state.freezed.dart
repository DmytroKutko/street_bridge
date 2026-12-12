// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'match_pause_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$MatchPauseState {

 List<String> get disconnectedUserIds; List<String> get disconnectedDisplayNames; DateTime get pausedAt; DateTime get pauseExpiresAt; int get graceWindowSeconds; int get timeoutSeconds;
/// Create a copy of MatchPauseState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MatchPauseStateCopyWith<MatchPauseState> get copyWith => _$MatchPauseStateCopyWithImpl<MatchPauseState>(this as MatchPauseState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MatchPauseState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MatchPauseState&&const DeepCollectionEquality().equals(other.disconnectedUserIds, _this.disconnectedUserIds)&&const DeepCollectionEquality().equals(other.disconnectedDisplayNames, _this.disconnectedDisplayNames)&&(identical(other.pausedAt, _this.pausedAt) || other.pausedAt == _this.pausedAt)&&(identical(other.pauseExpiresAt, _this.pauseExpiresAt) || other.pauseExpiresAt == _this.pauseExpiresAt)&&(identical(other.graceWindowSeconds, _this.graceWindowSeconds) || other.graceWindowSeconds == _this.graceWindowSeconds)&&(identical(other.timeoutSeconds, _this.timeoutSeconds) || other.timeoutSeconds == _this.timeoutSeconds));
}


@override
int get hashCode {
  final _this = this as MatchPauseState;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.disconnectedUserIds),const DeepCollectionEquality().hash(_this.disconnectedDisplayNames),_this.pausedAt,_this.pauseExpiresAt,_this.graceWindowSeconds,_this.timeoutSeconds);
}

@override
String toString() {
  final _this = this as MatchPauseState;
  return 'MatchPauseState(disconnectedUserIds: ${_this.disconnectedUserIds}, disconnectedDisplayNames: ${_this.disconnectedDisplayNames}, pausedAt: ${_this.pausedAt}, pauseExpiresAt: ${_this.pauseExpiresAt}, graceWindowSeconds: ${_this.graceWindowSeconds}, timeoutSeconds: ${_this.timeoutSeconds})';
}


}

/// @nodoc
abstract mixin class $MatchPauseStateCopyWith<$Res>  {
  factory $MatchPauseStateCopyWith(MatchPauseState value, $Res Function(MatchPauseState) _then) = _$MatchPauseStateCopyWithImpl;
@useResult
$Res call({
 List<String> disconnectedUserIds, List<String> disconnectedDisplayNames, DateTime pausedAt, DateTime pauseExpiresAt, int graceWindowSeconds, int timeoutSeconds
});




}
/// @nodoc
class _$MatchPauseStateCopyWithImpl<$Res>
    implements $MatchPauseStateCopyWith<$Res> {
  _$MatchPauseStateCopyWithImpl(this._self, this._then);

  final MatchPauseState _self;
  final $Res Function(MatchPauseState) _then;

/// Create a copy of MatchPauseState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? disconnectedUserIds = null,Object? disconnectedDisplayNames = null,Object? pausedAt = null,Object? pauseExpiresAt = null,Object? graceWindowSeconds = null,Object? timeoutSeconds = null,}) {
  return _then(MatchPauseState(
disconnectedUserIds: null == disconnectedUserIds ? _self.disconnectedUserIds : disconnectedUserIds // ignore: cast_nullable_to_non_nullable
as List<String>,disconnectedDisplayNames: null == disconnectedDisplayNames ? _self.disconnectedDisplayNames : disconnectedDisplayNames // ignore: cast_nullable_to_non_nullable
as List<String>,pausedAt: null == pausedAt ? _self.pausedAt : pausedAt // ignore: cast_nullable_to_non_nullable
as DateTime,pauseExpiresAt: null == pauseExpiresAt ? _self.pauseExpiresAt : pauseExpiresAt // ignore: cast_nullable_to_non_nullable
as DateTime,graceWindowSeconds: null == graceWindowSeconds ? _self.graceWindowSeconds : graceWindowSeconds // ignore: cast_nullable_to_non_nullable
as int,timeoutSeconds: null == timeoutSeconds ? _self.timeoutSeconds : timeoutSeconds // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [MatchPauseState].
extension MatchPauseStatePatterns on MatchPauseState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MatchPauseState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MatchPauseState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MatchPauseState value)  $default,){
final _that = this;
switch (_that) {
case _MatchPauseState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MatchPauseState value)?  $default,){
final _that = this;
switch (_that) {
case _MatchPauseState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<String> disconnectedUserIds,  List<String> disconnectedDisplayNames,  DateTime pausedAt,  DateTime pauseExpiresAt,  int graceWindowSeconds,  int timeoutSeconds)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MatchPauseState() when $default != null:
return $default(_that.disconnectedUserIds,_that.disconnectedDisplayNames,_that.pausedAt,_that.pauseExpiresAt,_that.graceWindowSeconds,_that.timeoutSeconds);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<String> disconnectedUserIds,  List<String> disconnectedDisplayNames,  DateTime pausedAt,  DateTime pauseExpiresAt,  int graceWindowSeconds,  int timeoutSeconds)  $default,) {final _that = this;
switch (_that) {
case _MatchPauseState():
return $default(_that.disconnectedUserIds,_that.disconnectedDisplayNames,_that.pausedAt,_that.pauseExpiresAt,_that.graceWindowSeconds,_that.timeoutSeconds);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<String> disconnectedUserIds,  List<String> disconnectedDisplayNames,  DateTime pausedAt,  DateTime pauseExpiresAt,  int graceWindowSeconds,  int timeoutSeconds)?  $default,) {final _that = this;
switch (_that) {
case _MatchPauseState() when $default != null:
return $default(_that.disconnectedUserIds,_that.disconnectedDisplayNames,_that.pausedAt,_that.pauseExpiresAt,_that.graceWindowSeconds,_that.timeoutSeconds);case _:
  return null;

}
}

}

/// @nodoc


class _MatchPauseState implements MatchPauseState {
  const _MatchPauseState({required  List<String> disconnectedUserIds, required  List<String> disconnectedDisplayNames, required this.pausedAt, required this.pauseExpiresAt, this.graceWindowSeconds = 15, this.timeoutSeconds = 120}): _disconnectedUserIds = disconnectedUserIds,_disconnectedDisplayNames = disconnectedDisplayNames;
  

 final  List<String> _disconnectedUserIds;
@override List<String> get disconnectedUserIds {
  if (_disconnectedUserIds is EqualUnmodifiableListView) return _disconnectedUserIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_disconnectedUserIds);
}

 final  List<String> _disconnectedDisplayNames;
@override List<String> get disconnectedDisplayNames {
  if (_disconnectedDisplayNames is EqualUnmodifiableListView) return _disconnectedDisplayNames;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_disconnectedDisplayNames);
}

@override final  DateTime pausedAt;
@override final  DateTime pauseExpiresAt;
@override@JsonKey() final  int graceWindowSeconds;
@override@JsonKey() final  int timeoutSeconds;

/// Create a copy of MatchPauseState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MatchPauseStateCopyWith<_MatchPauseState> get copyWith => __$MatchPauseStateCopyWithImpl<_MatchPauseState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MatchPauseState&&const DeepCollectionEquality().equals(other.disconnectedUserIds, _disconnectedUserIds)&&const DeepCollectionEquality().equals(other.disconnectedDisplayNames, _disconnectedDisplayNames)&&(identical(other.pausedAt, pausedAt) || other.pausedAt == pausedAt)&&(identical(other.pauseExpiresAt, pauseExpiresAt) || other.pauseExpiresAt == pauseExpiresAt)&&(identical(other.graceWindowSeconds, graceWindowSeconds) || other.graceWindowSeconds == graceWindowSeconds)&&(identical(other.timeoutSeconds, timeoutSeconds) || other.timeoutSeconds == timeoutSeconds));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_disconnectedUserIds),const DeepCollectionEquality().hash(_disconnectedDisplayNames),pausedAt,pauseExpiresAt,graceWindowSeconds,timeoutSeconds);
}

@override
String toString() {
    return 'MatchPauseState(disconnectedUserIds: $disconnectedUserIds, disconnectedDisplayNames: $disconnectedDisplayNames, pausedAt: $pausedAt, pauseExpiresAt: $pauseExpiresAt, graceWindowSeconds: $graceWindowSeconds, timeoutSeconds: $timeoutSeconds)';
}


}

/// @nodoc
abstract mixin class _$MatchPauseStateCopyWith<$Res> implements $MatchPauseStateCopyWith<$Res> {
  factory _$MatchPauseStateCopyWith(_MatchPauseState value, $Res Function(_MatchPauseState) _then) = __$MatchPauseStateCopyWithImpl;
@override @useResult
$Res call({
 List<String> disconnectedUserIds, List<String> disconnectedDisplayNames, DateTime pausedAt, DateTime pauseExpiresAt, int graceWindowSeconds, int timeoutSeconds
});




}
/// @nodoc
class __$MatchPauseStateCopyWithImpl<$Res>
    implements _$MatchPauseStateCopyWith<$Res> {
  __$MatchPauseStateCopyWithImpl(this._self, this._then);

  final _MatchPauseState _self;
  final $Res Function(_MatchPauseState) _then;

/// Create a copy of MatchPauseState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? disconnectedUserIds = null,Object? disconnectedDisplayNames = null,Object? pausedAt = null,Object? pauseExpiresAt = null,Object? graceWindowSeconds = null,Object? timeoutSeconds = null,}) {
  return _then(_MatchPauseState(
disconnectedUserIds: null == disconnectedUserIds ? _self._disconnectedUserIds : disconnectedUserIds // ignore: cast_nullable_to_non_nullable
as List<String>,disconnectedDisplayNames: null == disconnectedDisplayNames ? _self._disconnectedDisplayNames : disconnectedDisplayNames // ignore: cast_nullable_to_non_nullable
as List<String>,pausedAt: null == pausedAt ? _self.pausedAt : pausedAt // ignore: cast_nullable_to_non_nullable
as DateTime,pauseExpiresAt: null == pauseExpiresAt ? _self.pauseExpiresAt : pauseExpiresAt // ignore: cast_nullable_to_non_nullable
as DateTime,graceWindowSeconds: null == graceWindowSeconds ? _self.graceWindowSeconds : graceWindowSeconds // ignore: cast_nullable_to_non_nullable
as int,timeoutSeconds: null == timeoutSeconds ? _self.timeoutSeconds : timeoutSeconds // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
