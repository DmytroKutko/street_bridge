import 'package:street_bridge/features/lobby/domain/entities/lobby_realtime_event.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';
import 'package:street_bridge/features/lobby/presentation/bloc/lobby_state.dart';

/// Pure state transition helper for incoming `table:<tableId>` Realtime events.
({LobbyState state, bool playerJoined}) reduceLobbyRealtimeEvent(
  LobbyState current,
  LobbyRealtimeEvent event,
) {
  return switch (event) {
    LobbyUpdatedEvent(:final lobby) => reduceLobbySnapshot(current, lobby),
    TableClosedEvent(:final reason) => (
      state: current.copyWith(
        status: LobbyStatus.closed,
        closedReason: reason,
        isPickerOpen: false,
      ),
      playerJoined: false,
    ),
    PlayerKickedEvent(:final kickedUserId) => (
      state: kickedUserId == current.currentUserId
          ? current.copyWith(
              status: LobbyStatus.closed,
              wasKicked: true,
              isPickerOpen: false,
            )
          : current,
      playerJoined: false,
    ),
    MatchStartedEvent(:final matchId) => (
      state: current.copyWith(
        status: LobbyStatus.starting,
        lobby: current.lobby?.copyWith(
          status: TableStatus.playing,
          activeMatchId: matchId,
        ),
        startedMatchId: matchId,
        isPickerOpen: false,
      ),
      playerJoined: false,
    ),
    InviteDeclinedEvent(:final inviteeDisplayName) => (
      state: current.copyWith(declinedByDisplayName: inviteeDisplayName),
      playerJoined: false,
    ),
    LobbyMatchAbortedEvent(:final removedUserIds, :final lobby) => (
      state:
          current.currentUserId != null &&
              removedUserIds.contains(current.currentUserId)
          ? current.copyWith(status: LobbyStatus.closed, isPickerOpen: false)
          : current.copyWith(
              status: LobbyStatus.ready,
              lobby: lobby,
              startedMatchId: null,
            ),
      playerJoined: false,
    ),
  };
}

/// Applies a fresh [TableLobby] snapshot and reports whether seat count grew.
({LobbyState state, bool playerJoined}) reduceLobbySnapshot(
  LobbyState current,
  TableLobby nextLobby,
) {
  final prevCount = current.lobby?.players.length;
  final joined = prevCount != null && nextLobby.players.length > prevCount;
  return (
    state: current.copyWith(
      status: LobbyStatus.ready,
      lobby: nextLobby,
      isPickerOpen: current.isPickerOpen && nextLobby.openInviteSlotCount > 0,
      failure: null,
    ),
    playerJoined: joined,
  );
}
