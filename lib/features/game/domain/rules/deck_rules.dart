import 'package:equatable/equatable.dart';
import 'package:street_bridge/features/game/domain/rules/rules_types.dart';

const int cardsPerHand = 5;
const int minPlayers = 2;
const int maxPlayers = 4;

/// Result of drawing cards with automatic buried-discard reshuffling.
final class DrawWithReshuffleResult extends Equatable {
  const DrawWithReshuffleResult({
    required this.drawn,
    required this.drawDeck,
    required this.discardPile,
    required this.reshuffledDeckSizes,
    required this.exhausted,
  });

  final List<PlayingCard> drawn;
  final List<PlayingCard> drawDeck;
  final List<PlayingCard> discardPile;

  /// New draw-deck size after each reshuffle triggered during this draw.
  final List<int> reshuffledDeckSizes;

  /// True iff deck and recyclable discard ran completely dry before finishing.
  final bool exhausted;

  @override
  List<Object?> get props => [
    drawn,
    drawDeck,
    discardPile,
    reshuffledDeckSizes,
    exhausted,
  ];
}

/// Web-safe 32-bit unsigned multiplication matching JS `Math.imul(a, b) >>> 0`.
int _imul32(int a, int b) {
  final aLo = a & 0xffff;
  final aHi = (a >>> 16) & 0xffff;
  final bLo = b & 0xffff;
  final bHi = (b >>> 16) & 0xffff;
  final lo = aLo * bLo;
  final mid = (aHi * bLo + aLo * bHi) & 0xffff;
  return (lo + (mid << 16)) & 0xffffffff;
}

/// Deterministic Mulberry32 PRNG producing floats in `[0, 1)`.
///
/// Uses pure 32-bit unsigned math for exact Dart <-> TypeScript parity across
/// both VM and Web targets.
Prng createSeededPrng(int seed) {
  var state = seed & 0xffffffff;
  return () {
    state = (state + 0x6d2b79f5) & 0xffffffff;
    var t = _imul32(state ^ (state >>> 15), 1 | state);
    t = ((t + _imul32(t ^ (t >>> 7), 61 | t)) & 0xffffffff) ^ t;
    return ((t ^ (t >>> 14)) & 0xffffffff) / 4294967296.0;
  };
}

/// Creates the canonical 36-card Street Bridge deck (ranks `6..A` x 4 suits).
List<PlayingCard> createStandard36Deck() {
  return List<PlayingCard>.unmodifiable([
    for (final suit in CardSuit.values)
      for (final rank in CardRank.values) PlayingCard(suit: suit, rank: rank),
  ]);
}

/// Pure immutable Fisher-Yates shuffle using an injected deterministic [rng].
List<T> shuffleDeck<T>(List<T> cards, Prng rng) {
  final result = List<T>.of(cards);
  for (var i = result.length - 1; i > 0; i -= 1) {
    final j = (rng() * (i + 1)).floor();
    final current = result[i];
    result[i] = result[j];
    result[j] = current;
  }
  return List<T>.unmodifiable(result);
}

/// Deals a fresh Street Bridge round from a deterministic integer [seed].
RuleResult<RoundState> dealInitialRound({
  required List<PlayerSeat> seats,
  required int roundNumber,
  required int startingSeatIndex,
  required int seed,
}) {
  return dealInitialRoundWithRng(
    seats: seats,
    roundNumber: roundNumber,
    startingSeatIndex: startingSeatIndex,
    rng: createSeededPrng(seed),
  );
}

/// Deals 5 cards to each of 2-4 seats and flips 1 neutral opening discard card.
///
/// The opening flipped card sets initial `activeSuit` and `topRank` with
/// `consecutiveSameRankCount: 1` and NEVER triggers penalties or a 6-cover lock.
RuleResult<RoundState> dealInitialRoundWithRng({
  required List<PlayerSeat> seats,
  required int roundNumber,
  required int startingSeatIndex,
  required Prng rng,
}) {
  if (seats.length < minPlayers || seats.length > maxPlayers) {
    return const RuleErr(
      RuleErrorCode.invalidPlayerCount,
      'Street Bridge requires $minPlayers to $maxPlayers players.',
    );
  }
  if (!seats.any((seat) => seat.seatIndex == startingSeatIndex)) {
    return RuleErr(
      RuleErrorCode.invalidSeat,
      'Starting seat $startingSeatIndex does not exist at this table.',
    );
  }

  final deck = shuffleDeck(createStandard36Deck(), rng);
  final hands = <int, List<PlayingCard>>{};
  var cursor = 0;

  for (final seat in seats) {
    hands[seat.seatIndex] = List<PlayingCard>.unmodifiable(
      deck.sublist(cursor, cursor + cardsPerHand),
    );
    cursor += cardsPerHand;
  }

  if (cursor >= deck.length) {
    return const RuleErr(
      RuleErrorCode.invalidPlayerCount,
      'Unable to flip opening card.',
    );
  }
  final openingCard = deck[cursor];
  cursor += 1;

  return RuleOk(
    RoundState(
      roundNumber: roundNumber,
      drawDeck: List<PlayingCard>.unmodifiable(deck.sublist(cursor)),
      discardPile: List<PlayingCard>.unmodifiable([openingCard]),
      activeSuit: openingCard.suit,
      topRank: openingCard.rank,
      consecutiveSameRankCount: 1,
      hands: Map<int, List<PlayingCard>>.unmodifiable(hands),
      activeSeatIndex: startingSeatIndex,
      hasDrawnThisTurn: false,
      uncoveredSixPending: false,
      lastActorSeatIndex: null,
    ),
  );
}

/// Draws up to [count] cards from [drawDeck], reshuffling buried discard cards
/// (everything below the top visible card) whenever [drawDeck] runs empty.
DrawWithReshuffleResult drawCardsWithReshuffle({
  required List<PlayingCard> drawDeck,
  required List<PlayingCard> discardPile,
  required int count,
  required Prng rng,
}) {
  var currentDraw = List<PlayingCard>.of(drawDeck);
  var currentDiscard = List<PlayingCard>.of(discardPile);
  final drawn = <PlayingCard>[];
  final reshuffledDeckSizes = <int>[];
  var exhausted = false;

  for (var i = 0; i < count; i += 1) {
    if (currentDraw.isEmpty) {
      if (currentDiscard.length > 1) {
        final topDiscard = currentDiscard.last;
        final recyclable = currentDiscard.sublist(0, currentDiscard.length - 1);
        currentDraw = List<PlayingCard>.of(shuffleDeck(recyclable, rng));
        currentDiscard = [topDiscard];
        reshuffledDeckSizes.add(currentDraw.length);
      } else {
        exhausted = true;
        break;
      }
    }

    if (currentDraw.isEmpty) {
      exhausted = true;
      break;
    }
    drawn.add(currentDraw.removeAt(0));
  }

  return DrawWithReshuffleResult(
    drawn: List<PlayingCard>.unmodifiable(drawn),
    drawDeck: List<PlayingCard>.unmodifiable(currentDraw),
    discardPile: List<PlayingCard>.unmodifiable(currentDiscard),
    reshuffledDeckSizes: List<int>.unmodifiable(reshuffledDeckSizes),
    exhausted: exhausted,
  );
}
