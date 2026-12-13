import 'package:equatable/equatable.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:street_bridge/features/game/domain/entities/multiplayer_player_view.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';

part 'move_receipt.freezed.dart';

/// Authoritative move confirmation returned by `/play-turn`, `/draw-card`, `/pass-turn`.
@freezed
abstract class MoveReceipt with _$MoveReceipt {
  const factory MoveReceipt({
    required String matchId,
    required String moveId,
    required bool idempotentReplay,
    required int stateVersion,
    required List<TurnEvent> events,
    required MultiplayerPlayerView playerView,
  }) = _MoveReceipt;
}

/// Reply of `POST /game/:matchId/bot-move`: [advanced] is `false` (with the
/// current view and no events) when no bot move was due at that version.
final class BotMoveResult extends Equatable {
  const BotMoveResult({
    required this.matchId,
    required this.stateVersion,
    required this.advanced,
    required this.events,
    required this.playerView,
  });

  final String matchId;
  final int stateVersion;
  final bool advanced;
  final List<TurnEvent> events;
  final MultiplayerPlayerView playerView;

  @override
  List<Object?> get props => [
    matchId,
    stateVersion,
    advanced,
    events,
    playerView,
  ];
}

/// Outcome returned by `POST /game/:matchId/abort`.
enum AbortMatchOutcome { abortedToLobby, tableClosed }

/// Result returned by `POST /game/:matchId/resume`.
final class ResumeMatchResult extends Equatable {
  const ResumeMatchResult({required this.resumed, required this.playerView});

  final bool resumed;
  final MultiplayerPlayerView playerView;

  @override
  List<Object?> get props => [resumed, playerView];
}
