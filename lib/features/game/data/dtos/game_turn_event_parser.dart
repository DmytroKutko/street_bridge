import 'package:street_bridge/features/game/domain/rules/game_rules.dart';

/// Parses a JSON object with stringified or integer seat keys (`{"0": 30}`)
/// into an unmodifiable `Map<int, int>`.
Map<int, int> parseIntKeyMap(Object? raw) {
  if (raw is! Map) {
    return const <int, int>{};
  }
  final parsed = <int, int>{};
  for (final entry in raw.entries) {
    final key = entry.key is int
        ? entry.key as int
        : int.tryParse('${entry.key}');
    final value = entry.value;
    if (key != null && value is num) {
      parsed[key] = value.toInt();
    }
  }
  return Map<int, int>.unmodifiable(parsed);
}

/// Parses a JSON list of numbers into an unmodifiable `List<int>`.
List<int> parseIntList(Object? raw) {
  if (raw is! List) {
    return const <int>[];
  }
  return List<int>.unmodifiable([
    for (final item in raw)
      if (item is num) item.toInt(),
  ]);
}

/// Parses a JSON list of strings into an unmodifiable `List<String>`.
List<String> parseStringList(Object? raw) {
  if (raw is! List) {
    return const <String>[];
  }
  return List<String>.unmodifiable(raw.whereType<String>());
}

/// Parses a wire card `{ "suit": "spades", "rank": "9" }` into a [PlayingCard].
PlayingCard parsePlayingCard(Map<String, dynamic> json) {
  final suitRaw = json['suit'] as String;
  final rankRaw = json['rank'] as String;
  return PlayingCard(
    suit: CardSuit.fromWire(suitRaw),
    rank: CardRank.fromWire(rankRaw),
  );
}

/// Serializes [card] to `{ "suit": ..., "rank": ... }` matching `cardSchema`.
Map<String, dynamic> playingCardToJson(PlayingCard card) => <String, dynamic>{
  'suit': card.suit.wireValue,
  'rank': card.rank.wireValue,
};

/// Parses a list of wire cards into an unmodifiable `List<PlayingCard>`.
List<PlayingCard> parsePlayingCardList(Object? raw) {
  if (raw is! List) {
    return const <PlayingCard>[];
  }
  return List<PlayingCard>.unmodifiable([
    for (final item in raw)
      if (item is Map<String, dynamic>) parsePlayingCard(item),
  ]);
}

/// Parses `{"0": [cards], "1": [...]}` into an unmodifiable seat → cards map.
Map<int, List<PlayingCard>> parseSeatCardsMap(Object? raw) {
  if (raw is! Map) {
    return const <int, List<PlayingCard>>{};
  }
  final parsed = <int, List<PlayingCard>>{};
  for (final entry in raw.entries) {
    final key = entry.key is int
        ? entry.key as int
        : int.tryParse('${entry.key}');
    if (key != null) parsed[key] = parsePlayingCardList(entry.value);
  }
  return Map<int, List<PlayingCard>>.unmodifiable(parsed);
}

/// Parses a `round_ended` event or a view `round_end` summary (same shape).
RoundEndedEvent parseRoundEndedEvent(Map<String, dynamic> json) {
  final lastMoveRaw = json['finisher_last_move'];
  return RoundEndedEvent(
    roundNumber: (json['round_number'] as num).toInt(),
    reason: RoundEndReason.fromWire(json['reason'] as String),
    finisherSeatIndex: (json['finisher_seat_index'] as num?)?.toInt(),
    trailingJackCount: (json['trailing_jack_count'] as num?)?.toInt() ?? 0,
    handPenalties: parseIntKeyMap(json['hand_penalties']),
    roundScoreDeltas: parseIntKeyMap(json['round_score_deltas']),
    updatedMatchScores: parseIntKeyMap(json['updated_match_scores']),
    resetToZeroSeatIndices: parseIntList(json['reset_to_zero_seat_indices']),
    finalHands: parseSeatCardsMap(json['final_hands']),
    finisherLastMove: lastMoveRaw is List
        ? parsePlayingCardList(lastMoveRaw)
        : null,
  );
}

/// Parses any serialized `TurnEvent` subtype from `_shared/multiplayer/serializers.ts`.
TurnEvent parseTurnEvent(Map<String, dynamic> json) {
  final type = json['type'] as String? ?? '';
  return switch (type) {
    'cards_played' => CardsPlayedEvent(
      seatIndex: (json['seat_index'] as num).toInt(),
      cards: parsePlayingCardList(json['cards']),
      declaredSuit: json['declared_suit'] is String
          ? CardSuit.fromWire(json['declared_suit'] as String)
          : null,
      activeSuit: CardSuit.fromWire(json['active_suit'] as String),
      consecutiveSameRankCount: (json['consecutive_same_rank_count'] as num)
          .toInt(),
    ),
    'card_drawn' => CardDrawnEvent(
      seatIndex: (json['seat_index'] as num).toInt(),
      count: (json['count'] as num).toInt(),
      voluntary: json['voluntary'] as bool? ?? false,
    ),
    'turn_passed' => TurnPassedEvent(
      seatIndex: (json['seat_index'] as num).toInt(),
      nextSeatIndex: (json['next_seat_index'] as num).toInt(),
    ),
    'penalty_applied' => PenaltyAppliedEvent(
      sourceSeatIndex: (json['source_seat_index'] as num).toInt(),
      targetSeatIndex: (json['target_seat_index'] as num).toInt(),
      drawCount: (json['draw_count'] as num).toInt(),
      skipCount: (json['skip_count'] as num).toInt(),
    ),
    'deck_reshuffled' => DeckReshuffledEvent(
      newDrawDeckCount: (json['new_draw_deck_count'] as num).toInt(),
    ),
    'round_ended' => parseRoundEndedEvent(json),
    'round_continue_updated' => RoundContinueUpdatedEvent(
      roundNumber: (json['round_number'] as num).toInt(),
      confirmedSeatIndices: parseIntList(json['confirmed_seat_indices']),
      pendingSeatIndices: parseIntList(json['pending_seat_indices']),
      autoConfirmedSeatIndices: parseIntList(
        json['auto_confirmed_seat_indices'],
      ),
    ),
    'round_started' => RoundStartedEvent(
      roundNumber: (json['round_number'] as num).toInt(),
      startingSeatIndex: (json['starting_seat_index'] as num).toInt(),
    ),
    'match_ended' => MatchEndedEvent(
      matchNumber: (json['match_number'] as num).toInt(),
      reason: MatchEndReason.fromWire(json['reason'] as String),
      winnerSeatIndex: (json['winner_seat_index'] as num?)?.toInt(),
      loserSeatIndices: parseIntList(json['loser_seat_indices']),
      finalMatchScores: parseIntKeyMap(json['final_match_scores']),
      updatedTableLosses: parseIntKeyMap(json['updated_table_losses']),
    ),
    _ => throw FormatException('Unknown TurnEvent wire type: "$type".'),
  };
}

/// Parses a wire `events` JSON array into an unmodifiable `List<TurnEvent>`.
List<TurnEvent> parseTurnEventList(Object? raw) {
  if (raw is! List) {
    return const <TurnEvent>[];
  }
  return List<TurnEvent>.unmodifiable([
    for (final item in raw)
      if (item is Map<String, dynamic>) parseTurnEvent(item),
  ]);
}
