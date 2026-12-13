import 'package:json_annotation/json_annotation.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';

export 'lobby_action_dtos.dart';
export 'session_context_dtos.dart';

part 'lobby_dtos.g.dart';

TableStatus parseTableStatus(String raw) => switch (raw) {
  'waiting' => TableStatus.waiting,
  'playing' => TableStatus.playing,
  'match_finished' => TableStatus.matchFinished,
  'closed' => TableStatus.closed,
  _ => TableStatus.waiting,
};

String tableStatusToWire(TableStatus status) => switch (status) {
  TableStatus.waiting => 'waiting',
  TableStatus.playing => 'playing',
  TableStatus.matchFinished => 'match_finished',
  TableStatus.closed => 'closed',
};

TableInviteStatus parseTableInviteStatus(String raw) => switch (raw) {
  'pending' => TableInviteStatus.pending,
  'accepted' => TableInviteStatus.accepted,
  'declined' => TableInviteStatus.declined,
  'cancelled' => TableInviteStatus.cancelled,
  'expired' => TableInviteStatus.expired,
  _ => TableInviteStatus.pending,
};

String tableInviteStatusToWire(TableInviteStatus status) => switch (status) {
  TableInviteStatus.pending => 'pending',
  TableInviteStatus.accepted => 'accepted',
  TableInviteStatus.declined => 'declined',
  TableInviteStatus.cancelled => 'cancelled',
  TableInviteStatus.expired => 'expired',
};

@JsonSerializable(fieldRename: FieldRename.snake)
final class SeatedPlayerDto {
  const SeatedPlayerDto({
    required this.seatIndex,
    required this.userId,
    required this.displayName,
    required this.isHost,
    required this.tableLosses,
    required this.isConnected,
    required this.joinedAt,
    this.isBot = false,
  });

  factory SeatedPlayerDto.fromJson(Map<String, dynamic> json) =>
      _$SeatedPlayerDtoFromJson(json);

  factory SeatedPlayerDto.fromEntity(SeatedPlayer entity) => SeatedPlayerDto(
    seatIndex: entity.seatIndex,
    userId: entity.userId,
    displayName: entity.displayName,
    isHost: entity.isHost,
    tableLosses: entity.tableLosses,
    isConnected: entity.isConnected,
    joinedAt: entity.joinedAt.toUtc().toIso8601String(),
    isBot: entity.isBot,
  );

  final int seatIndex;
  final String userId;
  final String displayName;
  final bool isHost;
  final int tableLosses;
  final bool isConnected;
  final String joinedAt;

  /// Missing on servers that predate bots: treated as a human seat.
  @JsonKey(defaultValue: false)
  final bool isBot;

  Map<String, dynamic> toJson() => _$SeatedPlayerDtoToJson(this);

  SeatedPlayer toEntity() => SeatedPlayer(
    seatIndex: seatIndex,
    userId: userId,
    displayName: displayName,
    isHost: isHost,
    tableLosses: tableLosses,
    isConnected: isConnected,
    joinedAt: DateTime.parse(joinedAt).toUtc(),
    isBot: isBot,
  );
}

@JsonSerializable(fieldRename: FieldRename.snake)
final class TableInviteDto {
  const TableInviteDto({
    required this.inviteId,
    required this.tableId,
    required this.inviterUserId,
    required this.inviterDisplayName,
    required this.inviteeUserId,
    required this.inviteeDisplayName,
    required this.status,
    required this.createdAt,
    required this.expiresAt,
  });

  factory TableInviteDto.fromJson(Map<String, dynamic> json) =>
      _$TableInviteDtoFromJson(json);

  factory TableInviteDto.fromEntity(TableInvite entity) => TableInviteDto(
    inviteId: entity.inviteId,
    tableId: entity.tableId,
    inviterUserId: entity.inviterUserId,
    inviterDisplayName: entity.inviterDisplayName,
    inviteeUserId: entity.inviteeUserId,
    inviteeDisplayName: entity.inviteeDisplayName,
    status: tableInviteStatusToWire(entity.status),
    createdAt: entity.createdAt.toUtc().toIso8601String(),
    expiresAt: entity.expiresAt.toUtc().toIso8601String(),
  );

  final String inviteId;
  final String tableId;
  final String inviterUserId;
  final String inviterDisplayName;
  final String inviteeUserId;
  final String inviteeDisplayName;
  final String status;
  final String createdAt;
  final String expiresAt;

  Map<String, dynamic> toJson() => _$TableInviteDtoToJson(this);

  TableInvite toEntity() => TableInvite(
    inviteId: inviteId,
    tableId: tableId,
    inviterUserId: inviterUserId,
    inviterDisplayName: inviterDisplayName,
    inviteeUserId: inviteeUserId,
    inviteeDisplayName: inviteeDisplayName,
    status: parseTableInviteStatus(status),
    createdAt: DateTime.parse(createdAt).toUtc(),
    expiresAt: DateTime.parse(expiresAt).toUtc(),
  );
}

@JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
final class TableLobbyDto {
  const TableLobbyDto({
    required this.tableId,
    required this.hostUserId,
    required this.status,
    required this.maxPlayers,
    required this.players,
    required this.pendingInvites,
    required this.updatedAt,
    this.activeMatchId,
  });

  factory TableLobbyDto.fromJson(Map<String, dynamic> json) =>
      _$TableLobbyDtoFromJson(json);

  factory TableLobbyDto.fromEntity(TableLobby entity) => TableLobbyDto(
    tableId: entity.tableId,
    hostUserId: entity.hostUserId,
    status: tableStatusToWire(entity.status),
    maxPlayers: entity.maxPlayers,
    players: entity.players.map(SeatedPlayerDto.fromEntity).toList(),
    pendingInvites: entity.pendingInvites
        .map(TableInviteDto.fromEntity)
        .toList(),
    activeMatchId: entity.activeMatchId,
    updatedAt: entity.updatedAt.toUtc().toIso8601String(),
  );

  final String tableId;
  final String hostUserId;
  final String status;
  final int maxPlayers;
  final List<SeatedPlayerDto> players;
  final List<TableInviteDto> pendingInvites;
  final String? activeMatchId;
  final String updatedAt;

  Map<String, dynamic> toJson() => _$TableLobbyDtoToJson(this);

  TableLobby toEntity() => TableLobby(
    tableId: tableId,
    hostUserId: hostUserId,
    status: parseTableStatus(status),
    maxPlayers: maxPlayers,
    players: players.map((p) => p.toEntity()).toList(growable: false),
    pendingInvites: pendingInvites
        .map((i) => i.toEntity())
        .toList(growable: false),
    activeMatchId: activeMatchId,
    updatedAt: DateTime.parse(updatedAt).toUtc(),
  );
}
