import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:street_bridge/features/game/domain/entities/match_pause_state.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';

part 'multiplayer_player_view.freezed.dart';

/// Lifecycle status of an authoritative multiplayer Street Bridge match.
enum MultiplayerMatchStatus { inProgress, paused, finished, aborted }

/// Scoped anti-cheat multiplayer view for a single authenticated viewer.
@freezed
abstract class MultiplayerPlayerView with _$MultiplayerPlayerView {
  const factory MultiplayerPlayerView({
    required String matchId,
    required String tableId,
    required int stateVersion,
    required MultiplayerMatchStatus matchStatus,
    required String handChannelTopic,
    required SanitizedPlayerView view,
    MatchPauseState? pauseState,
  }) = _MultiplayerPlayerView;

  const MultiplayerPlayerView._();

  /// True when the match is actively running and it is the viewer's turn.
  bool get isMyTurn =>
      matchStatus == MultiplayerMatchStatus.inProgress &&
      view.activeSeatIndex != null &&
      view.activeSeatIndex == view.viewerSeatIndex;

  /// True when the viewer is legally allowed to draw a card right now.
  bool get canDraw =>
      isMyTurn && (!view.hasDrawnThisTurn || view.uncoveredSixPending);

  /// True when the viewer is legally allowed to pass after drawing.
  bool get canPass =>
      isMyTurn && view.hasDrawnThisTurn && !view.uncoveredSixPending;

  /// Seat summary for the authenticated viewer, or `null` if missing.
  SanitizedSeatSummary? get viewerSeat {
    for (final seat in view.players) {
      if (seat.seatIndex == view.viewerSeatIndex) {
        return seat;
      }
    }
    return null;
  }

  /// True when the authenticated viewer is seat 0 (the table host).
  bool get isViewerHost =>
      viewerSeat != null && viewerSeat!.userId == view.hostUserId;

  /// Finds the seat summary matching [seatIndex], or `null` if absent.
  SanitizedSeatSummary? seatByIndex(int seatIndex) {
    for (final seat in view.players) {
      if (seat.seatIndex == seatIndex) {
        return seat;
      }
    }
    return null;
  }
}
