import 'package:freezed_annotation/freezed_annotation.dart';

part 'table_lobby.freezed.dart';

/// Lifecycle status of a private Street Bridge table (`public.tables.status`).
enum TableStatus { waiting, playing, matchFinished, closed }

/// Lifecycle status of a private table invitation (`public.table_invites.status`).
enum TableInviteStatus { pending, accepted, declined, cancelled, expired }

/// Resolved player inviteability combining DB `in_table` with Realtime Presence.
enum PlayerAvailability { online, inTable, offline }

/// Action taken by an invitee when responding to a pending table invitation.
enum InviteResponseAction { accept, decline }

/// Player actively seated at a table (`seatIndex` 0 is always the host).
@freezed
abstract class SeatedPlayer with _$SeatedPlayer {
  const factory SeatedPlayer({
    required int seatIndex,
    required String userId,
    required String displayName,
    required bool isHost,
    required int tableLosses,
    required bool isConnected,
    required DateTime joinedAt,

    /// Server-driven bot seat (`bot:XXXX` id): never the viewer or the host.
    @Default(false) bool isBot,
  }) = _SeatedPlayer;
}

/// Persistent private table invitation sent from the host to another guest.
@freezed
abstract class TableInvite with _$TableInvite {
  const factory TableInvite({
    required String inviteId,
    required String tableId,
    required String inviterUserId,
    required String inviterDisplayName,
    required String inviteeUserId,
    required String inviteeDisplayName,
    required TableInviteStatus status,
    required DateTime createdAt,
    required DateTime expiresAt,
  }) = _TableInvite;
}

/// Authoritative lobby snapshot of a private 2–4 player Street Bridge table.
@freezed
abstract class TableLobby with _$TableLobby {
  const factory TableLobby({
    required String tableId,
    required String hostUserId,
    required TableStatus status,
    required int maxPlayers,
    required List<SeatedPlayer> players,
    required List<TableInvite> pendingInvites,
    required DateTime updatedAt,
    String? activeMatchId,
  }) = _TableLobby;
  const TableLobby._();

  /// Host can start or restart a match only when 2 to 4 players are seated.
  bool get canStartMatch => players.length >= 2;

  /// Seats taken by bots.
  int get botCount => players.where((player) => player.isBot).length;

  /// Active pending invitations currently holding an opponent slot.
  List<TableInvite> get activePendingInvites => pendingInvites
      .where((invite) => invite.status == TableInviteStatus.pending)
      .toList(growable: false);

  /// Total occupied opponent slots (seated guests + pending invites, max `maxPlayers - 1`).
  int get occupiedOpponentSlots {
    final maxOpponents = (maxPlayers - 1).clamp(0, 3);
    final seatedGuests = (players.length - 1).clamp(0, maxOpponents);
    final pendingCount = activePendingInvites.length;
    return (seatedGuests + pendingCount).clamp(0, maxOpponents);
  }

  /// Remaining unoccupied opponent slots available for progressive invitations.
  int get openInviteSlotCount {
    final maxOpponents = (maxPlayers - 1).clamp(0, 3);
    return (maxOpponents - occupiedOpponentSlots).clamp(0, maxOpponents);
  }

  /// Progressive Add Player button count: 1 while any opponent slot is open, 0 when full.
  int get visibleAddPlayerCount => openInviteSlotCount > 0 ? 1 : 0;

  /// 1-based slot index (`1..3`) for the next progressive `Add Player` button,
  /// or `null` when all opponent slots are occupied.
  int? get nextAddPlayerSlotIndex {
    final maxOpponents = (maxPlayers - 1).clamp(0, 3);
    return occupiedOpponentSlots < maxOpponents
        ? occupiedOpponentSlots + 1
        : null;
  }

  /// Returns whether [userId] is the host of this table.
  bool isHost(String userId) => hostUserId == userId;

  /// Finds the seated player matching [userId], or `null` if not seated.
  SeatedPlayer? playerByUserId(String userId) {
    for (final player in players) {
      if (player.userId == userId) {
        return player;
      }
    }
    return null;
  }
}

/// Guest player entry rendered inside the lobby invite picker dropdown.
@freezed
abstract class PlayerSearchResult with _$PlayerSearchResult {
  const factory PlayerSearchResult({
    required String userId,
    required String guestCode,
    required String displayName,
    required PlayerAvailability availability,
  }) = _PlayerSearchResult;
}

/// Result of accepting or declining an incoming table invitation.
@freezed
abstract class RespondInviteResult with _$RespondInviteResult {
  const factory RespondInviteResult({
    required TableInviteStatus status,
    TableLobby? lobby,
  }) = _RespondInviteResult;
}

/// Result of starting or restarting a match from a table lobby.
@freezed
abstract class StartMatchResult with _$StartMatchResult {
  const factory StartMatchResult({
    required TableLobby lobby,
    required String matchId,
    String? handChannelTopic,
  }) = _StartMatchResult;
}
