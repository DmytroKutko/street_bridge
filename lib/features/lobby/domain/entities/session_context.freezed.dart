// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'session_context.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ActiveMatchPauseInfo {

 List<String> get disconnectedUserIds; List<String> get disconnectedDisplayNames; DateTime get pausedAt; DateTime get pauseExpiresAt; int get graceWindowSeconds; int get timeoutSeconds;
/// Create a copy of ActiveMatchPauseInfo
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ActiveMatchPauseInfoCopyWith<ActiveMatchPauseInfo> get copyWith => _$ActiveMatchPauseInfoCopyWithImpl<ActiveMatchPauseInfo>(this as ActiveMatchPauseInfo, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ActiveMatchPauseInfo;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ActiveMatchPauseInfo&&const DeepCollectionEquality().equals(other.disconnectedUserIds, _this.disconnectedUserIds)&&const DeepCollectionEquality().equals(other.disconnectedDisplayNames, _this.disconnectedDisplayNames)&&(identical(other.pausedAt, _this.pausedAt) || other.pausedAt == _this.pausedAt)&&(identical(other.pauseExpiresAt, _this.pauseExpiresAt) || other.pauseExpiresAt == _this.pauseExpiresAt)&&(identical(other.graceWindowSeconds, _this.graceWindowSeconds) || other.graceWindowSeconds == _this.graceWindowSeconds)&&(identical(other.timeoutSeconds, _this.timeoutSeconds) || other.timeoutSeconds == _this.timeoutSeconds));
}


@override
int get hashCode {
  final _this = this as ActiveMatchPauseInfo;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.disconnectedUserIds),const DeepCollectionEquality().hash(_this.disconnectedDisplayNames),_this.pausedAt,_this.pauseExpiresAt,_this.graceWindowSeconds,_this.timeoutSeconds);
}

@override
String toString() {
  final _this = this as ActiveMatchPauseInfo;
  return 'ActiveMatchPauseInfo(disconnectedUserIds: ${_this.disconnectedUserIds}, disconnectedDisplayNames: ${_this.disconnectedDisplayNames}, pausedAt: ${_this.pausedAt}, pauseExpiresAt: ${_this.pauseExpiresAt}, graceWindowSeconds: ${_this.graceWindowSeconds}, timeoutSeconds: ${_this.timeoutSeconds})';
}


}

/// @nodoc
abstract mixin class $ActiveMatchPauseInfoCopyWith<$Res>  {
  factory $ActiveMatchPauseInfoCopyWith(ActiveMatchPauseInfo value, $Res Function(ActiveMatchPauseInfo) _then) = _$ActiveMatchPauseInfoCopyWithImpl;
@useResult
$Res call({
 List<String> disconnectedUserIds, List<String> disconnectedDisplayNames, DateTime pausedAt, DateTime pauseExpiresAt, int graceWindowSeconds, int timeoutSeconds
});




}
/// @nodoc
class _$ActiveMatchPauseInfoCopyWithImpl<$Res>
    implements $ActiveMatchPauseInfoCopyWith<$Res> {
  _$ActiveMatchPauseInfoCopyWithImpl(this._self, this._then);

  final ActiveMatchPauseInfo _self;
  final $Res Function(ActiveMatchPauseInfo) _then;

/// Create a copy of ActiveMatchPauseInfo
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? disconnectedUserIds = null,Object? disconnectedDisplayNames = null,Object? pausedAt = null,Object? pauseExpiresAt = null,Object? graceWindowSeconds = null,Object? timeoutSeconds = null,}) {
  return _then(ActiveMatchPauseInfo(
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


/// Adds pattern-matching-related methods to [ActiveMatchPauseInfo].
extension ActiveMatchPauseInfoPatterns on ActiveMatchPauseInfo {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ActiveMatchPauseInfo value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ActiveMatchPauseInfo() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ActiveMatchPauseInfo value)  $default,){
final _that = this;
switch (_that) {
case _ActiveMatchPauseInfo():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ActiveMatchPauseInfo value)?  $default,){
final _that = this;
switch (_that) {
case _ActiveMatchPauseInfo() when $default != null:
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
case _ActiveMatchPauseInfo() when $default != null:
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
case _ActiveMatchPauseInfo():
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
case _ActiveMatchPauseInfo() when $default != null:
return $default(_that.disconnectedUserIds,_that.disconnectedDisplayNames,_that.pausedAt,_that.pauseExpiresAt,_that.graceWindowSeconds,_that.timeoutSeconds);case _:
  return null;

}
}

}

/// @nodoc


class _ActiveMatchPauseInfo implements ActiveMatchPauseInfo {
  const _ActiveMatchPauseInfo({required  List<String> disconnectedUserIds, required  List<String> disconnectedDisplayNames, required this.pausedAt, required this.pauseExpiresAt, required this.graceWindowSeconds, required this.timeoutSeconds}): _disconnectedUserIds = disconnectedUserIds,_disconnectedDisplayNames = disconnectedDisplayNames;
  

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
@override final  int graceWindowSeconds;
@override final  int timeoutSeconds;

/// Create a copy of ActiveMatchPauseInfo
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ActiveMatchPauseInfoCopyWith<_ActiveMatchPauseInfo> get copyWith => __$ActiveMatchPauseInfoCopyWithImpl<_ActiveMatchPauseInfo>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ActiveMatchPauseInfo&&const DeepCollectionEquality().equals(other.disconnectedUserIds, _disconnectedUserIds)&&const DeepCollectionEquality().equals(other.disconnectedDisplayNames, _disconnectedDisplayNames)&&(identical(other.pausedAt, pausedAt) || other.pausedAt == pausedAt)&&(identical(other.pauseExpiresAt, pauseExpiresAt) || other.pauseExpiresAt == pauseExpiresAt)&&(identical(other.graceWindowSeconds, graceWindowSeconds) || other.graceWindowSeconds == graceWindowSeconds)&&(identical(other.timeoutSeconds, timeoutSeconds) || other.timeoutSeconds == timeoutSeconds));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_disconnectedUserIds),const DeepCollectionEquality().hash(_disconnectedDisplayNames),pausedAt,pauseExpiresAt,graceWindowSeconds,timeoutSeconds);
}

@override
String toString() {
    return 'ActiveMatchPauseInfo(disconnectedUserIds: $disconnectedUserIds, disconnectedDisplayNames: $disconnectedDisplayNames, pausedAt: $pausedAt, pauseExpiresAt: $pauseExpiresAt, graceWindowSeconds: $graceWindowSeconds, timeoutSeconds: $timeoutSeconds)';
}


}

/// @nodoc
abstract mixin class _$ActiveMatchPauseInfoCopyWith<$Res> implements $ActiveMatchPauseInfoCopyWith<$Res> {
  factory _$ActiveMatchPauseInfoCopyWith(_ActiveMatchPauseInfo value, $Res Function(_ActiveMatchPauseInfo) _then) = __$ActiveMatchPauseInfoCopyWithImpl;
@override @useResult
$Res call({
 List<String> disconnectedUserIds, List<String> disconnectedDisplayNames, DateTime pausedAt, DateTime pauseExpiresAt, int graceWindowSeconds, int timeoutSeconds
});




}
/// @nodoc
class __$ActiveMatchPauseInfoCopyWithImpl<$Res>
    implements _$ActiveMatchPauseInfoCopyWith<$Res> {
  __$ActiveMatchPauseInfoCopyWithImpl(this._self, this._then);

  final _ActiveMatchPauseInfo _self;
  final $Res Function(_ActiveMatchPauseInfo) _then;

/// Create a copy of ActiveMatchPauseInfo
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? disconnectedUserIds = null,Object? disconnectedDisplayNames = null,Object? pausedAt = null,Object? pauseExpiresAt = null,Object? graceWindowSeconds = null,Object? timeoutSeconds = null,}) {
  return _then(_ActiveMatchPauseInfo(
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

/// @nodoc
mixin _$ActiveMatchSummary {

 String get matchId; String get tableId; int get matchNumber; String get status; int get stateVersion; bool get canReconnect; ActiveMatchPauseInfo? get pauseState;
/// Create a copy of ActiveMatchSummary
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ActiveMatchSummaryCopyWith<ActiveMatchSummary> get copyWith => _$ActiveMatchSummaryCopyWithImpl<ActiveMatchSummary>(this as ActiveMatchSummary, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ActiveMatchSummary;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ActiveMatchSummary&&(identical(other.matchId, _this.matchId) || other.matchId == _this.matchId)&&(identical(other.tableId, _this.tableId) || other.tableId == _this.tableId)&&(identical(other.matchNumber, _this.matchNumber) || other.matchNumber == _this.matchNumber)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.stateVersion, _this.stateVersion) || other.stateVersion == _this.stateVersion)&&(identical(other.canReconnect, _this.canReconnect) || other.canReconnect == _this.canReconnect)&&(identical(other.pauseState, _this.pauseState) || other.pauseState == _this.pauseState));
}


@override
int get hashCode {
  final _this = this as ActiveMatchSummary;
  return Object.hash(runtimeType,_this.matchId,_this.tableId,_this.matchNumber,_this.status,_this.stateVersion,_this.canReconnect,_this.pauseState);
}

@override
String toString() {
  final _this = this as ActiveMatchSummary;
  return 'ActiveMatchSummary(matchId: ${_this.matchId}, tableId: ${_this.tableId}, matchNumber: ${_this.matchNumber}, status: ${_this.status}, stateVersion: ${_this.stateVersion}, canReconnect: ${_this.canReconnect}, pauseState: ${_this.pauseState})';
}


}

/// @nodoc
abstract mixin class $ActiveMatchSummaryCopyWith<$Res>  {
  factory $ActiveMatchSummaryCopyWith(ActiveMatchSummary value, $Res Function(ActiveMatchSummary) _then) = _$ActiveMatchSummaryCopyWithImpl;
@useResult
$Res call({
 String matchId, String tableId, int matchNumber, String status, int stateVersion, bool canReconnect, ActiveMatchPauseInfo? pauseState
});


$ActiveMatchPauseInfoCopyWith<$Res>? get pauseState;

}
/// @nodoc
class _$ActiveMatchSummaryCopyWithImpl<$Res>
    implements $ActiveMatchSummaryCopyWith<$Res> {
  _$ActiveMatchSummaryCopyWithImpl(this._self, this._then);

  final ActiveMatchSummary _self;
  final $Res Function(ActiveMatchSummary) _then;

/// Create a copy of ActiveMatchSummary
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? matchId = null,Object? tableId = null,Object? matchNumber = null,Object? status = null,Object? stateVersion = null,Object? canReconnect = null,Object? pauseState = freezed,}) {
  return _then(ActiveMatchSummary(
matchId: null == matchId ? _self.matchId : matchId // ignore: cast_nullable_to_non_nullable
as String,tableId: null == tableId ? _self.tableId : tableId // ignore: cast_nullable_to_non_nullable
as String,matchNumber: null == matchNumber ? _self.matchNumber : matchNumber // ignore: cast_nullable_to_non_nullable
as int,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,stateVersion: null == stateVersion ? _self.stateVersion : stateVersion // ignore: cast_nullable_to_non_nullable
as int,canReconnect: null == canReconnect ? _self.canReconnect : canReconnect // ignore: cast_nullable_to_non_nullable
as bool,pauseState: freezed == pauseState ? _self.pauseState : pauseState // ignore: cast_nullable_to_non_nullable
as ActiveMatchPauseInfo?,
  ));
}
/// Create a copy of ActiveMatchSummary
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ActiveMatchPauseInfoCopyWith<$Res>? get pauseState {
    if (_self.pauseState == null) {
    return null;
  }

  return $ActiveMatchPauseInfoCopyWith<$Res>(_self.pauseState!, (value) {
    return _then(_self.copyWith(pauseState: value));
  });
}
}


/// Adds pattern-matching-related methods to [ActiveMatchSummary].
extension ActiveMatchSummaryPatterns on ActiveMatchSummary {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ActiveMatchSummary value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ActiveMatchSummary() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ActiveMatchSummary value)  $default,){
final _that = this;
switch (_that) {
case _ActiveMatchSummary():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ActiveMatchSummary value)?  $default,){
final _that = this;
switch (_that) {
case _ActiveMatchSummary() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String matchId,  String tableId,  int matchNumber,  String status,  int stateVersion,  bool canReconnect,  ActiveMatchPauseInfo? pauseState)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ActiveMatchSummary() when $default != null:
return $default(_that.matchId,_that.tableId,_that.matchNumber,_that.status,_that.stateVersion,_that.canReconnect,_that.pauseState);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String matchId,  String tableId,  int matchNumber,  String status,  int stateVersion,  bool canReconnect,  ActiveMatchPauseInfo? pauseState)  $default,) {final _that = this;
switch (_that) {
case _ActiveMatchSummary():
return $default(_that.matchId,_that.tableId,_that.matchNumber,_that.status,_that.stateVersion,_that.canReconnect,_that.pauseState);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String matchId,  String tableId,  int matchNumber,  String status,  int stateVersion,  bool canReconnect,  ActiveMatchPauseInfo? pauseState)?  $default,) {final _that = this;
switch (_that) {
case _ActiveMatchSummary() when $default != null:
return $default(_that.matchId,_that.tableId,_that.matchNumber,_that.status,_that.stateVersion,_that.canReconnect,_that.pauseState);case _:
  return null;

}
}

}

/// @nodoc


class _ActiveMatchSummary implements ActiveMatchSummary {
  const _ActiveMatchSummary({required this.matchId, required this.tableId, required this.matchNumber, required this.status, required this.stateVersion, required this.canReconnect, this.pauseState});
  

@override final  String matchId;
@override final  String tableId;
@override final  int matchNumber;
@override final  String status;
@override final  int stateVersion;
@override final  bool canReconnect;
@override final  ActiveMatchPauseInfo? pauseState;

/// Create a copy of ActiveMatchSummary
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ActiveMatchSummaryCopyWith<_ActiveMatchSummary> get copyWith => __$ActiveMatchSummaryCopyWithImpl<_ActiveMatchSummary>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ActiveMatchSummary&&(identical(other.matchId, matchId) || other.matchId == matchId)&&(identical(other.tableId, tableId) || other.tableId == tableId)&&(identical(other.matchNumber, matchNumber) || other.matchNumber == matchNumber)&&(identical(other.status, status) || other.status == status)&&(identical(other.stateVersion, stateVersion) || other.stateVersion == stateVersion)&&(identical(other.canReconnect, canReconnect) || other.canReconnect == canReconnect)&&(identical(other.pauseState, pauseState) || other.pauseState == pauseState));
}


@override
int get hashCode {
    return Object.hash(runtimeType,matchId,tableId,matchNumber,status,stateVersion,canReconnect,pauseState);
}

@override
String toString() {
    return 'ActiveMatchSummary(matchId: $matchId, tableId: $tableId, matchNumber: $matchNumber, status: $status, stateVersion: $stateVersion, canReconnect: $canReconnect, pauseState: $pauseState)';
}


}

/// @nodoc
abstract mixin class _$ActiveMatchSummaryCopyWith<$Res> implements $ActiveMatchSummaryCopyWith<$Res> {
  factory _$ActiveMatchSummaryCopyWith(_ActiveMatchSummary value, $Res Function(_ActiveMatchSummary) _then) = __$ActiveMatchSummaryCopyWithImpl;
@override @useResult
$Res call({
 String matchId, String tableId, int matchNumber, String status, int stateVersion, bool canReconnect, ActiveMatchPauseInfo? pauseState
});


@override $ActiveMatchPauseInfoCopyWith<$Res>? get pauseState;

}
/// @nodoc
class __$ActiveMatchSummaryCopyWithImpl<$Res>
    implements _$ActiveMatchSummaryCopyWith<$Res> {
  __$ActiveMatchSummaryCopyWithImpl(this._self, this._then);

  final _ActiveMatchSummary _self;
  final $Res Function(_ActiveMatchSummary) _then;

/// Create a copy of ActiveMatchSummary
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? matchId = null,Object? tableId = null,Object? matchNumber = null,Object? status = null,Object? stateVersion = null,Object? canReconnect = null,Object? pauseState = freezed,}) {
  return _then(_ActiveMatchSummary(
matchId: null == matchId ? _self.matchId : matchId // ignore: cast_nullable_to_non_nullable
as String,tableId: null == tableId ? _self.tableId : tableId // ignore: cast_nullable_to_non_nullable
as String,matchNumber: null == matchNumber ? _self.matchNumber : matchNumber // ignore: cast_nullable_to_non_nullable
as int,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,stateVersion: null == stateVersion ? _self.stateVersion : stateVersion // ignore: cast_nullable_to_non_nullable
as int,canReconnect: null == canReconnect ? _self.canReconnect : canReconnect // ignore: cast_nullable_to_non_nullable
as bool,pauseState: freezed == pauseState ? _self.pauseState : pauseState // ignore: cast_nullable_to_non_nullable
as ActiveMatchPauseInfo?,
  ));
}

/// Create a copy of ActiveMatchSummary
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ActiveMatchPauseInfoCopyWith<$Res>? get pauseState {
    if (_self.pauseState == null) {
    return null;
  }

  return $ActiveMatchPauseInfoCopyWith<$Res>(_self.pauseState!, (value) {
    return _then(_self.copyWith(pauseState: value));
  });
}
}

/// @nodoc
mixin _$CurrentSessionContext {

 String get profileUserId; String get profileGuestCode; String get profileDisplayName; List<TableInvite> get pendingInvites; TableLobby? get activeTable; ActiveMatchSummary? get activeMatch;
/// Create a copy of CurrentSessionContext
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CurrentSessionContextCopyWith<CurrentSessionContext> get copyWith => _$CurrentSessionContextCopyWithImpl<CurrentSessionContext>(this as CurrentSessionContext, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CurrentSessionContext;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CurrentSessionContext&&(identical(other.profileUserId, _this.profileUserId) || other.profileUserId == _this.profileUserId)&&(identical(other.profileGuestCode, _this.profileGuestCode) || other.profileGuestCode == _this.profileGuestCode)&&(identical(other.profileDisplayName, _this.profileDisplayName) || other.profileDisplayName == _this.profileDisplayName)&&const DeepCollectionEquality().equals(other.pendingInvites, _this.pendingInvites)&&(identical(other.activeTable, _this.activeTable) || other.activeTable == _this.activeTable)&&(identical(other.activeMatch, _this.activeMatch) || other.activeMatch == _this.activeMatch));
}


@override
int get hashCode {
  final _this = this as CurrentSessionContext;
  return Object.hash(runtimeType,_this.profileUserId,_this.profileGuestCode,_this.profileDisplayName,const DeepCollectionEquality().hash(_this.pendingInvites),_this.activeTable,_this.activeMatch);
}

@override
String toString() {
  final _this = this as CurrentSessionContext;
  return 'CurrentSessionContext(profileUserId: ${_this.profileUserId}, profileGuestCode: ${_this.profileGuestCode}, profileDisplayName: ${_this.profileDisplayName}, pendingInvites: ${_this.pendingInvites}, activeTable: ${_this.activeTable}, activeMatch: ${_this.activeMatch})';
}


}

/// @nodoc
abstract mixin class $CurrentSessionContextCopyWith<$Res>  {
  factory $CurrentSessionContextCopyWith(CurrentSessionContext value, $Res Function(CurrentSessionContext) _then) = _$CurrentSessionContextCopyWithImpl;
@useResult
$Res call({
 String profileUserId, String profileGuestCode, String profileDisplayName, List<TableInvite> pendingInvites, TableLobby? activeTable, ActiveMatchSummary? activeMatch
});


$TableLobbyCopyWith<$Res>? get activeTable;$ActiveMatchSummaryCopyWith<$Res>? get activeMatch;

}
/// @nodoc
class _$CurrentSessionContextCopyWithImpl<$Res>
    implements $CurrentSessionContextCopyWith<$Res> {
  _$CurrentSessionContextCopyWithImpl(this._self, this._then);

  final CurrentSessionContext _self;
  final $Res Function(CurrentSessionContext) _then;

/// Create a copy of CurrentSessionContext
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? profileUserId = null,Object? profileGuestCode = null,Object? profileDisplayName = null,Object? pendingInvites = null,Object? activeTable = freezed,Object? activeMatch = freezed,}) {
  return _then(CurrentSessionContext(
profileUserId: null == profileUserId ? _self.profileUserId : profileUserId // ignore: cast_nullable_to_non_nullable
as String,profileGuestCode: null == profileGuestCode ? _self.profileGuestCode : profileGuestCode // ignore: cast_nullable_to_non_nullable
as String,profileDisplayName: null == profileDisplayName ? _self.profileDisplayName : profileDisplayName // ignore: cast_nullable_to_non_nullable
as String,pendingInvites: null == pendingInvites ? _self.pendingInvites : pendingInvites // ignore: cast_nullable_to_non_nullable
as List<TableInvite>,activeTable: freezed == activeTable ? _self.activeTable : activeTable // ignore: cast_nullable_to_non_nullable
as TableLobby?,activeMatch: freezed == activeMatch ? _self.activeMatch : activeMatch // ignore: cast_nullable_to_non_nullable
as ActiveMatchSummary?,
  ));
}
/// Create a copy of CurrentSessionContext
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TableLobbyCopyWith<$Res>? get activeTable {
    if (_self.activeTable == null) {
    return null;
  }

  return $TableLobbyCopyWith<$Res>(_self.activeTable!, (value) {
    return _then(_self.copyWith(activeTable: value));
  });
}/// Create a copy of CurrentSessionContext
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ActiveMatchSummaryCopyWith<$Res>? get activeMatch {
    if (_self.activeMatch == null) {
    return null;
  }

  return $ActiveMatchSummaryCopyWith<$Res>(_self.activeMatch!, (value) {
    return _then(_self.copyWith(activeMatch: value));
  });
}
}


/// Adds pattern-matching-related methods to [CurrentSessionContext].
extension CurrentSessionContextPatterns on CurrentSessionContext {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CurrentSessionContext value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CurrentSessionContext() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CurrentSessionContext value)  $default,){
final _that = this;
switch (_that) {
case _CurrentSessionContext():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CurrentSessionContext value)?  $default,){
final _that = this;
switch (_that) {
case _CurrentSessionContext() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String profileUserId,  String profileGuestCode,  String profileDisplayName,  List<TableInvite> pendingInvites,  TableLobby? activeTable,  ActiveMatchSummary? activeMatch)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CurrentSessionContext() when $default != null:
return $default(_that.profileUserId,_that.profileGuestCode,_that.profileDisplayName,_that.pendingInvites,_that.activeTable,_that.activeMatch);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String profileUserId,  String profileGuestCode,  String profileDisplayName,  List<TableInvite> pendingInvites,  TableLobby? activeTable,  ActiveMatchSummary? activeMatch)  $default,) {final _that = this;
switch (_that) {
case _CurrentSessionContext():
return $default(_that.profileUserId,_that.profileGuestCode,_that.profileDisplayName,_that.pendingInvites,_that.activeTable,_that.activeMatch);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String profileUserId,  String profileGuestCode,  String profileDisplayName,  List<TableInvite> pendingInvites,  TableLobby? activeTable,  ActiveMatchSummary? activeMatch)?  $default,) {final _that = this;
switch (_that) {
case _CurrentSessionContext() when $default != null:
return $default(_that.profileUserId,_that.profileGuestCode,_that.profileDisplayName,_that.pendingInvites,_that.activeTable,_that.activeMatch);case _:
  return null;

}
}

}

/// @nodoc


class _CurrentSessionContext extends CurrentSessionContext {
  const _CurrentSessionContext({required this.profileUserId, required this.profileGuestCode, required this.profileDisplayName, required  List<TableInvite> pendingInvites, this.activeTable, this.activeMatch}): _pendingInvites = pendingInvites,super._();
  

@override final  String profileUserId;
@override final  String profileGuestCode;
@override final  String profileDisplayName;
 final  List<TableInvite> _pendingInvites;
@override List<TableInvite> get pendingInvites {
  if (_pendingInvites is EqualUnmodifiableListView) return _pendingInvites;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_pendingInvites);
}

@override final  TableLobby? activeTable;
@override final  ActiveMatchSummary? activeMatch;

/// Create a copy of CurrentSessionContext
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CurrentSessionContextCopyWith<_CurrentSessionContext> get copyWith => __$CurrentSessionContextCopyWithImpl<_CurrentSessionContext>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CurrentSessionContext&&(identical(other.profileUserId, profileUserId) || other.profileUserId == profileUserId)&&(identical(other.profileGuestCode, profileGuestCode) || other.profileGuestCode == profileGuestCode)&&(identical(other.profileDisplayName, profileDisplayName) || other.profileDisplayName == profileDisplayName)&&const DeepCollectionEquality().equals(other.pendingInvites, _pendingInvites)&&(identical(other.activeTable, activeTable) || other.activeTable == activeTable)&&(identical(other.activeMatch, activeMatch) || other.activeMatch == activeMatch));
}


@override
int get hashCode {
    return Object.hash(runtimeType,profileUserId,profileGuestCode,profileDisplayName,const DeepCollectionEquality().hash(_pendingInvites),activeTable,activeMatch);
}

@override
String toString() {
    return 'CurrentSessionContext(profileUserId: $profileUserId, profileGuestCode: $profileGuestCode, profileDisplayName: $profileDisplayName, pendingInvites: $pendingInvites, activeTable: $activeTable, activeMatch: $activeMatch)';
}


}

/// @nodoc
abstract mixin class _$CurrentSessionContextCopyWith<$Res> implements $CurrentSessionContextCopyWith<$Res> {
  factory _$CurrentSessionContextCopyWith(_CurrentSessionContext value, $Res Function(_CurrentSessionContext) _then) = __$CurrentSessionContextCopyWithImpl;
@override @useResult
$Res call({
 String profileUserId, String profileGuestCode, String profileDisplayName, List<TableInvite> pendingInvites, TableLobby? activeTable, ActiveMatchSummary? activeMatch
});


@override $TableLobbyCopyWith<$Res>? get activeTable;@override $ActiveMatchSummaryCopyWith<$Res>? get activeMatch;

}
/// @nodoc
class __$CurrentSessionContextCopyWithImpl<$Res>
    implements _$CurrentSessionContextCopyWith<$Res> {
  __$CurrentSessionContextCopyWithImpl(this._self, this._then);

  final _CurrentSessionContext _self;
  final $Res Function(_CurrentSessionContext) _then;

/// Create a copy of CurrentSessionContext
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? profileUserId = null,Object? profileGuestCode = null,Object? profileDisplayName = null,Object? pendingInvites = null,Object? activeTable = freezed,Object? activeMatch = freezed,}) {
  return _then(_CurrentSessionContext(
profileUserId: null == profileUserId ? _self.profileUserId : profileUserId // ignore: cast_nullable_to_non_nullable
as String,profileGuestCode: null == profileGuestCode ? _self.profileGuestCode : profileGuestCode // ignore: cast_nullable_to_non_nullable
as String,profileDisplayName: null == profileDisplayName ? _self.profileDisplayName : profileDisplayName // ignore: cast_nullable_to_non_nullable
as String,pendingInvites: null == pendingInvites ? _self._pendingInvites : pendingInvites // ignore: cast_nullable_to_non_nullable
as List<TableInvite>,activeTable: freezed == activeTable ? _self.activeTable : activeTable // ignore: cast_nullable_to_non_nullable
as TableLobby?,activeMatch: freezed == activeMatch ? _self.activeMatch : activeMatch // ignore: cast_nullable_to_non_nullable
as ActiveMatchSummary?,
  ));
}

/// Create a copy of CurrentSessionContext
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TableLobbyCopyWith<$Res>? get activeTable {
    if (_self.activeTable == null) {
    return null;
  }

  return $TableLobbyCopyWith<$Res>(_self.activeTable!, (value) {
    return _then(_self.copyWith(activeTable: value));
  });
}/// Create a copy of CurrentSessionContext
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ActiveMatchSummaryCopyWith<$Res>? get activeMatch {
    if (_self.activeMatch == null) {
    return null;
  }

  return $ActiveMatchSummaryCopyWith<$Res>(_self.activeMatch!, (value) {
    return _then(_self.copyWith(activeMatch: value));
  });
}
}

// dart format on
