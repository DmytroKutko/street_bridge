// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'multiplayer_player_view.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$MultiplayerPlayerView {

 String get matchId; String get tableId; int get stateVersion; MultiplayerMatchStatus get matchStatus; String get handChannelTopic; SanitizedPlayerView get view; MatchPauseState? get pauseState;
/// Create a copy of MultiplayerPlayerView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MultiplayerPlayerViewCopyWith<MultiplayerPlayerView> get copyWith => _$MultiplayerPlayerViewCopyWithImpl<MultiplayerPlayerView>(this as MultiplayerPlayerView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MultiplayerPlayerView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MultiplayerPlayerView&&(identical(other.matchId, _this.matchId) || other.matchId == _this.matchId)&&(identical(other.tableId, _this.tableId) || other.tableId == _this.tableId)&&(identical(other.stateVersion, _this.stateVersion) || other.stateVersion == _this.stateVersion)&&(identical(other.matchStatus, _this.matchStatus) || other.matchStatus == _this.matchStatus)&&(identical(other.handChannelTopic, _this.handChannelTopic) || other.handChannelTopic == _this.handChannelTopic)&&(identical(other.view, _this.view) || other.view == _this.view)&&(identical(other.pauseState, _this.pauseState) || other.pauseState == _this.pauseState));
}


@override
int get hashCode {
  final _this = this as MultiplayerPlayerView;
  return Object.hash(runtimeType,_this.matchId,_this.tableId,_this.stateVersion,_this.matchStatus,_this.handChannelTopic,_this.view,_this.pauseState);
}

@override
String toString() {
  final _this = this as MultiplayerPlayerView;
  return 'MultiplayerPlayerView(matchId: ${_this.matchId}, tableId: ${_this.tableId}, stateVersion: ${_this.stateVersion}, matchStatus: ${_this.matchStatus}, handChannelTopic: ${_this.handChannelTopic}, view: ${_this.view}, pauseState: ${_this.pauseState})';
}


}

/// @nodoc
abstract mixin class $MultiplayerPlayerViewCopyWith<$Res>  {
  factory $MultiplayerPlayerViewCopyWith(MultiplayerPlayerView value, $Res Function(MultiplayerPlayerView) _then) = _$MultiplayerPlayerViewCopyWithImpl;
@useResult
$Res call({
 String matchId, String tableId, int stateVersion, MultiplayerMatchStatus matchStatus, String handChannelTopic, SanitizedPlayerView view, MatchPauseState? pauseState
});


$MatchPauseStateCopyWith<$Res>? get pauseState;

}
/// @nodoc
class _$MultiplayerPlayerViewCopyWithImpl<$Res>
    implements $MultiplayerPlayerViewCopyWith<$Res> {
  _$MultiplayerPlayerViewCopyWithImpl(this._self, this._then);

  final MultiplayerPlayerView _self;
  final $Res Function(MultiplayerPlayerView) _then;

/// Create a copy of MultiplayerPlayerView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? matchId = null,Object? tableId = null,Object? stateVersion = null,Object? matchStatus = null,Object? handChannelTopic = null,Object? view = null,Object? pauseState = freezed,}) {
  return _then(MultiplayerPlayerView(
matchId: null == matchId ? _self.matchId : matchId // ignore: cast_nullable_to_non_nullable
as String,tableId: null == tableId ? _self.tableId : tableId // ignore: cast_nullable_to_non_nullable
as String,stateVersion: null == stateVersion ? _self.stateVersion : stateVersion // ignore: cast_nullable_to_non_nullable
as int,matchStatus: null == matchStatus ? _self.matchStatus : matchStatus // ignore: cast_nullable_to_non_nullable
as MultiplayerMatchStatus,handChannelTopic: null == handChannelTopic ? _self.handChannelTopic : handChannelTopic // ignore: cast_nullable_to_non_nullable
as String,view: null == view ? _self.view : view // ignore: cast_nullable_to_non_nullable
as SanitizedPlayerView,pauseState: freezed == pauseState ? _self.pauseState : pauseState // ignore: cast_nullable_to_non_nullable
as MatchPauseState?,
  ));
}
/// Create a copy of MultiplayerPlayerView
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MatchPauseStateCopyWith<$Res>? get pauseState {
    if (_self.pauseState == null) {
    return null;
  }

  return $MatchPauseStateCopyWith<$Res>(_self.pauseState!, (value) {
    return _then(_self.copyWith(pauseState: value));
  });
}
}


/// Adds pattern-matching-related methods to [MultiplayerPlayerView].
extension MultiplayerPlayerViewPatterns on MultiplayerPlayerView {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MultiplayerPlayerView value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MultiplayerPlayerView() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MultiplayerPlayerView value)  $default,){
final _that = this;
switch (_that) {
case _MultiplayerPlayerView():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MultiplayerPlayerView value)?  $default,){
final _that = this;
switch (_that) {
case _MultiplayerPlayerView() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String matchId,  String tableId,  int stateVersion,  MultiplayerMatchStatus matchStatus,  String handChannelTopic,  SanitizedPlayerView view,  MatchPauseState? pauseState)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MultiplayerPlayerView() when $default != null:
return $default(_that.matchId,_that.tableId,_that.stateVersion,_that.matchStatus,_that.handChannelTopic,_that.view,_that.pauseState);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String matchId,  String tableId,  int stateVersion,  MultiplayerMatchStatus matchStatus,  String handChannelTopic,  SanitizedPlayerView view,  MatchPauseState? pauseState)  $default,) {final _that = this;
switch (_that) {
case _MultiplayerPlayerView():
return $default(_that.matchId,_that.tableId,_that.stateVersion,_that.matchStatus,_that.handChannelTopic,_that.view,_that.pauseState);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String matchId,  String tableId,  int stateVersion,  MultiplayerMatchStatus matchStatus,  String handChannelTopic,  SanitizedPlayerView view,  MatchPauseState? pauseState)?  $default,) {final _that = this;
switch (_that) {
case _MultiplayerPlayerView() when $default != null:
return $default(_that.matchId,_that.tableId,_that.stateVersion,_that.matchStatus,_that.handChannelTopic,_that.view,_that.pauseState);case _:
  return null;

}
}

}

/// @nodoc


class _MultiplayerPlayerView extends MultiplayerPlayerView {
  const _MultiplayerPlayerView({required this.matchId, required this.tableId, required this.stateVersion, required this.matchStatus, required this.handChannelTopic, required this.view, this.pauseState}): super._();
  

@override final  String matchId;
@override final  String tableId;
@override final  int stateVersion;
@override final  MultiplayerMatchStatus matchStatus;
@override final  String handChannelTopic;
@override final  SanitizedPlayerView view;
@override final  MatchPauseState? pauseState;

/// Create a copy of MultiplayerPlayerView
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MultiplayerPlayerViewCopyWith<_MultiplayerPlayerView> get copyWith => __$MultiplayerPlayerViewCopyWithImpl<_MultiplayerPlayerView>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MultiplayerPlayerView&&(identical(other.matchId, matchId) || other.matchId == matchId)&&(identical(other.tableId, tableId) || other.tableId == tableId)&&(identical(other.stateVersion, stateVersion) || other.stateVersion == stateVersion)&&(identical(other.matchStatus, matchStatus) || other.matchStatus == matchStatus)&&(identical(other.handChannelTopic, handChannelTopic) || other.handChannelTopic == handChannelTopic)&&(identical(other.view, view) || other.view == view)&&(identical(other.pauseState, pauseState) || other.pauseState == pauseState));
}


@override
int get hashCode {
    return Object.hash(runtimeType,matchId,tableId,stateVersion,matchStatus,handChannelTopic,view,pauseState);
}

@override
String toString() {
    return 'MultiplayerPlayerView(matchId: $matchId, tableId: $tableId, stateVersion: $stateVersion, matchStatus: $matchStatus, handChannelTopic: $handChannelTopic, view: $view, pauseState: $pauseState)';
}


}

/// @nodoc
abstract mixin class _$MultiplayerPlayerViewCopyWith<$Res> implements $MultiplayerPlayerViewCopyWith<$Res> {
  factory _$MultiplayerPlayerViewCopyWith(_MultiplayerPlayerView value, $Res Function(_MultiplayerPlayerView) _then) = __$MultiplayerPlayerViewCopyWithImpl;
@override @useResult
$Res call({
 String matchId, String tableId, int stateVersion, MultiplayerMatchStatus matchStatus, String handChannelTopic, SanitizedPlayerView view, MatchPauseState? pauseState
});


@override $MatchPauseStateCopyWith<$Res>? get pauseState;

}
/// @nodoc
class __$MultiplayerPlayerViewCopyWithImpl<$Res>
    implements _$MultiplayerPlayerViewCopyWith<$Res> {
  __$MultiplayerPlayerViewCopyWithImpl(this._self, this._then);

  final _MultiplayerPlayerView _self;
  final $Res Function(_MultiplayerPlayerView) _then;

/// Create a copy of MultiplayerPlayerView
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? matchId = null,Object? tableId = null,Object? stateVersion = null,Object? matchStatus = null,Object? handChannelTopic = null,Object? view = null,Object? pauseState = freezed,}) {
  return _then(_MultiplayerPlayerView(
matchId: null == matchId ? _self.matchId : matchId // ignore: cast_nullable_to_non_nullable
as String,tableId: null == tableId ? _self.tableId : tableId // ignore: cast_nullable_to_non_nullable
as String,stateVersion: null == stateVersion ? _self.stateVersion : stateVersion // ignore: cast_nullable_to_non_nullable
as int,matchStatus: null == matchStatus ? _self.matchStatus : matchStatus // ignore: cast_nullable_to_non_nullable
as MultiplayerMatchStatus,handChannelTopic: null == handChannelTopic ? _self.handChannelTopic : handChannelTopic // ignore: cast_nullable_to_non_nullable
as String,view: null == view ? _self.view : view // ignore: cast_nullable_to_non_nullable
as SanitizedPlayerView,pauseState: freezed == pauseState ? _self.pauseState : pauseState // ignore: cast_nullable_to_non_nullable
as MatchPauseState?,
  ));
}

/// Create a copy of MultiplayerPlayerView
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MatchPauseStateCopyWith<$Res>? get pauseState {
    if (_self.pauseState == null) {
    return null;
  }

  return $MatchPauseStateCopyWith<$Res>(_self.pauseState!, (value) {
    return _then(_self.copyWith(pauseState: value));
  });
}
}

// dart format on
