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
