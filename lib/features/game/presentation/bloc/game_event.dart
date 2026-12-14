import 'package:equatable/equatable.dart';
import 'package:street_bridge/features/game/domain/entities/multiplayer_player_view.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';

/// Base sealed event hierarchy handled by `GameBloc`.
sealed class GameEvent extends Equatable {
  const GameEvent();

  @override
  List<Object?> get props => const [];
}

/// Initializes a match, fetches authoritative state, and subscribes to Realtime streams.
final class GameStarted extends GameEvent {
  const GameStarted({
    required this.tableId,
    required this.matchId,
    this.initialPlayerView,
  });

  final String tableId;
  final String matchId;
  final MultiplayerPlayerView? initialPlayerView;

  @override
  List<Object?> get props => [tableId, matchId, initialPlayerView];
}

/// Local player tapped a card in their fanned hand.
final class CardTapped extends GameEvent {
  const CardTapped(this.card);

  final PlayingCard card;

  @override
  List<Object?> get props => [card];
}

/// Clears all currently selected cards in the local draft sequence.
final class ClearDraftTapped extends GameEvent {
  const ClearDraftTapped();
}

/// Requests committing the drafted atomic sequence (or opens Jack suit picker).
final class CommitTurnRequested extends GameEvent {
  const CommitTurnRequested();
}

/// Confirms the declared suit after ending a drafted sequence with a Jack.
final class JackSuitSelected extends GameEvent {
  const JackSuitSelected(this.suit);

  final CardSuit suit;

  @override
  List<Object?> get props => [suit];
}

/// Dismisses the Jack suit picker modal without committing the turn.
final class JackSuitPickerDismissed extends GameEvent {
  const JackSuitPickerDismissed();
}

/// Draws a single card from the isometric draw deck.
final class DrawCardRequested extends GameEvent {
  const DrawCardRequested();
}

/// Passes the turn after having drawn a card.
final class PassTurnRequested extends GameEvent {
  const PassTurnRequested();
}

/// Presence reported [userId] left `table:<tableId>`, starting the 15s grace timer.
final class PresenceLeftDetected extends GameEvent {
  const PresenceLeftDetected(this.userId);

  final String userId;

  @override
  List<Object?> get props => [userId];
}

/// Presence reported [userId] rejoined `table:<tableId>`, cancelling any grace timer.
final class PresenceJoinedDetected extends GameEvent {
  const PresenceJoinedDetected(this.userId);

  final String userId;

  @override
  List<Object?> get props => [userId];
}

/// Fired once [userId]'s 15-second disconnect grace timer expires without rejoining.
final class PresenceGraceExpired extends GameEvent {
  const PresenceGraceExpired(this.userId);

  final String userId;

  @override
  List<Object?> get props => [userId];
}

/// 1-second countdown tick while match is paused.
final class PauseTicked extends GameEvent {
  const PauseTicked();
}

/// Aborts a paused match (`user_decision` or `disconnect_timeout`).
final class AbortMatchRequested extends GameEvent {
  const AbortMatchRequested({this.reason = 'user_decision'});

  final String reason;

  @override
  List<Object?> get props => [reason];
}

/// Reconnects and resumes a paused match via `POST /game/:matchId/resume`.
final class ResumeMatchRequested extends GameEvent {
  const ResumeMatchRequested();
}

/// Retries the last failed `GameStarted` load (fresh authoritative fetch).
final class GameRetryRequested extends GameEvent {
  const GameRetryRequested();
}

/// Confirms the round results (Continue) for the local seat on the server.
final class RoundContinueRequested extends GameEvent {
  const RoundContinueRequested();
}

/// One-second tick of the server-synced round results AFK countdown.
final class RoundContinueTicked extends GameEvent {
  const RoundContinueTicked();
}

/// Fires when a bot holding the turn at [stateVersion] should be nudged via
/// `POST /game/:matchId/bot-move` (host after 1 s, others after 3 s).
final class BotTurnTicked extends GameEvent {
  const BotTurnTicked(this.stateVersion);

  final int stateVersion;

  @override
  List<Object?> get props => [stateVersion];
}

/// Clears transient toast message after display.
final class ToastCleared extends GameEvent {
  const ToastCleared();
}

/// Clears the ignored-input hint after the UI showed it.
final class InputRejectionCleared extends GameEvent {
  const InputRejectionCleared();
}

/// Tap on the top discard card: opens or closes the «Last move» panel.
final class LastMoveToggled extends GameEvent {
  const LastMoveToggled();
}

/// Closes the «Last move» panel (its display time ran out).
final class LastMoveHidden extends GameEvent {
  const LastMoveHidden();
}
