import 'package:json_annotation/json_annotation.dart';
import 'package:street_bridge/features/lobby/data/dtos/lobby_dtos.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';

part 'lobby_action_dtos.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
final class PlayerSearchItemDto {
  const PlayerSearchItemDto({
    required this.userId,
    required this.guestCode,
    required this.displayName,
    required this.inTable,
  });

  factory PlayerSearchItemDto.fromJson(Map<String, dynamic> json) =>
      _$PlayerSearchItemDtoFromJson(json);

  final String userId;
  final String guestCode;
  final String displayName;
  final bool inTable;

  Map<String, dynamic> toJson() => _$PlayerSearchItemDtoToJson(this);
}

@JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
final class RespondInviteResponseDto {
  const RespondInviteResponseDto({required this.status, this.lobby});

  factory RespondInviteResponseDto.fromJson(Map<String, dynamic> json) =>
      _$RespondInviteResponseDtoFromJson(json);

  final String status;
  final TableLobbyDto? lobby;

  Map<String, dynamic> toJson() => _$RespondInviteResponseDtoToJson(this);

  RespondInviteResult toEntity() => RespondInviteResult(
    status: parseTableInviteStatus(status),
    lobby: lobby?.toEntity(),
  );
}

@JsonSerializable(fieldRename: FieldRename.snake)
final class StartMatchPlayerViewRefDto {
  const StartMatchPlayerViewRefDto({
    required this.matchId,
    this.handChannelTopic,
  });

  factory StartMatchPlayerViewRefDto.fromJson(Map<String, dynamic> json) =>
      _$StartMatchPlayerViewRefDtoFromJson(json);

  final String matchId;
  final String? handChannelTopic;

  Map<String, dynamic> toJson() => _$StartMatchPlayerViewRefDtoToJson(this);
}

@JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
final class StartMatchResponseDto {
  const StartMatchResponseDto({required this.lobby, required this.playerView});

  factory StartMatchResponseDto.fromJson(Map<String, dynamic> json) =>
      _$StartMatchResponseDtoFromJson(json);

  final TableLobbyDto lobby;
  final StartMatchPlayerViewRefDto playerView;

  Map<String, dynamic> toJson() => _$StartMatchResponseDtoToJson(this);

  StartMatchResult toEntity() => StartMatchResult(
    lobby: lobby.toEntity(),
    matchId: playerView.matchId,
    handChannelTopic: playerView.handChannelTopic,
  );
}
