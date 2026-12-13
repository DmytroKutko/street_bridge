// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'menu_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$MenuState {

 MenuStatus get status; String get displayName;/// Registered account (pill opens Options) vs guest (pill opens Account).
 bool get isRegistered; MenuConnectionStatus get connectionStatus; String get appVersion; TableLobby? get activeTable; ActiveMatchSummary? get activeMatch; TableInvite? get incomingInvite; String? get navigateToTableId; bool get isOptionsOpen; String? get toastMessage; Failure? get failure;
/// Create a copy of MenuState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MenuStateCopyWith<MenuState> get copyWith => _$MenuStateCopyWithImpl<MenuState>(this as MenuState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MenuState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MenuState&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.displayName, _this.displayName) || other.displayName == _this.displayName)&&(identical(other.isRegistered, _this.isRegistered) || other.isRegistered == _this.isRegistered)&&(identical(other.connectionStatus, _this.connectionStatus) || other.connectionStatus == _this.connectionStatus)&&(identical(other.appVersion, _this.appVersion) || other.appVersion == _this.appVersion)&&(identical(other.activeTable, _this.activeTable) || other.activeTable == _this.activeTable)&&(identical(other.activeMatch, _this.activeMatch) || other.activeMatch == _this.activeMatch)&&(identical(other.incomingInvite, _this.incomingInvite) || other.incomingInvite == _this.incomingInvite)&&(identical(other.navigateToTableId, _this.navigateToTableId) || other.navigateToTableId == _this.navigateToTableId)&&(identical(other.isOptionsOpen, _this.isOptionsOpen) || other.isOptionsOpen == _this.isOptionsOpen)&&(identical(other.toastMessage, _this.toastMessage) || other.toastMessage == _this.toastMessage)&&(identical(other.failure, _this.failure) || other.failure == _this.failure));
}


@override
int get hashCode {
  final _this = this as MenuState;
  return Object.hash(runtimeType,_this.status,_this.displayName,_this.isRegistered,_this.connectionStatus,_this.appVersion,_this.activeTable,_this.activeMatch,_this.incomingInvite,_this.navigateToTableId,_this.isOptionsOpen,_this.toastMessage,_this.failure);
}

@override
String toString() {
  final _this = this as MenuState;
  return 'MenuState(status: ${_this.status}, displayName: ${_this.displayName}, isRegistered: ${_this.isRegistered}, connectionStatus: ${_this.connectionStatus}, appVersion: ${_this.appVersion}, activeTable: ${_this.activeTable}, activeMatch: ${_this.activeMatch}, incomingInvite: ${_this.incomingInvite}, navigateToTableId: ${_this.navigateToTableId}, isOptionsOpen: ${_this.isOptionsOpen}, toastMessage: ${_this.toastMessage}, failure: ${_this.failure})';
}


}

/// @nodoc
abstract mixin class $MenuStateCopyWith<$Res>  {
  factory $MenuStateCopyWith(MenuState value, $Res Function(MenuState) _then) = _$MenuStateCopyWithImpl;
@useResult
$Res call({
 MenuStatus status, String displayName, bool isRegistered, MenuConnectionStatus connectionStatus, String appVersion, TableLobby? activeTable, ActiveMatchSummary? activeMatch, TableInvite? incomingInvite, String? navigateToTableId, bool isOptionsOpen, String? toastMessage, Failure? failure
});


$TableLobbyCopyWith<$Res>? get activeTable;$ActiveMatchSummaryCopyWith<$Res>? get activeMatch;$TableInviteCopyWith<$Res>? get incomingInvite;

}
/// @nodoc
class _$MenuStateCopyWithImpl<$Res>
    implements $MenuStateCopyWith<$Res> {
  _$MenuStateCopyWithImpl(this._self, this._then);

  final MenuState _self;
  final $Res Function(MenuState) _then;

/// Create a copy of MenuState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? displayName = null,Object? isRegistered = null,Object? connectionStatus = null,Object? appVersion = null,Object? activeTable = freezed,Object? activeMatch = freezed,Object? incomingInvite = freezed,Object? navigateToTableId = freezed,Object? isOptionsOpen = null,Object? toastMessage = freezed,Object? failure = freezed,}) {
  return _then(MenuState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as MenuStatus,displayName: null == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String,isRegistered: null == isRegistered ? _self.isRegistered : isRegistered // ignore: cast_nullable_to_non_nullable
as bool,connectionStatus: null == connectionStatus ? _self.connectionStatus : connectionStatus // ignore: cast_nullable_to_non_nullable
as MenuConnectionStatus,appVersion: null == appVersion ? _self.appVersion : appVersion // ignore: cast_nullable_to_non_nullable
as String,activeTable: freezed == activeTable ? _self.activeTable : activeTable // ignore: cast_nullable_to_non_nullable
as TableLobby?,activeMatch: freezed == activeMatch ? _self.activeMatch : activeMatch // ignore: cast_nullable_to_non_nullable
as ActiveMatchSummary?,incomingInvite: freezed == incomingInvite ? _self.incomingInvite : incomingInvite // ignore: cast_nullable_to_non_nullable
as TableInvite?,navigateToTableId: freezed == navigateToTableId ? _self.navigateToTableId : navigateToTableId // ignore: cast_nullable_to_non_nullable
as String?,isOptionsOpen: null == isOptionsOpen ? _self.isOptionsOpen : isOptionsOpen // ignore: cast_nullable_to_non_nullable
as bool,toastMessage: freezed == toastMessage ? _self.toastMessage : toastMessage // ignore: cast_nullable_to_non_nullable
as String?,failure: freezed == failure ? _self.failure : failure // ignore: cast_nullable_to_non_nullable
as Failure?,
  ));
}
/// Create a copy of MenuState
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
}/// Create a copy of MenuState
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
}/// Create a copy of MenuState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TableInviteCopyWith<$Res>? get incomingInvite {
    if (_self.incomingInvite == null) {
    return null;
  }

  return $TableInviteCopyWith<$Res>(_self.incomingInvite!, (value) {
    return _then(_self.copyWith(incomingInvite: value));
  });
}
}


/// Adds pattern-matching-related methods to [MenuState].
extension MenuStatePatterns on MenuState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MenuState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MenuState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MenuState value)  $default,){
final _that = this;
switch (_that) {
case _MenuState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MenuState value)?  $default,){
final _that = this;
switch (_that) {
case _MenuState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( MenuStatus status,  String displayName,  bool isRegistered,  MenuConnectionStatus connectionStatus,  String appVersion,  TableLobby? activeTable,  ActiveMatchSummary? activeMatch,  TableInvite? incomingInvite,  String? navigateToTableId,  bool isOptionsOpen,  String? toastMessage,  Failure? failure)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MenuState() when $default != null:
return $default(_that.status,_that.displayName,_that.isRegistered,_that.connectionStatus,_that.appVersion,_that.activeTable,_that.activeMatch,_that.incomingInvite,_that.navigateToTableId,_that.isOptionsOpen,_that.toastMessage,_that.failure);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( MenuStatus status,  String displayName,  bool isRegistered,  MenuConnectionStatus connectionStatus,  String appVersion,  TableLobby? activeTable,  ActiveMatchSummary? activeMatch,  TableInvite? incomingInvite,  String? navigateToTableId,  bool isOptionsOpen,  String? toastMessage,  Failure? failure)  $default,) {final _that = this;
switch (_that) {
case _MenuState():
return $default(_that.status,_that.displayName,_that.isRegistered,_that.connectionStatus,_that.appVersion,_that.activeTable,_that.activeMatch,_that.incomingInvite,_that.navigateToTableId,_that.isOptionsOpen,_that.toastMessage,_that.failure);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( MenuStatus status,  String displayName,  bool isRegistered,  MenuConnectionStatus connectionStatus,  String appVersion,  TableLobby? activeTable,  ActiveMatchSummary? activeMatch,  TableInvite? incomingInvite,  String? navigateToTableId,  bool isOptionsOpen,  String? toastMessage,  Failure? failure)?  $default,) {final _that = this;
switch (_that) {
case _MenuState() when $default != null:
return $default(_that.status,_that.displayName,_that.isRegistered,_that.connectionStatus,_that.appVersion,_that.activeTable,_that.activeMatch,_that.incomingInvite,_that.navigateToTableId,_that.isOptionsOpen,_that.toastMessage,_that.failure);case _:
  return null;

}
}

}

/// @nodoc


class _MenuState extends MenuState {
  const _MenuState({this.status = MenuStatus.initial, this.displayName = 'Guest_----', this.isRegistered = false, this.connectionStatus = MenuConnectionStatus.reconnecting, this.appVersion = 'v1.0.0', this.activeTable, this.activeMatch, this.incomingInvite, this.navigateToTableId, this.isOptionsOpen = false, this.toastMessage, this.failure}): super._();
  

@override@JsonKey() final  MenuStatus status;
@override@JsonKey() final  String displayName;
/// Registered account (pill opens Options) vs guest (pill opens Account).
@override@JsonKey() final  bool isRegistered;
@override@JsonKey() final  MenuConnectionStatus connectionStatus;
@override@JsonKey() final  String appVersion;
@override final  TableLobby? activeTable;
@override final  ActiveMatchSummary? activeMatch;
@override final  TableInvite? incomingInvite;
@override final  String? navigateToTableId;
@override@JsonKey() final  bool isOptionsOpen;
@override final  String? toastMessage;
@override final  Failure? failure;

/// Create a copy of MenuState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MenuStateCopyWith<_MenuState> get copyWith => __$MenuStateCopyWithImpl<_MenuState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MenuState&&(identical(other.status, status) || other.status == status)&&(identical(other.displayName, displayName) || other.displayName == displayName)&&(identical(other.isRegistered, isRegistered) || other.isRegistered == isRegistered)&&(identical(other.connectionStatus, connectionStatus) || other.connectionStatus == connectionStatus)&&(identical(other.appVersion, appVersion) || other.appVersion == appVersion)&&(identical(other.activeTable, activeTable) || other.activeTable == activeTable)&&(identical(other.activeMatch, activeMatch) || other.activeMatch == activeMatch)&&(identical(other.incomingInvite, incomingInvite) || other.incomingInvite == incomingInvite)&&(identical(other.navigateToTableId, navigateToTableId) || other.navigateToTableId == navigateToTableId)&&(identical(other.isOptionsOpen, isOptionsOpen) || other.isOptionsOpen == isOptionsOpen)&&(identical(other.toastMessage, toastMessage) || other.toastMessage == toastMessage)&&(identical(other.failure, failure) || other.failure == failure));
}


@override
int get hashCode {
    return Object.hash(runtimeType,status,displayName,isRegistered,connectionStatus,appVersion,activeTable,activeMatch,incomingInvite,navigateToTableId,isOptionsOpen,toastMessage,failure);
}

@override
String toString() {
    return 'MenuState(status: $status, displayName: $displayName, isRegistered: $isRegistered, connectionStatus: $connectionStatus, appVersion: $appVersion, activeTable: $activeTable, activeMatch: $activeMatch, incomingInvite: $incomingInvite, navigateToTableId: $navigateToTableId, isOptionsOpen: $isOptionsOpen, toastMessage: $toastMessage, failure: $failure)';
}


}

/// @nodoc
abstract mixin class _$MenuStateCopyWith<$Res> implements $MenuStateCopyWith<$Res> {
  factory _$MenuStateCopyWith(_MenuState value, $Res Function(_MenuState) _then) = __$MenuStateCopyWithImpl;
@override @useResult
$Res call({
 MenuStatus status, String displayName, bool isRegistered, MenuConnectionStatus connectionStatus, String appVersion, TableLobby? activeTable, ActiveMatchSummary? activeMatch, TableInvite? incomingInvite, String? navigateToTableId, bool isOptionsOpen, String? toastMessage, Failure? failure
});


@override $TableLobbyCopyWith<$Res>? get activeTable;@override $ActiveMatchSummaryCopyWith<$Res>? get activeMatch;@override $TableInviteCopyWith<$Res>? get incomingInvite;

}
/// @nodoc
class __$MenuStateCopyWithImpl<$Res>
    implements _$MenuStateCopyWith<$Res> {
  __$MenuStateCopyWithImpl(this._self, this._then);

  final _MenuState _self;
  final $Res Function(_MenuState) _then;

/// Create a copy of MenuState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? displayName = null,Object? isRegistered = null,Object? connectionStatus = null,Object? appVersion = null,Object? activeTable = freezed,Object? activeMatch = freezed,Object? incomingInvite = freezed,Object? navigateToTableId = freezed,Object? isOptionsOpen = null,Object? toastMessage = freezed,Object? failure = freezed,}) {
  return _then(_MenuState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as MenuStatus,displayName: null == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String,isRegistered: null == isRegistered ? _self.isRegistered : isRegistered // ignore: cast_nullable_to_non_nullable
as bool,connectionStatus: null == connectionStatus ? _self.connectionStatus : connectionStatus // ignore: cast_nullable_to_non_nullable
as MenuConnectionStatus,appVersion: null == appVersion ? _self.appVersion : appVersion // ignore: cast_nullable_to_non_nullable
as String,activeTable: freezed == activeTable ? _self.activeTable : activeTable // ignore: cast_nullable_to_non_nullable
as TableLobby?,activeMatch: freezed == activeMatch ? _self.activeMatch : activeMatch // ignore: cast_nullable_to_non_nullable
as ActiveMatchSummary?,incomingInvite: freezed == incomingInvite ? _self.incomingInvite : incomingInvite // ignore: cast_nullable_to_non_nullable
as TableInvite?,navigateToTableId: freezed == navigateToTableId ? _self.navigateToTableId : navigateToTableId // ignore: cast_nullable_to_non_nullable
as String?,isOptionsOpen: null == isOptionsOpen ? _self.isOptionsOpen : isOptionsOpen // ignore: cast_nullable_to_non_nullable
as bool,toastMessage: freezed == toastMessage ? _self.toastMessage : toastMessage // ignore: cast_nullable_to_non_nullable
as String?,failure: freezed == failure ? _self.failure : failure // ignore: cast_nullable_to_non_nullable
as Failure?,
  ));
}

/// Create a copy of MenuState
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
}/// Create a copy of MenuState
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
}/// Create a copy of MenuState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TableInviteCopyWith<$Res>? get incomingInvite {
    if (_self.incomingInvite == null) {
    return null;
  }

  return $TableInviteCopyWith<$Res>(_self.incomingInvite!, (value) {
    return _then(_self.copyWith(incomingInvite: value));
  });
}
}

// dart format on
