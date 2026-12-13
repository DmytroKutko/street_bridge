import 'package:json_annotation/json_annotation.dart';
import 'package:street_bridge/features/history/domain/entities/match_history_record.dart';

part 'match_history_dto.g.dart';

Object? _readSummaryJson(Map<dynamic, dynamic> json, String key) {
  return json['summary'] ?? json['summary_json'];
}

/// Wire DTO for a player entry inside `match_history.summary.players`.
@JsonSerializable(fieldRename: FieldRename.snake)
final class MatchHistoryPlayerSummaryDto {
  const MatchHistoryPlayerSummaryDto({
    required this.seatIndex,
    required this.userId,
    required this.displayName,
    required this.finalMatchScore,
    required this.tableLossesAfter,
    required this.isWinner,
    required this.isLoser,
    this.isBot = false,
  });

  factory MatchHistoryPlayerSummaryDto.fromJson(Map<String, dynamic> json) =>
      _$MatchHistoryPlayerSummaryDtoFromJson(json);

  factory MatchHistoryPlayerSummaryDto.fromEntity(
    MatchHistoryPlayerSummary entity,
  ) => MatchHistoryPlayerSummaryDto(
    seatIndex: entity.seatIndex,
    userId: entity.userId,
    displayName: entity.displayName,
    finalMatchScore: entity.finalMatchScore,
    tableLossesAfter: entity.tableLossesAfter,
    isWinner: entity.isWinner,
    isLoser: entity.isLoser,
    isBot: entity.isBot,
  );

  final int seatIndex;
  final String userId;
  final String displayName;
  final int finalMatchScore;
  final int tableLossesAfter;
  final bool isWinner;
  final bool isLoser;

  @JsonKey(defaultValue: false)
  final bool isBot;

  Map<String, dynamic> toJson() => _$MatchHistoryPlayerSummaryDtoToJson(this);

  MatchHistoryPlayerSummary toEntity() => MatchHistoryPlayerSummary(
    seatIndex: seatIndex,
    userId: userId,
    displayName: displayName,
    finalMatchScore: finalMatchScore,
    tableLossesAfter: tableLossesAfter,
    isWinner: isWinner,
    isLoser: isLoser,
    isBot: isBot,
  );
}

/// Wire DTO for the `summary` JSONB column on `public.match_history`.
@JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
final class MatchHistorySummaryDto {
  const MatchHistorySummaryDto({
    required this.matchNumber,
    required this.endReason,
    required this.players,
    this.withBots = false,
  });

  factory MatchHistorySummaryDto.fromJson(Map<String, dynamic> json) =>
      _$MatchHistorySummaryDtoFromJson(json);

  final int matchNumber;
  final String endReason;
  final List<MatchHistoryPlayerSummaryDto> players;

  /// Missing on records that predate bots: treated as a human-only match.
  @JsonKey(defaultValue: false)
  final bool withBots;

  Map<String, dynamic> toJson() => _$MatchHistorySummaryDtoToJson(this);
}

/// Wire DTO for a row selected from `public.match_history`.
@JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
final class MatchHistoryDto {
  const MatchHistoryDto({
    required this.id,
    required this.tableId,
    required this.summary,
    required this.finishedAt,
    this.matchId,
  });

  factory MatchHistoryDto.fromJson(Map<String, dynamic> json) =>
      _$MatchHistoryDtoFromJson(json);

  factory MatchHistoryDto.fromEntity(MatchHistoryRecord entity) =>
      MatchHistoryDto(
        id: entity.id,
        tableId: entity.tableId,
        matchId: entity.matchId.isEmpty ? null : entity.matchId,
        summary: MatchHistorySummaryDto(
          matchNumber: entity.matchNumber,
          endReason: entity.endReason,
          players: entity.players
              .map(MatchHistoryPlayerSummaryDto.fromEntity)
              .toList(),
          withBots: entity.withBots,
        ),
        finishedAt: entity.finishedAt.toUtc(),
      );

  final String id;
  final String tableId;
  final String? matchId;

  @JsonKey(name: 'summary', readValue: _readSummaryJson)
  final MatchHistorySummaryDto summary;

  final DateTime finishedAt;

  Map<String, dynamic> toJson() => _$MatchHistoryDtoToJson(this);

  MatchHistoryRecord toEntity() => MatchHistoryRecord(
    id: id,
    tableId: tableId,
    matchId: matchId ?? '',
    matchNumber: summary.matchNumber,
    endReason: summary.endReason,
    players: summary.players.map((player) => player.toEntity()).toList(),
    finishedAt: finishedAt.toUtc(),
    withBots: summary.withBots,
  );
}
