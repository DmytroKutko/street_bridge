import 'package:fpdart/fpdart.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/network/realtime_connection_service.dart';
import 'package:street_bridge/features/game/domain/entities/game_realtime_event.dart';
import 'package:street_bridge/features/game/domain/entities/match_pause_state.dart';
import 'package:street_bridge/features/game/domain/entities/move_receipt.dart';
import 'package:street_bridge/features/game/domain/entities/multiplayer_player_view.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';

/// Authoritative multiplayer game repository bridging `/game/*` Edge Functions
/// and Supabase Realtime (`table:<tableId>` + `hand:<matchId>:<secret>`).
abstract interface class GameRepository {
  /// Server-clock-skew-aligned current UTC timestamp for pause countdowns.
  DateTime get estimatedServerNow;

  /// Fetches the caller's latest anti-cheat [MultiplayerPlayerView] and joins the hand channel.
  Future<Either<Failure, MultiplayerPlayerView>> getMatchState(String matchId);

  /// Submits an atomic ordered-card turn sequence with OCC & idempotency.
  Future<Either<Failure, MoveReceipt>> playTurn({
    required String matchId,
    required String moveId,
    required int expectedVersion,
    required List<PlayingCard> cards,
    CardSuit? declaredSuit,
  });

  /// Draws one card from the deck with OCC & idempotency.
  Future<Either<Failure, MoveReceipt>> drawCard({
    required String matchId,
    required String moveId,
    required int expectedVersion,
  });

  /// Passes the active turn after drawing with OCC & idempotency.
  Future<Either<Failure, MoveReceipt>> passTurn({
    required String matchId,
    required String moveId,
    required int expectedVersion,
  });

  /// Asks the server to play the due bot command at [expectedVersion]; any
  /// client may call it (the host first, others as a lost-tick fallback).
  Future<Either<Failure, BotMoveResult>> advanceBotTurn({
    required String matchId,
    required int expectedVersion,
  });

  /// Idempotently pauses the active match for [disconnectedUserId].
  Future<Either<Failure, MatchPauseState>> pauseMatch({
    required String matchId,
    required String disconnectedUserId,
  });

  /// Reconnects the caller and resumes the match once all disconnected players return.
  Future<Either<Failure, ResumeMatchResult>> resumeMatch(String matchId);

  /// Confirms the round results (Continue) for the caller's seat. Idempotent:
  /// past the AFK deadline the server deals the next round for everyone.
  Future<Either<Failure, MultiplayerPlayerView>> continueRound(String matchId);

  /// Aborts a paused match (`user_decision` or `disconnect_timeout`).
  Future<Either<Failure, AbortMatchOutcome>> abortMatch({
    required String matchId,
    required String reason,
  });

  /// Merges `table:<tableId>` public events and `hand:<matchId>:<secret>` private hand syncs.
  Stream<Either<Failure, GameRealtimeEvent>> watchGameRealtime({
    required String tableId,
    required String matchId,
    String? handChannelTopic,
  });

  /// Watches seat Presence join/leave deltas on `table:<tableId>`.
  Stream<Either<Failure, TablePresenceSnapshot>> watchTablePresence(
    String tableId,
  );
}
