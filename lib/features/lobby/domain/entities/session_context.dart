import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';

part 'session_context.freezed.dart';

/// Pause metadata for a match waiting on disconnected player(s).
@freezed
abstract class ActiveMatchPauseInfo with _$ActiveMatchPauseInfo {
  const factory ActiveMatchPauseInfo({
    required List<String> disconnectedUserIds,
    required List<String> disconnectedDisplayNames,
    required DateTime pausedAt,
    required DateTime pauseExpiresAt,
    required int graceWindowSeconds,
    required int timeoutSeconds,
  }) = _ActiveMatchPauseInfo;
}

/// Lightweight summary of an active or paused match returned by `GET /tables/current`.
@freezed
abstract class ActiveMatchSummary with _$ActiveMatchSummary {
  const factory ActiveMatchSummary({
    required String matchId,
    required String tableId,
    required int matchNumber,
    required String status,
    required int stateVersion,
    required bool canReconnect,
    ActiveMatchPauseInfo? pauseState,
  }) = _ActiveMatchSummary;
}

/// Complete session snapshot for the signed-in guest (`GET /tables/current`).
@freezed
abstract class CurrentSessionContext with _$CurrentSessionContext {
  const factory CurrentSessionContext({
    required String profileUserId,
    required String profileGuestCode,
    required String profileDisplayName,
    required List<TableInvite> pendingInvites,
    TableLobby? activeTable,
    ActiveMatchSummary? activeMatch,
  }) = _CurrentSessionContext;
  const CurrentSessionContext._();

  /// True when the player has an active or paused match that can be resumed.
  bool get hasReconnectableMatch =>
      activeMatch != null && activeMatch!.canReconnect;
}
