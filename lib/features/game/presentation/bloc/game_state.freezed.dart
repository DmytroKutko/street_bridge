// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'game_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$GameState {

 GameStatus get status; MultiplayerPlayerView? get playerView; DraftTurnState get draftTurn; bool get pendingSuitPicker; List<TurnEvent> get latestEvents; int get eventBatchId;/// Most recent card play of the current round, kept from the `events` the
/// backend returns with moves, bot ticks and `turn_resolved` broadcasts.
 CardsPlayedEvent? get lastPlayedMove;/// True while the non-blocking «Last move» panel near the discard pile is
/// open (toggled by tapping the top discard card).
 bool get isLastMoveVisible; RoundEndedEvent? get roundSummary; bool get isNetworkUnstable; bool get isSubmittingMove; int get pauseRemainingSeconds; bool get isConfirmingRoundContinue; int get roundContinueRemainingSeconds;/// Translation key of a one-shot snackbar message.
 String? get toastMessage; GameInputRejection? get inputRejection; Failure? get failure; String? get abortedReason; List<String> get removedUserIds; String? get nextMatchId; Set<String> get presentUserIds;
/// Create a copy of GameState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GameStateCopyWith<GameState> get copyWith => _$GameStateCopyWithImpl<GameState>(this as GameState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as GameState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GameState&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.playerView, _this.playerView) || other.playerView == _this.playerView)&&(identical(other.draftTurn, _this.draftTurn) || other.draftTurn == _this.draftTurn)&&(identical(other.pendingSuitPicker, _this.pendingSuitPicker) || other.pendingSuitPicker == _this.pendingSuitPicker)&&const DeepCollectionEquality().equals(other.latestEvents, _this.latestEvents)&&(identical(other.eventBatchId, _this.eventBatchId) || other.eventBatchId == _this.eventBatchId)&&(identical(other.lastPlayedMove, _this.lastPlayedMove) || other.lastPlayedMove == _this.lastPlayedMove)&&(identical(other.isLastMoveVisible, _this.isLastMoveVisible) || other.isLastMoveVisible == _this.isLastMoveVisible)&&(identical(other.roundSummary, _this.roundSummary) || other.roundSummary == _this.roundSummary)&&(identical(other.isNetworkUnstable, _this.isNetworkUnstable) || other.isNetworkUnstable == _this.isNetworkUnstable)&&(identical(other.isSubmittingMove, _this.isSubmittingMove) || other.isSubmittingMove == _this.isSubmittingMove)&&(identical(other.pauseRemainingSeconds, _this.pauseRemainingSeconds) || other.pauseRemainingSeconds == _this.pauseRemainingSeconds)&&(identical(other.isConfirmingRoundContinue, _this.isConfirmingRoundContinue) || other.isConfirmingRoundContinue == _this.isConfirmingRoundContinue)&&(identical(other.roundContinueRemainingSeconds, _this.roundContinueRemainingSeconds) || other.roundContinueRemainingSeconds == _this.roundContinueRemainingSeconds)&&(identical(other.toastMessage, _this.toastMessage) || other.toastMessage == _this.toastMessage)&&(identical(other.inputRejection, _this.inputRejection) || other.inputRejection == _this.inputRejection)&&(identical(other.failure, _this.failure) || other.failure == _this.failure)&&(identical(other.abortedReason, _this.abortedReason) || other.abortedReason == _this.abortedReason)&&const DeepCollectionEquality().equals(other.removedUserIds, _this.removedUserIds)&&(identical(other.nextMatchId, _this.nextMatchId) || other.nextMatchId == _this.nextMatchId)&&const DeepCollectionEquality().equals(other.presentUserIds, _this.presentUserIds));
}


@override
int get hashCode {
  final _this = this as GameState;
  return Object.hashAll([runtimeType,_this.status,_this.playerView,_this.draftTurn,_this.pendingSuitPicker,const DeepCollectionEquality().hash(_this.latestEvents),_this.eventBatchId,_this.lastPlayedMove,_this.isLastMoveVisible,_this.roundSummary,_this.isNetworkUnstable,_this.isSubmittingMove,_this.pauseRemainingSeconds,_this.isConfirmingRoundContinue,_this.roundContinueRemainingSeconds,_this.toastMessage,_this.inputRejection,_this.failure,_this.abortedReason,const DeepCollectionEquality().hash(_this.removedUserIds),_this.nextMatchId,const DeepCollectionEquality().hash(_this.presentUserIds)]);
}

@override
String toString() {
  final _this = this as GameState;
  return 'GameState(status: ${_this.status}, playerView: ${_this.playerView}, draftTurn: ${_this.draftTurn}, pendingSuitPicker: ${_this.pendingSuitPicker}, latestEvents: ${_this.latestEvents}, eventBatchId: ${_this.eventBatchId}, lastPlayedMove: ${_this.lastPlayedMove}, isLastMoveVisible: ${_this.isLastMoveVisible}, roundSummary: ${_this.roundSummary}, isNetworkUnstable: ${_this.isNetworkUnstable}, isSubmittingMove: ${_this.isSubmittingMove}, pauseRemainingSeconds: ${_this.pauseRemainingSeconds}, isConfirmingRoundContinue: ${_this.isConfirmingRoundContinue}, roundContinueRemainingSeconds: ${_this.roundContinueRemainingSeconds}, toastMessage: ${_this.toastMessage}, inputRejection: ${_this.inputRejection}, failure: ${_this.failure}, abortedReason: ${_this.abortedReason}, removedUserIds: ${_this.removedUserIds}, nextMatchId: ${_this.nextMatchId}, presentUserIds: ${_this.presentUserIds})';
}


}

/// @nodoc
abstract mixin class $GameStateCopyWith<$Res>  {
  factory $GameStateCopyWith(GameState value, $Res Function(GameState) _then) = _$GameStateCopyWithImpl;
@useResult
$Res call({
 GameStatus status, MultiplayerPlayerView? playerView, DraftTurnState draftTurn, bool pendingSuitPicker, List<TurnEvent> latestEvents, int eventBatchId, CardsPlayedEvent? lastPlayedMove, bool isLastMoveVisible, RoundEndedEvent? roundSummary, bool isNetworkUnstable, bool isSubmittingMove, int pauseRemainingSeconds, bool isConfirmingRoundContinue, int roundContinueRemainingSeconds, String? toastMessage, GameInputRejection? inputRejection, Failure? failure, String? abortedReason, List<String> removedUserIds, String? nextMatchId, Set<String> presentUserIds
});


$MultiplayerPlayerViewCopyWith<$Res>? get playerView;$DraftTurnStateCopyWith<$Res> get draftTurn;

}
/// @nodoc
class _$GameStateCopyWithImpl<$Res>
    implements $GameStateCopyWith<$Res> {
  _$GameStateCopyWithImpl(this._self, this._then);

  final GameState _self;
  final $Res Function(GameState) _then;

/// Create a copy of GameState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? playerView = freezed,Object? draftTurn = null,Object? pendingSuitPicker = null,Object? latestEvents = null,Object? eventBatchId = null,Object? lastPlayedMove = freezed,Object? isLastMoveVisible = null,Object? roundSummary = freezed,Object? isNetworkUnstable = null,Object? isSubmittingMove = null,Object? pauseRemainingSeconds = null,Object? isConfirmingRoundContinue = null,Object? roundContinueRemainingSeconds = null,Object? toastMessage = freezed,Object? inputRejection = freezed,Object? failure = freezed,Object? abortedReason = freezed,Object? removedUserIds = null,Object? nextMatchId = freezed,Object? presentUserIds = null,}) {
  return _then(GameState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as GameStatus,playerView: freezed == playerView ? _self.playerView : playerView // ignore: cast_nullable_to_non_nullable
as MultiplayerPlayerView?,draftTurn: null == draftTurn ? _self.draftTurn : draftTurn // ignore: cast_nullable_to_non_nullable
as DraftTurnState,pendingSuitPicker: null == pendingSuitPicker ? _self.pendingSuitPicker : pendingSuitPicker // ignore: cast_nullable_to_non_nullable
as bool,latestEvents: null == latestEvents ? _self.latestEvents : latestEvents // ignore: cast_nullable_to_non_nullable
as List<TurnEvent>,eventBatchId: null == eventBatchId ? _self.eventBatchId : eventBatchId // ignore: cast_nullable_to_non_nullable
as int,lastPlayedMove: freezed == lastPlayedMove ? _self.lastPlayedMove : lastPlayedMove // ignore: cast_nullable_to_non_nullable
as CardsPlayedEvent?,isLastMoveVisible: null == isLastMoveVisible ? _self.isLastMoveVisible : isLastMoveVisible // ignore: cast_nullable_to_non_nullable
as bool,roundSummary: freezed == roundSummary ? _self.roundSummary : roundSummary // ignore: cast_nullable_to_non_nullable
as RoundEndedEvent?,isNetworkUnstable: null == isNetworkUnstable ? _self.isNetworkUnstable : isNetworkUnstable // ignore: cast_nullable_to_non_nullable
as bool,isSubmittingMove: null == isSubmittingMove ? _self.isSubmittingMove : isSubmittingMove // ignore: cast_nullable_to_non_nullable
as bool,pauseRemainingSeconds: null == pauseRemainingSeconds ? _self.pauseRemainingSeconds : pauseRemainingSeconds // ignore: cast_nullable_to_non_nullable
as int,isConfirmingRoundContinue: null == isConfirmingRoundContinue ? _self.isConfirmingRoundContinue : isConfirmingRoundContinue // ignore: cast_nullable_to_non_nullable
as bool,roundContinueRemainingSeconds: null == roundContinueRemainingSeconds ? _self.roundContinueRemainingSeconds : roundContinueRemainingSeconds // ignore: cast_nullable_to_non_nullable
as int,toastMessage: freezed == toastMessage ? _self.toastMessage : toastMessage // ignore: cast_nullable_to_non_nullable
as String?,inputRejection: freezed == inputRejection ? _self.inputRejection : inputRejection // ignore: cast_nullable_to_non_nullable
as GameInputRejection?,failure: freezed == failure ? _self.failure : failure // ignore: cast_nullable_to_non_nullable
as Failure?,abortedReason: freezed == abortedReason ? _self.abortedReason : abortedReason // ignore: cast_nullable_to_non_nullable
as String?,removedUserIds: null == removedUserIds ? _self.removedUserIds : removedUserIds // ignore: cast_nullable_to_non_nullable
as List<String>,nextMatchId: freezed == nextMatchId ? _self.nextMatchId : nextMatchId // ignore: cast_nullable_to_non_nullable
as String?,presentUserIds: null == presentUserIds ? _self.presentUserIds : presentUserIds // ignore: cast_nullable_to_non_nullable
as Set<String>,
  ));
}
/// Create a copy of GameState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MultiplayerPlayerViewCopyWith<$Res>? get playerView {
    if (_self.playerView == null) {
    return null;
  }

  return $MultiplayerPlayerViewCopyWith<$Res>(_self.playerView!, (value) {
    return _then(_self.copyWith(playerView: value));
  });
}/// Create a copy of GameState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$DraftTurnStateCopyWith<$Res> get draftTurn {
  
  return $DraftTurnStateCopyWith<$Res>(_self.draftTurn, (value) {
    return _then(_self.copyWith(draftTurn: value));
  });
}
}


/// Adds pattern-matching-related methods to [GameState].
extension GameStatePatterns on GameState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _GameState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _GameState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _GameState value)  $default,){
final _that = this;
switch (_that) {
case _GameState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _GameState value)?  $default,){
final _that = this;
switch (_that) {
case _GameState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( GameStatus status,  MultiplayerPlayerView? playerView,  DraftTurnState draftTurn,  bool pendingSuitPicker,  List<TurnEvent> latestEvents,  int eventBatchId,  CardsPlayedEvent? lastPlayedMove,  bool isLastMoveVisible,  RoundEndedEvent? roundSummary,  bool isNetworkUnstable,  bool isSubmittingMove,  int pauseRemainingSeconds,  bool isConfirmingRoundContinue,  int roundContinueRemainingSeconds,  String? toastMessage,  GameInputRejection? inputRejection,  Failure? failure,  String? abortedReason,  List<String> removedUserIds,  String? nextMatchId,  Set<String> presentUserIds)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _GameState() when $default != null:
return $default(_that.status,_that.playerView,_that.draftTurn,_that.pendingSuitPicker,_that.latestEvents,_that.eventBatchId,_that.lastPlayedMove,_that.isLastMoveVisible,_that.roundSummary,_that.isNetworkUnstable,_that.isSubmittingMove,_that.pauseRemainingSeconds,_that.isConfirmingRoundContinue,_that.roundContinueRemainingSeconds,_that.toastMessage,_that.inputRejection,_that.failure,_that.abortedReason,_that.removedUserIds,_that.nextMatchId,_that.presentUserIds);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( GameStatus status,  MultiplayerPlayerView? playerView,  DraftTurnState draftTurn,  bool pendingSuitPicker,  List<TurnEvent> latestEvents,  int eventBatchId,  CardsPlayedEvent? lastPlayedMove,  bool isLastMoveVisible,  RoundEndedEvent? roundSummary,  bool isNetworkUnstable,  bool isSubmittingMove,  int pauseRemainingSeconds,  bool isConfirmingRoundContinue,  int roundContinueRemainingSeconds,  String? toastMessage,  GameInputRejection? inputRejection,  Failure? failure,  String? abortedReason,  List<String> removedUserIds,  String? nextMatchId,  Set<String> presentUserIds)  $default,) {final _that = this;
switch (_that) {
case _GameState():
return $default(_that.status,_that.playerView,_that.draftTurn,_that.pendingSuitPicker,_that.latestEvents,_that.eventBatchId,_that.lastPlayedMove,_that.isLastMoveVisible,_that.roundSummary,_that.isNetworkUnstable,_that.isSubmittingMove,_that.pauseRemainingSeconds,_that.isConfirmingRoundContinue,_that.roundContinueRemainingSeconds,_that.toastMessage,_that.inputRejection,_that.failure,_that.abortedReason,_that.removedUserIds,_that.nextMatchId,_that.presentUserIds);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( GameStatus status,  MultiplayerPlayerView? playerView,  DraftTurnState draftTurn,  bool pendingSuitPicker,  List<TurnEvent> latestEvents,  int eventBatchId,  CardsPlayedEvent? lastPlayedMove,  bool isLastMoveVisible,  RoundEndedEvent? roundSummary,  bool isNetworkUnstable,  bool isSubmittingMove,  int pauseRemainingSeconds,  bool isConfirmingRoundContinue,  int roundContinueRemainingSeconds,  String? toastMessage,  GameInputRejection? inputRejection,  Failure? failure,  String? abortedReason,  List<String> removedUserIds,  String? nextMatchId,  Set<String> presentUserIds)?  $default,) {final _that = this;
switch (_that) {
case _GameState() when $default != null:
return $default(_that.status,_that.playerView,_that.draftTurn,_that.pendingSuitPicker,_that.latestEvents,_that.eventBatchId,_that.lastPlayedMove,_that.isLastMoveVisible,_that.roundSummary,_that.isNetworkUnstable,_that.isSubmittingMove,_that.pauseRemainingSeconds,_that.isConfirmingRoundContinue,_that.roundContinueRemainingSeconds,_that.toastMessage,_that.inputRejection,_that.failure,_that.abortedReason,_that.removedUserIds,_that.nextMatchId,_that.presentUserIds);case _:
  return null;

}
}

}

/// @nodoc


class _GameState extends GameState {
  const _GameState({this.status = GameStatus.initial, this.playerView, this.draftTurn = const DraftTurnState(), this.pendingSuitPicker = false,  List<TurnEvent> latestEvents = const <TurnEvent>[], this.eventBatchId = 0, this.lastPlayedMove, this.isLastMoveVisible = false, this.roundSummary, this.isNetworkUnstable = false, this.isSubmittingMove = false, this.pauseRemainingSeconds = 0, this.isConfirmingRoundContinue = false, this.roundContinueRemainingSeconds = 0, this.toastMessage, this.inputRejection, this.failure, this.abortedReason,  List<String> removedUserIds = const <String>[], this.nextMatchId,  Set<String> presentUserIds = const <String>{}}): _latestEvents = latestEvents,_removedUserIds = removedUserIds,_presentUserIds = presentUserIds,super._();
  

@override@JsonKey() final  GameStatus status;
@override final  MultiplayerPlayerView? playerView;
@override@JsonKey() final  DraftTurnState draftTurn;
@override@JsonKey() final  bool pendingSuitPicker;
 final  List<TurnEvent> _latestEvents;
@override@JsonKey() List<TurnEvent> get latestEvents {
  if (_latestEvents is EqualUnmodifiableListView) return _latestEvents;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_latestEvents);
}

@override@JsonKey() final  int eventBatchId;
/// Most recent card play of the current round, kept from the `events` the
/// backend returns with moves, bot ticks and `turn_resolved` broadcasts.
@override final  CardsPlayedEvent? lastPlayedMove;
/// True while the non-blocking «Last move» panel near the discard pile is
/// open (toggled by tapping the top discard card).
@override@JsonKey() final  bool isLastMoveVisible;
@override final  RoundEndedEvent? roundSummary;
@override@JsonKey() final  bool isNetworkUnstable;
@override@JsonKey() final  bool isSubmittingMove;
@override@JsonKey() final  int pauseRemainingSeconds;
@override@JsonKey() final  bool isConfirmingRoundContinue;
@override@JsonKey() final  int roundContinueRemainingSeconds;
/// Translation key of a one-shot snackbar message.
@override final  String? toastMessage;
@override final  GameInputRejection? inputRejection;
@override final  Failure? failure;
@override final  String? abortedReason;
 final  List<String> _removedUserIds;
@override@JsonKey() List<String> get removedUserIds {
  if (_removedUserIds is EqualUnmodifiableListView) return _removedUserIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_removedUserIds);
}

@override final  String? nextMatchId;
 final  Set<String> _presentUserIds;
@override@JsonKey() Set<String> get presentUserIds {
  if (_presentUserIds is EqualUnmodifiableSetView) return _presentUserIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_presentUserIds);
}


/// Create a copy of GameState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GameStateCopyWith<_GameState> get copyWith => __$GameStateCopyWithImpl<_GameState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GameState&&(identical(other.status, status) || other.status == status)&&(identical(other.playerView, playerView) || other.playerView == playerView)&&(identical(other.draftTurn, draftTurn) || other.draftTurn == draftTurn)&&(identical(other.pendingSuitPicker, pendingSuitPicker) || other.pendingSuitPicker == pendingSuitPicker)&&const DeepCollectionEquality().equals(other.latestEvents, _latestEvents)&&(identical(other.eventBatchId, eventBatchId) || other.eventBatchId == eventBatchId)&&(identical(other.lastPlayedMove, lastPlayedMove) || other.lastPlayedMove == lastPlayedMove)&&(identical(other.isLastMoveVisible, isLastMoveVisible) || other.isLastMoveVisible == isLastMoveVisible)&&(identical(other.roundSummary, roundSummary) || other.roundSummary == roundSummary)&&(identical(other.isNetworkUnstable, isNetworkUnstable) || other.isNetworkUnstable == isNetworkUnstable)&&(identical(other.isSubmittingMove, isSubmittingMove) || other.isSubmittingMove == isSubmittingMove)&&(identical(other.pauseRemainingSeconds, pauseRemainingSeconds) || other.pauseRemainingSeconds == pauseRemainingSeconds)&&(identical(other.isConfirmingRoundContinue, isConfirmingRoundContinue) || other.isConfirmingRoundContinue == isConfirmingRoundContinue)&&(identical(other.roundContinueRemainingSeconds, roundContinueRemainingSeconds) || other.roundContinueRemainingSeconds == roundContinueRemainingSeconds)&&(identical(other.toastMessage, toastMessage) || other.toastMessage == toastMessage)&&(identical(other.inputRejection, inputRejection) || other.inputRejection == inputRejection)&&(identical(other.failure, failure) || other.failure == failure)&&(identical(other.abortedReason, abortedReason) || other.abortedReason == abortedReason)&&const DeepCollectionEquality().equals(other.removedUserIds, _removedUserIds)&&(identical(other.nextMatchId, nextMatchId) || other.nextMatchId == nextMatchId)&&const DeepCollectionEquality().equals(other.presentUserIds, _presentUserIds));
}


@override
int get hashCode {
    return Object.hashAll([runtimeType,status,playerView,draftTurn,pendingSuitPicker,const DeepCollectionEquality().hash(_latestEvents),eventBatchId,lastPlayedMove,isLastMoveVisible,roundSummary,isNetworkUnstable,isSubmittingMove,pauseRemainingSeconds,isConfirmingRoundContinue,roundContinueRemainingSeconds,toastMessage,inputRejection,failure,abortedReason,const DeepCollectionEquality().hash(_removedUserIds),nextMatchId,const DeepCollectionEquality().hash(_presentUserIds)]);
}

@override
String toString() {
    return 'GameState(status: $status, playerView: $playerView, draftTurn: $draftTurn, pendingSuitPicker: $pendingSuitPicker, latestEvents: $latestEvents, eventBatchId: $eventBatchId, lastPlayedMove: $lastPlayedMove, isLastMoveVisible: $isLastMoveVisible, roundSummary: $roundSummary, isNetworkUnstable: $isNetworkUnstable, isSubmittingMove: $isSubmittingMove, pauseRemainingSeconds: $pauseRemainingSeconds, isConfirmingRoundContinue: $isConfirmingRoundContinue, roundContinueRemainingSeconds: $roundContinueRemainingSeconds, toastMessage: $toastMessage, inputRejection: $inputRejection, failure: $failure, abortedReason: $abortedReason, removedUserIds: $removedUserIds, nextMatchId: $nextMatchId, presentUserIds: $presentUserIds)';
}


}

/// @nodoc
abstract mixin class _$GameStateCopyWith<$Res> implements $GameStateCopyWith<$Res> {
  factory _$GameStateCopyWith(_GameState value, $Res Function(_GameState) _then) = __$GameStateCopyWithImpl;
@override @useResult
$Res call({
 GameStatus status, MultiplayerPlayerView? playerView, DraftTurnState draftTurn, bool pendingSuitPicker, List<TurnEvent> latestEvents, int eventBatchId, CardsPlayedEvent? lastPlayedMove, bool isLastMoveVisible, RoundEndedEvent? roundSummary, bool isNetworkUnstable, bool isSubmittingMove, int pauseRemainingSeconds, bool isConfirmingRoundContinue, int roundContinueRemainingSeconds, String? toastMessage, GameInputRejection? inputRejection, Failure? failure, String? abortedReason, List<String> removedUserIds, String? nextMatchId, Set<String> presentUserIds
});


@override $MultiplayerPlayerViewCopyWith<$Res>? get playerView;@override $DraftTurnStateCopyWith<$Res> get draftTurn;

}
/// @nodoc
class __$GameStateCopyWithImpl<$Res>
    implements _$GameStateCopyWith<$Res> {
  __$GameStateCopyWithImpl(this._self, this._then);

  final _GameState _self;
  final $Res Function(_GameState) _then;

/// Create a copy of GameState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? playerView = freezed,Object? draftTurn = null,Object? pendingSuitPicker = null,Object? latestEvents = null,Object? eventBatchId = null,Object? lastPlayedMove = freezed,Object? isLastMoveVisible = null,Object? roundSummary = freezed,Object? isNetworkUnstable = null,Object? isSubmittingMove = null,Object? pauseRemainingSeconds = null,Object? isConfirmingRoundContinue = null,Object? roundContinueRemainingSeconds = null,Object? toastMessage = freezed,Object? inputRejection = freezed,Object? failure = freezed,Object? abortedReason = freezed,Object? removedUserIds = null,Object? nextMatchId = freezed,Object? presentUserIds = null,}) {
  return _then(_GameState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as GameStatus,playerView: freezed == playerView ? _self.playerView : playerView // ignore: cast_nullable_to_non_nullable
as MultiplayerPlayerView?,draftTurn: null == draftTurn ? _self.draftTurn : draftTurn // ignore: cast_nullable_to_non_nullable
as DraftTurnState,pendingSuitPicker: null == pendingSuitPicker ? _self.pendingSuitPicker : pendingSuitPicker // ignore: cast_nullable_to_non_nullable
as bool,latestEvents: null == latestEvents ? _self._latestEvents : latestEvents // ignore: cast_nullable_to_non_nullable
as List<TurnEvent>,eventBatchId: null == eventBatchId ? _self.eventBatchId : eventBatchId // ignore: cast_nullable_to_non_nullable
as int,lastPlayedMove: freezed == lastPlayedMove ? _self.lastPlayedMove : lastPlayedMove // ignore: cast_nullable_to_non_nullable
as CardsPlayedEvent?,isLastMoveVisible: null == isLastMoveVisible ? _self.isLastMoveVisible : isLastMoveVisible // ignore: cast_nullable_to_non_nullable
as bool,roundSummary: freezed == roundSummary ? _self.roundSummary : roundSummary // ignore: cast_nullable_to_non_nullable
as RoundEndedEvent?,isNetworkUnstable: null == isNetworkUnstable ? _self.isNetworkUnstable : isNetworkUnstable // ignore: cast_nullable_to_non_nullable
as bool,isSubmittingMove: null == isSubmittingMove ? _self.isSubmittingMove : isSubmittingMove // ignore: cast_nullable_to_non_nullable
as bool,pauseRemainingSeconds: null == pauseRemainingSeconds ? _self.pauseRemainingSeconds : pauseRemainingSeconds // ignore: cast_nullable_to_non_nullable
as int,isConfirmingRoundContinue: null == isConfirmingRoundContinue ? _self.isConfirmingRoundContinue : isConfirmingRoundContinue // ignore: cast_nullable_to_non_nullable
as bool,roundContinueRemainingSeconds: null == roundContinueRemainingSeconds ? _self.roundContinueRemainingSeconds : roundContinueRemainingSeconds // ignore: cast_nullable_to_non_nullable
as int,toastMessage: freezed == toastMessage ? _self.toastMessage : toastMessage // ignore: cast_nullable_to_non_nullable
as String?,inputRejection: freezed == inputRejection ? _self.inputRejection : inputRejection // ignore: cast_nullable_to_non_nullable
as GameInputRejection?,failure: freezed == failure ? _self.failure : failure // ignore: cast_nullable_to_non_nullable
as Failure?,abortedReason: freezed == abortedReason ? _self.abortedReason : abortedReason // ignore: cast_nullable_to_non_nullable
as String?,removedUserIds: null == removedUserIds ? _self._removedUserIds : removedUserIds // ignore: cast_nullable_to_non_nullable
as List<String>,nextMatchId: freezed == nextMatchId ? _self.nextMatchId : nextMatchId // ignore: cast_nullable_to_non_nullable
as String?,presentUserIds: null == presentUserIds ? _self._presentUserIds : presentUserIds // ignore: cast_nullable_to_non_nullable
as Set<String>,
  ));
}

/// Create a copy of GameState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MultiplayerPlayerViewCopyWith<$Res>? get playerView {
    if (_self.playerView == null) {
    return null;
  }

  return $MultiplayerPlayerViewCopyWith<$Res>(_self.playerView!, (value) {
    return _then(_self.copyWith(playerView: value));
  });
}/// Create a copy of GameState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$DraftTurnStateCopyWith<$Res> get draftTurn {
  
  return $DraftTurnStateCopyWith<$Res>(_self.draftTurn, (value) {
    return _then(_self.copyWith(draftTurn: value));
  });
}
}

// dart format on
