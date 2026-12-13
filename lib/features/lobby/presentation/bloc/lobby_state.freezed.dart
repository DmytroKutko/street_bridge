// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'lobby_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$LobbyState {

 LobbyStatus get status; TableLobby? get lobby; String? get currentUserId; String get searchDigits; List<PlayerSearchResult> get searchResults; bool get isSearching; bool get isPickerOpen; bool get isSubmittingAction; String? get startedMatchId; String? get closedReason; bool get wasKicked; String? get declinedByDisplayName;/// True after the first bot ever was added on this device, until the
/// one-time "Playing with bots" notice is dismissed.
 bool get showBotsNotice; Failure? get failure;
/// Create a copy of LobbyState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LobbyStateCopyWith<LobbyState> get copyWith => _$LobbyStateCopyWithImpl<LobbyState>(this as LobbyState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as LobbyState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LobbyState&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.lobby, _this.lobby) || other.lobby == _this.lobby)&&(identical(other.currentUserId, _this.currentUserId) || other.currentUserId == _this.currentUserId)&&(identical(other.searchDigits, _this.searchDigits) || other.searchDigits == _this.searchDigits)&&const DeepCollectionEquality().equals(other.searchResults, _this.searchResults)&&(identical(other.isSearching, _this.isSearching) || other.isSearching == _this.isSearching)&&(identical(other.isPickerOpen, _this.isPickerOpen) || other.isPickerOpen == _this.isPickerOpen)&&(identical(other.isSubmittingAction, _this.isSubmittingAction) || other.isSubmittingAction == _this.isSubmittingAction)&&(identical(other.startedMatchId, _this.startedMatchId) || other.startedMatchId == _this.startedMatchId)&&(identical(other.closedReason, _this.closedReason) || other.closedReason == _this.closedReason)&&(identical(other.wasKicked, _this.wasKicked) || other.wasKicked == _this.wasKicked)&&(identical(other.declinedByDisplayName, _this.declinedByDisplayName) || other.declinedByDisplayName == _this.declinedByDisplayName)&&(identical(other.showBotsNotice, _this.showBotsNotice) || other.showBotsNotice == _this.showBotsNotice)&&(identical(other.failure, _this.failure) || other.failure == _this.failure));
}


@override
int get hashCode {
  final _this = this as LobbyState;
  return Object.hash(runtimeType,_this.status,_this.lobby,_this.currentUserId,_this.searchDigits,const DeepCollectionEquality().hash(_this.searchResults),_this.isSearching,_this.isPickerOpen,_this.isSubmittingAction,_this.startedMatchId,_this.closedReason,_this.wasKicked,_this.declinedByDisplayName,_this.showBotsNotice,_this.failure);
}

@override
String toString() {
  final _this = this as LobbyState;
  return 'LobbyState(status: ${_this.status}, lobby: ${_this.lobby}, currentUserId: ${_this.currentUserId}, searchDigits: ${_this.searchDigits}, searchResults: ${_this.searchResults}, isSearching: ${_this.isSearching}, isPickerOpen: ${_this.isPickerOpen}, isSubmittingAction: ${_this.isSubmittingAction}, startedMatchId: ${_this.startedMatchId}, closedReason: ${_this.closedReason}, wasKicked: ${_this.wasKicked}, declinedByDisplayName: ${_this.declinedByDisplayName}, showBotsNotice: ${_this.showBotsNotice}, failure: ${_this.failure})';
}


}

/// @nodoc
abstract mixin class $LobbyStateCopyWith<$Res>  {
  factory $LobbyStateCopyWith(LobbyState value, $Res Function(LobbyState) _then) = _$LobbyStateCopyWithImpl;
@useResult
$Res call({
 LobbyStatus status, TableLobby? lobby, String? currentUserId, String searchDigits, List<PlayerSearchResult> searchResults, bool isSearching, bool isPickerOpen, bool isSubmittingAction, String? startedMatchId, String? closedReason, bool wasKicked, String? declinedByDisplayName, bool showBotsNotice, Failure? failure
});


$TableLobbyCopyWith<$Res>? get lobby;

}
/// @nodoc
class _$LobbyStateCopyWithImpl<$Res>
    implements $LobbyStateCopyWith<$Res> {
  _$LobbyStateCopyWithImpl(this._self, this._then);

  final LobbyState _self;
  final $Res Function(LobbyState) _then;

/// Create a copy of LobbyState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? lobby = freezed,Object? currentUserId = freezed,Object? searchDigits = null,Object? searchResults = null,Object? isSearching = null,Object? isPickerOpen = null,Object? isSubmittingAction = null,Object? startedMatchId = freezed,Object? closedReason = freezed,Object? wasKicked = null,Object? declinedByDisplayName = freezed,Object? showBotsNotice = null,Object? failure = freezed,}) {
  return _then(LobbyState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as LobbyStatus,lobby: freezed == lobby ? _self.lobby : lobby // ignore: cast_nullable_to_non_nullable
as TableLobby?,currentUserId: freezed == currentUserId ? _self.currentUserId : currentUserId // ignore: cast_nullable_to_non_nullable
as String?,searchDigits: null == searchDigits ? _self.searchDigits : searchDigits // ignore: cast_nullable_to_non_nullable
as String,searchResults: null == searchResults ? _self.searchResults : searchResults // ignore: cast_nullable_to_non_nullable
as List<PlayerSearchResult>,isSearching: null == isSearching ? _self.isSearching : isSearching // ignore: cast_nullable_to_non_nullable
as bool,isPickerOpen: null == isPickerOpen ? _self.isPickerOpen : isPickerOpen // ignore: cast_nullable_to_non_nullable
as bool,isSubmittingAction: null == isSubmittingAction ? _self.isSubmittingAction : isSubmittingAction // ignore: cast_nullable_to_non_nullable
as bool,startedMatchId: freezed == startedMatchId ? _self.startedMatchId : startedMatchId // ignore: cast_nullable_to_non_nullable
as String?,closedReason: freezed == closedReason ? _self.closedReason : closedReason // ignore: cast_nullable_to_non_nullable
as String?,wasKicked: null == wasKicked ? _self.wasKicked : wasKicked // ignore: cast_nullable_to_non_nullable
as bool,declinedByDisplayName: freezed == declinedByDisplayName ? _self.declinedByDisplayName : declinedByDisplayName // ignore: cast_nullable_to_non_nullable
as String?,showBotsNotice: null == showBotsNotice ? _self.showBotsNotice : showBotsNotice // ignore: cast_nullable_to_non_nullable
as bool,failure: freezed == failure ? _self.failure : failure // ignore: cast_nullable_to_non_nullable
as Failure?,
  ));
}
/// Create a copy of LobbyState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TableLobbyCopyWith<$Res>? get lobby {
    if (_self.lobby == null) {
    return null;
  }

  return $TableLobbyCopyWith<$Res>(_self.lobby!, (value) {
    return _then(_self.copyWith(lobby: value));
  });
}
}


/// Adds pattern-matching-related methods to [LobbyState].
extension LobbyStatePatterns on LobbyState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LobbyState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LobbyState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LobbyState value)  $default,){
final _that = this;
switch (_that) {
case _LobbyState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LobbyState value)?  $default,){
final _that = this;
switch (_that) {
case _LobbyState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( LobbyStatus status,  TableLobby? lobby,  String? currentUserId,  String searchDigits,  List<PlayerSearchResult> searchResults,  bool isSearching,  bool isPickerOpen,  bool isSubmittingAction,  String? startedMatchId,  String? closedReason,  bool wasKicked,  String? declinedByDisplayName,  bool showBotsNotice,  Failure? failure)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _LobbyState() when $default != null:
return $default(_that.status,_that.lobby,_that.currentUserId,_that.searchDigits,_that.searchResults,_that.isSearching,_that.isPickerOpen,_that.isSubmittingAction,_that.startedMatchId,_that.closedReason,_that.wasKicked,_that.declinedByDisplayName,_that.showBotsNotice,_that.failure);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( LobbyStatus status,  TableLobby? lobby,  String? currentUserId,  String searchDigits,  List<PlayerSearchResult> searchResults,  bool isSearching,  bool isPickerOpen,  bool isSubmittingAction,  String? startedMatchId,  String? closedReason,  bool wasKicked,  String? declinedByDisplayName,  bool showBotsNotice,  Failure? failure)  $default,) {final _that = this;
switch (_that) {
case _LobbyState():
return $default(_that.status,_that.lobby,_that.currentUserId,_that.searchDigits,_that.searchResults,_that.isSearching,_that.isPickerOpen,_that.isSubmittingAction,_that.startedMatchId,_that.closedReason,_that.wasKicked,_that.declinedByDisplayName,_that.showBotsNotice,_that.failure);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( LobbyStatus status,  TableLobby? lobby,  String? currentUserId,  String searchDigits,  List<PlayerSearchResult> searchResults,  bool isSearching,  bool isPickerOpen,  bool isSubmittingAction,  String? startedMatchId,  String? closedReason,  bool wasKicked,  String? declinedByDisplayName,  bool showBotsNotice,  Failure? failure)?  $default,) {final _that = this;
switch (_that) {
case _LobbyState() when $default != null:
return $default(_that.status,_that.lobby,_that.currentUserId,_that.searchDigits,_that.searchResults,_that.isSearching,_that.isPickerOpen,_that.isSubmittingAction,_that.startedMatchId,_that.closedReason,_that.wasKicked,_that.declinedByDisplayName,_that.showBotsNotice,_that.failure);case _:
  return null;

}
}

}

/// @nodoc


class _LobbyState extends LobbyState {
  const _LobbyState({this.status = LobbyStatus.initial, this.lobby, this.currentUserId, this.searchDigits = '',  List<PlayerSearchResult> searchResults = const <PlayerSearchResult>[], this.isSearching = false, this.isPickerOpen = false, this.isSubmittingAction = false, this.startedMatchId, this.closedReason, this.wasKicked = false, this.declinedByDisplayName, this.showBotsNotice = false, this.failure}): _searchResults = searchResults,super._();
  

@override@JsonKey() final  LobbyStatus status;
@override final  TableLobby? lobby;
@override final  String? currentUserId;
@override@JsonKey() final  String searchDigits;
 final  List<PlayerSearchResult> _searchResults;
@override@JsonKey() List<PlayerSearchResult> get searchResults {
  if (_searchResults is EqualUnmodifiableListView) return _searchResults;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_searchResults);
}

@override@JsonKey() final  bool isSearching;
@override@JsonKey() final  bool isPickerOpen;
@override@JsonKey() final  bool isSubmittingAction;
@override final  String? startedMatchId;
@override final  String? closedReason;
@override@JsonKey() final  bool wasKicked;
@override final  String? declinedByDisplayName;
/// True after the first bot ever was added on this device, until the
/// one-time "Playing with bots" notice is dismissed.
@override@JsonKey() final  bool showBotsNotice;
@override final  Failure? failure;

/// Create a copy of LobbyState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LobbyStateCopyWith<_LobbyState> get copyWith => __$LobbyStateCopyWithImpl<_LobbyState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _LobbyState&&(identical(other.status, status) || other.status == status)&&(identical(other.lobby, lobby) || other.lobby == lobby)&&(identical(other.currentUserId, currentUserId) || other.currentUserId == currentUserId)&&(identical(other.searchDigits, searchDigits) || other.searchDigits == searchDigits)&&const DeepCollectionEquality().equals(other.searchResults, _searchResults)&&(identical(other.isSearching, isSearching) || other.isSearching == isSearching)&&(identical(other.isPickerOpen, isPickerOpen) || other.isPickerOpen == isPickerOpen)&&(identical(other.isSubmittingAction, isSubmittingAction) || other.isSubmittingAction == isSubmittingAction)&&(identical(other.startedMatchId, startedMatchId) || other.startedMatchId == startedMatchId)&&(identical(other.closedReason, closedReason) || other.closedReason == closedReason)&&(identical(other.wasKicked, wasKicked) || other.wasKicked == wasKicked)&&(identical(other.declinedByDisplayName, declinedByDisplayName) || other.declinedByDisplayName == declinedByDisplayName)&&(identical(other.showBotsNotice, showBotsNotice) || other.showBotsNotice == showBotsNotice)&&(identical(other.failure, failure) || other.failure == failure));
}


@override
int get hashCode {
    return Object.hash(runtimeType,status,lobby,currentUserId,searchDigits,const DeepCollectionEquality().hash(_searchResults),isSearching,isPickerOpen,isSubmittingAction,startedMatchId,closedReason,wasKicked,declinedByDisplayName,showBotsNotice,failure);
}

@override
String toString() {
    return 'LobbyState(status: $status, lobby: $lobby, currentUserId: $currentUserId, searchDigits: $searchDigits, searchResults: $searchResults, isSearching: $isSearching, isPickerOpen: $isPickerOpen, isSubmittingAction: $isSubmittingAction, startedMatchId: $startedMatchId, closedReason: $closedReason, wasKicked: $wasKicked, declinedByDisplayName: $declinedByDisplayName, showBotsNotice: $showBotsNotice, failure: $failure)';
}


}

/// @nodoc
abstract mixin class _$LobbyStateCopyWith<$Res> implements $LobbyStateCopyWith<$Res> {
  factory _$LobbyStateCopyWith(_LobbyState value, $Res Function(_LobbyState) _then) = __$LobbyStateCopyWithImpl;
@override @useResult
$Res call({
 LobbyStatus status, TableLobby? lobby, String? currentUserId, String searchDigits, List<PlayerSearchResult> searchResults, bool isSearching, bool isPickerOpen, bool isSubmittingAction, String? startedMatchId, String? closedReason, bool wasKicked, String? declinedByDisplayName, bool showBotsNotice, Failure? failure
});


@override $TableLobbyCopyWith<$Res>? get lobby;

}
/// @nodoc
class __$LobbyStateCopyWithImpl<$Res>
    implements _$LobbyStateCopyWith<$Res> {
  __$LobbyStateCopyWithImpl(this._self, this._then);

  final _LobbyState _self;
  final $Res Function(_LobbyState) _then;

/// Create a copy of LobbyState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? lobby = freezed,Object? currentUserId = freezed,Object? searchDigits = null,Object? searchResults = null,Object? isSearching = null,Object? isPickerOpen = null,Object? isSubmittingAction = null,Object? startedMatchId = freezed,Object? closedReason = freezed,Object? wasKicked = null,Object? declinedByDisplayName = freezed,Object? showBotsNotice = null,Object? failure = freezed,}) {
  return _then(_LobbyState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as LobbyStatus,lobby: freezed == lobby ? _self.lobby : lobby // ignore: cast_nullable_to_non_nullable
as TableLobby?,currentUserId: freezed == currentUserId ? _self.currentUserId : currentUserId // ignore: cast_nullable_to_non_nullable
as String?,searchDigits: null == searchDigits ? _self.searchDigits : searchDigits // ignore: cast_nullable_to_non_nullable
as String,searchResults: null == searchResults ? _self._searchResults : searchResults // ignore: cast_nullable_to_non_nullable
as List<PlayerSearchResult>,isSearching: null == isSearching ? _self.isSearching : isSearching // ignore: cast_nullable_to_non_nullable
as bool,isPickerOpen: null == isPickerOpen ? _self.isPickerOpen : isPickerOpen // ignore: cast_nullable_to_non_nullable
as bool,isSubmittingAction: null == isSubmittingAction ? _self.isSubmittingAction : isSubmittingAction // ignore: cast_nullable_to_non_nullable
as bool,startedMatchId: freezed == startedMatchId ? _self.startedMatchId : startedMatchId // ignore: cast_nullable_to_non_nullable
as String?,closedReason: freezed == closedReason ? _self.closedReason : closedReason // ignore: cast_nullable_to_non_nullable
as String?,wasKicked: null == wasKicked ? _self.wasKicked : wasKicked // ignore: cast_nullable_to_non_nullable
as bool,declinedByDisplayName: freezed == declinedByDisplayName ? _self.declinedByDisplayName : declinedByDisplayName // ignore: cast_nullable_to_non_nullable
as String?,showBotsNotice: null == showBotsNotice ? _self.showBotsNotice : showBotsNotice // ignore: cast_nullable_to_non_nullable
as bool,failure: freezed == failure ? _self.failure : failure // ignore: cast_nullable_to_non_nullable
as Failure?,
  ));
}

/// Create a copy of LobbyState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TableLobbyCopyWith<$Res>? get lobby {
    if (_self.lobby == null) {
    return null;
  }

  return $TableLobbyCopyWith<$Res>(_self.lobby!, (value) {
    return _then(_self.copyWith(lobby: value));
  });
}
}

// dart format on
