import 'package:json_annotation/json_annotation.dart';
import 'package:street_bridge/features/lobby/data/dtos/lobby_dtos.dart';
import 'package:street_bridge/features/lobby/domain/entities/session_context.dart';

part 'session_context_dtos.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
final class SessionProfileDto {
  const SessionProfileDto({
    required this.userId,
    required this.guestCode,
    required this.displayName,
    required this.createdAt,
  });

  factory SessionProfileDto.fromJson(Map<String, dynamic> json) =>
      _$SessionProfileDtoFromJson(json);

  final String userId;
  final String guestCode;
  final String displayName;
  final String createdAt;

  Map<String, dynamic> toJson() => _$SessionProfileDtoToJson(this);
}

@JsonSerializable(fieldRename: FieldRename.snake)
final class ActiveMatchPauseInfoDto {
  const ActiveMatchPauseInfoDto({
    required this.disconnectedUserIds,
    required this.disconnectedDisplayNames,
    required this.pausedAt,
    required this.pauseExpiresAt,
    required this.graceWindowSeconds,
    required this.timeoutSeconds,
  });

  factory ActiveMatchPauseInfoDto.fromJson(Map<String, dynamic> json) =>
      _$ActiveMatchPauseInfoDtoFromJson(json);

  factory ActiveMatchPauseInfoDto.fromEntity(ActiveMatchPauseInfo entity) =>
      ActiveMatchPauseInfoDto(
        disconnectedUserIds: entity.disconnectedUserIds,
        disconnectedDisplayNames: entity.disconnectedDisplayNames,
        pausedAt: entity.pausedAt.toUtc().toIso8601String(),
        pauseExpiresAt: entity.pauseExpiresAt.toUtc().toIso8601String(),
        graceWindowSeconds: entity.graceWindowSeconds,
        timeoutSeconds: entity.timeoutSeconds,
      );

  final List<String> disconnectedUserIds;
  final List<String> disconnectedDisplayNames;
  final String pausedAt;
  final String pauseExpiresAt;
  final int graceWindowSeconds;
  final int timeoutSeconds;

  Map<String, dynamic> toJson() => _$ActiveMatchPauseInfoDtoToJson(this);

  ActiveMatchPauseInfo toEntity() => ActiveMatchPauseInfo(
    disconnectedUserIds: List<String>.unmodifiable(disconnectedUserIds),
    disconnectedDisplayNames: List<String>.unmodifiable(
      disconnectedDisplayNames,
    ),
    pausedAt: DateTime.parse(pausedAt).toUtc(),
    pauseExpiresAt: DateTime.parse(pauseExpiresAt).toUtc(),
    graceWindowSeconds: graceWindowSeconds,
    timeoutSeconds: timeoutSeconds,
  );
}

@JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
final class ActiveMatchSummaryDto {
  const ActiveMatchSummaryDto({
    required this.matchId,
    required this.tableId,
    required this.matchNumber,
    required this.status,
    required this.stateVersion,
    required this.canReconnect,
    this.pauseState,
  });

  factory ActiveMatchSummaryDto.fromJson(Map<String, dynamic> json) =>
      _$ActiveMatchSummaryDtoFromJson(json);

  final String matchId;
  final String tableId;
  final int matchNumber;
  final String status;
  final int stateVersion;
  final ActiveMatchPauseInfoDto? pauseState;
  final bool canReconnect;

  Map<String, dynamic> toJson() => _$ActiveMatchSummaryDtoToJson(this);

  ActiveMatchSummary toEntity() => ActiveMatchSummary(
    matchId: matchId,
    tableId: tableId,
    matchNumber: matchNumber,
    status: status,
    stateVersion: stateVersion,
    pauseState: pauseState?.toEntity(),
    canReconnect: canReconnect,
  );
}

@JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
final class CurrentSessionContextDto {
  const CurrentSessionContextDto({
    required this.profile,
    required this.pendingInvites,
    this.activeTable,
    this.activeMatch,
  });

  factory CurrentSessionContextDto.fromJson(Map<String, dynamic> json) =>
      _$CurrentSessionContextDtoFromJson(json);

  final SessionProfileDto profile;
  final TableLobbyDto? activeTable;
  final ActiveMatchSummaryDto? activeMatch;
  final List<TableInviteDto> pendingInvites;

  Map<String, dynamic> toJson() => _$CurrentSessionContextDtoToJson(this);

  CurrentSessionContext toEntity() => CurrentSessionContext(
    profileUserId: profile.userId,
    profileGuestCode: profile.guestCode,
    profileDisplayName: profile.displayName,
    activeTable: activeTable?.toEntity(),
    activeMatch: activeMatch?.toEntity(),
    pendingInvites: pendingInvites
        .map((i) => i.toEntity())
        .toList(growable: false),
  );
}
