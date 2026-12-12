// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'move_receipt.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$MoveReceipt {

 String get matchId; String get moveId; bool get idempotentReplay; int get stateVersion; List<TurnEvent> get events; MultiplayerPlayerView get playerView;
/// Create a copy of MoveReceipt
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MoveReceiptCopyWith<MoveReceipt> get copyWith => _$MoveReceiptCopyWithImpl<MoveReceipt>(this as MoveReceipt, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MoveReceipt;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MoveReceipt&&(identical(other.matchId, _this.matchId) || other.matchId == _this.matchId)&&(identical(other.moveId, _this.moveId) || other.moveId == _this.moveId)&&(identical(other.idempotentReplay, _this.idempotentReplay) || other.idempotentReplay == _this.idempotentReplay)&&(identical(other.stateVersion, _this.stateVersion) || other.stateVersion == _this.stateVersion)&&const DeepCollectionEquality().equals(other.events, _this.events)&&(identical(other.playerView, _this.playerView) || other.playerView == _this.playerView));
}


@override
int get hashCode {
  final _this = this as MoveReceipt;
  return Object.hash(runtimeType,_this.matchId,_this.moveId,_this.idempotentReplay,_this.stateVersion,const DeepCollectionEquality().hash(_this.events),_this.playerView);
}

@override
String toString() {
  final _this = this as MoveReceipt;
  return 'MoveReceipt(matchId: ${_this.matchId}, moveId: ${_this.moveId}, idempotentReplay: ${_this.idempotentReplay}, stateVersion: ${_this.stateVersion}, events: ${_this.events}, playerView: ${_this.playerView})';
}


}

/// @nodoc
abstract mixin class $MoveReceiptCopyWith<$Res>  {
  factory $MoveReceiptCopyWith(MoveReceipt value, $Res Function(MoveReceipt) _then) = _$MoveReceiptCopyWithImpl;
@useResult
$Res call({
 String matchId, String moveId, bool idempotentReplay, int stateVersion, List<TurnEvent> events, MultiplayerPlayerView playerView
});


$MultiplayerPlayerViewCopyWith<$Res> get playerView;

}
/// @nodoc
class _$MoveReceiptCopyWithImpl<$Res>
    implements $MoveReceiptCopyWith<$Res> {
  _$MoveReceiptCopyWithImpl(this._self, this._then);

  final MoveReceipt _self;
  final $Res Function(MoveReceipt) _then;

/// Create a copy of MoveReceipt
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? matchId = null,Object? moveId = null,Object? idempotentReplay = null,Object? stateVersion = null,Object? events = null,Object? playerView = null,}) {
  return _then(MoveReceipt(
matchId: null == matchId ? _self.matchId : matchId // ignore: cast_nullable_to_non_nullable
as String,moveId: null == moveId ? _self.moveId : moveId // ignore: cast_nullable_to_non_nullable
as String,idempotentReplay: null == idempotentReplay ? _self.idempotentReplay : idempotentReplay // ignore: cast_nullable_to_non_nullable
as bool,stateVersion: null == stateVersion ? _self.stateVersion : stateVersion // ignore: cast_nullable_to_non_nullable
as int,events: null == events ? _self.events : events // ignore: cast_nullable_to_non_nullable
as List<TurnEvent>,playerView: null == playerView ? _self.playerView : playerView // ignore: cast_nullable_to_non_nullable
as MultiplayerPlayerView,
  ));
}
/// Create a copy of MoveReceipt
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MultiplayerPlayerViewCopyWith<$Res> get playerView {
  
  return $MultiplayerPlayerViewCopyWith<$Res>(_self.playerView, (value) {
    return _then(_self.copyWith(playerView: value));
  });
}
}


/// Adds pattern-matching-related methods to [MoveReceipt].
extension MoveReceiptPatterns on MoveReceipt {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MoveReceipt value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MoveReceipt() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MoveReceipt value)  $default,){
final _that = this;
switch (_that) {
case _MoveReceipt():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MoveReceipt value)?  $default,){
final _that = this;
switch (_that) {
case _MoveReceipt() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String matchId,  String moveId,  bool idempotentReplay,  int stateVersion,  List<TurnEvent> events,  MultiplayerPlayerView playerView)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MoveReceipt() when $default != null:
return $default(_that.matchId,_that.moveId,_that.idempotentReplay,_that.stateVersion,_that.events,_that.playerView);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String matchId,  String moveId,  bool idempotentReplay,  int stateVersion,  List<TurnEvent> events,  MultiplayerPlayerView playerView)  $default,) {final _that = this;
switch (_that) {
case _MoveReceipt():
return $default(_that.matchId,_that.moveId,_that.idempotentReplay,_that.stateVersion,_that.events,_that.playerView);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String matchId,  String moveId,  bool idempotentReplay,  int stateVersion,  List<TurnEvent> events,  MultiplayerPlayerView playerView)?  $default,) {final _that = this;
switch (_that) {
case _MoveReceipt() when $default != null:
return $default(_that.matchId,_that.moveId,_that.idempotentReplay,_that.stateVersion,_that.events,_that.playerView);case _:
  return null;

}
}

}

/// @nodoc


class _MoveReceipt implements MoveReceipt {
  const _MoveReceipt({required this.matchId, required this.moveId, required this.idempotentReplay, required this.stateVersion, required  List<TurnEvent> events, required this.playerView}): _events = events;
  

@override final  String matchId;
@override final  String moveId;
@override final  bool idempotentReplay;
@override final  int stateVersion;
 final  List<TurnEvent> _events;
@override List<TurnEvent> get events {
  if (_events is EqualUnmodifiableListView) return _events;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_events);
}

@override final  MultiplayerPlayerView playerView;

/// Create a copy of MoveReceipt
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MoveReceiptCopyWith<_MoveReceipt> get copyWith => __$MoveReceiptCopyWithImpl<_MoveReceipt>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MoveReceipt&&(identical(other.matchId, matchId) || other.matchId == matchId)&&(identical(other.moveId, moveId) || other.moveId == moveId)&&(identical(other.idempotentReplay, idempotentReplay) || other.idempotentReplay == idempotentReplay)&&(identical(other.stateVersion, stateVersion) || other.stateVersion == stateVersion)&&const DeepCollectionEquality().equals(other.events, _events)&&(identical(other.playerView, playerView) || other.playerView == playerView));
}


@override
int get hashCode {
    return Object.hash(runtimeType,matchId,moveId,idempotentReplay,stateVersion,const DeepCollectionEquality().hash(_events),playerView);
}

@override
String toString() {
    return 'MoveReceipt(matchId: $matchId, moveId: $moveId, idempotentReplay: $idempotentReplay, stateVersion: $stateVersion, events: $events, playerView: $playerView)';
}


}

/// @nodoc
abstract mixin class _$MoveReceiptCopyWith<$Res> implements $MoveReceiptCopyWith<$Res> {
  factory _$MoveReceiptCopyWith(_MoveReceipt value, $Res Function(_MoveReceipt) _then) = __$MoveReceiptCopyWithImpl;
@override @useResult
$Res call({
 String matchId, String moveId, bool idempotentReplay, int stateVersion, List<TurnEvent> events, MultiplayerPlayerView playerView
});


@override $MultiplayerPlayerViewCopyWith<$Res> get playerView;

}
/// @nodoc
class __$MoveReceiptCopyWithImpl<$Res>
    implements _$MoveReceiptCopyWith<$Res> {
  __$MoveReceiptCopyWithImpl(this._self, this._then);

  final _MoveReceipt _self;
  final $Res Function(_MoveReceipt) _then;

/// Create a copy of MoveReceipt
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? matchId = null,Object? moveId = null,Object? idempotentReplay = null,Object? stateVersion = null,Object? events = null,Object? playerView = null,}) {
  return _then(_MoveReceipt(
matchId: null == matchId ? _self.matchId : matchId // ignore: cast_nullable_to_non_nullable
as String,moveId: null == moveId ? _self.moveId : moveId // ignore: cast_nullable_to_non_nullable
as String,idempotentReplay: null == idempotentReplay ? _self.idempotentReplay : idempotentReplay // ignore: cast_nullable_to_non_nullable
as bool,stateVersion: null == stateVersion ? _self.stateVersion : stateVersion // ignore: cast_nullable_to_non_nullable
as int,events: null == events ? _self._events : events // ignore: cast_nullable_to_non_nullable
as List<TurnEvent>,playerView: null == playerView ? _self.playerView : playerView // ignore: cast_nullable_to_non_nullable
as MultiplayerPlayerView,
  ));
}

/// Create a copy of MoveReceipt
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MultiplayerPlayerViewCopyWith<$Res> get playerView {
  
  return $MultiplayerPlayerViewCopyWith<$Res>(_self.playerView, (value) {
    return _then(_self.copyWith(playerView: value));
  });
}
}

// dart format on
