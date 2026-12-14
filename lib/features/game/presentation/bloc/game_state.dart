import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/features/game/domain/entities/draft_turn_state.dart';
import 'package:street_bridge/features/game/domain/entities/multiplayer_player_view.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';

part 'game_state.freezed.dart';

/// Lifecycle states of an active multiplayer match managed by `GameBloc`.
enum GameStatus {
  initial,
  loading,
  active,
  paused,
  finished,
  abortedToLobby,
  tableClosed,
  failure,
}

/// Why `GameBloc` ignored a tap or move request; the UI shows a short hint.
enum GameInputRejection {
  /// A move is still being submitted (the server has not answered yet).
  moveInFlight,

  /// It is another player's turn (or the match is not running).
  notYourTurn,

  /// The Jack suit picker is open and must be answered first.
  suitPickerOpen,
}

/// Translation key of the hint shown for an ignored tap or move request.
String inputRejectionKey(GameInputRejection reason) => switch (reason) {
  GameInputRejection.moveInFlight => 'game.input_ignored.move_in_flight',
  GameInputRejection.notYourTurn => 'game.input_ignored.not_your_turn',
  GameInputRejection.suitPickerOpen => 'game.input_ignored.suit_picker_open',
};

/// Single immutable state class emitted by `GameBloc`.
@freezed
abstract class GameState with _$GameState {
  const factory GameState({
    @Default(GameStatus.initial) GameStatus status,
    MultiplayerPlayerView? playerView,
    @Default(DraftTurnState()) DraftTurnState draftTurn,
    @Default(false) bool pendingSuitPicker,
    @Default(<TurnEvent>[]) List<TurnEvent> latestEvents,
    @Default(0) int eventBatchId,

    /// Most recent card play of the current round, kept from the `events` the
    /// backend returns with moves, bot ticks and `turn_resolved` broadcasts.
    CardsPlayedEvent? lastPlayedMove,

    /// True while the non-blocking «Last move» panel near the discard pile is
    /// open (toggled by tapping the top discard card).
    @Default(false) bool isLastMoveVisible,
    RoundEndedEvent? roundSummary,
    @Default(false) bool isNetworkUnstable,
    @Default(false) bool isSubmittingMove,
    @Default(0) int pauseRemainingSeconds,
    @Default(false) bool isConfirmingRoundContinue,
    @Default(0) int roundContinueRemainingSeconds,

    /// Translation key of a one-shot snackbar message.
    String? toastMessage,
    GameInputRejection? inputRejection,
    Failure? failure,
    String? abortedReason,
    @Default(<String>[]) List<String> removedUserIds,
    String? nextMatchId,
    @Default(<String>{}) Set<String> presentUserIds,
  }) = _GameState;

  const GameState._();

  /// True when the match is actively running and it is the local player's turn.
  bool get isMyTurn => playerView?.isMyTurn ?? false;

  /// True when the local player can legally draw from the deck right now.
  bool get canDraw => (playerView?.canDraw ?? false) && !isSubmittingMove;

  /// True when the local player can legally pass after drawing right now.
  bool get canPass =>
      (playerView?.canPass ?? false) &&
      draftTurn.selectedCards.isEmpty &&
      !isSubmittingMove;

  /// True while the round results gate waits for Continue confirmations.
  bool get isAwaitingRoundContinue =>
      playerView?.view.isAwaitingRoundContinue ?? false;

  /// True once the local seat confirmed the current round results.
  bool get hasConfirmedRoundContinue {
    final view = playerView?.view;
    final gate = view?.roundContinue;
    if (view == null || gate == null) return false;
    return gate.confirmedSeatIndices.contains(view.viewerSeatIndex);
  }

  /// True when the local player is seat 0 (table host).
  bool get isViewerHost => playerView?.isViewerHost ?? false;

  /// [lastPlayedMove] when it still explains the top discard card, otherwise
  /// null (e.g. after a reconnect that skipped the play's events).
  CardsPlayedEvent? get lastMoveOnDiscard {
    final move = lastPlayedMove;
    final top = playerView?.view.topDiscardCard;
    if (move == null || top == null || move.cards.isEmpty) return null;
    return move.cards.last == top ? move : null;
  }

  /// Active match ID if loaded.
  String? get matchId => playerView?.matchId;

  /// Active table ID if loaded.
  String? get tableId => playerView?.tableId;
}
