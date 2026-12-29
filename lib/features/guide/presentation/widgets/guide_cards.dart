import 'package:street_bridge/features/game/domain/rules/rules_types.dart';

/// Parses guide examples written in the rules engine's own card keys, e.g.
/// `6:spades K:spades`.
List<PlayingCard> guideCards(String keys) => [
  for (final key in keys.split(' '))
    PlayingCard(
      rank: CardRank.fromWire(key.split(':').first),
      suit: CardSuit.fromWire(key.split(':').last),
    ),
];
