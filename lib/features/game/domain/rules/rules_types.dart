import 'package:equatable/equatable.dart';

export 'package:street_bridge/features/game/domain/rules/rules_state.dart';
export 'package:street_bridge/features/game/domain/rules/turn_events.dart';
export 'package:street_bridge/features/game/domain/rules/view_rules.dart'
    show SanitizedPlayerView, SanitizedSeatSummary;

/// Deterministic PRNG returning a float in `[0, 1)`.
typedef Prng = double Function();

/// Canonical 4 suits in Street Bridge wire order.
enum CardSuit {
  spades('spades'),
  hearts('hearts'),
  diamonds('diamonds'),
  clubs('clubs');

  CardSuit(this.wireValue);

  final String wireValue;

  static CardSuit fromWire(String value) {
    final parsed = tryFromWire(value);
    if (parsed == null) {
      throw ArgumentError.value(value, 'value', 'Unknown CardSuit wire value');
    }
    return parsed;
  }

  static CardSuit? tryFromWire(String value) {
    for (final suit in CardSuit.values) {
      if (suit.wireValue == value) return suit;
    }
    return null;
  }
}

/// Canonical 9 ranks in the 36-card Street Bridge deck (`6` through `A`).
enum CardRank {
  six('6', 0),
  seven('7', 0),
  eight('8', 0),
  nine('9', 0),
  ten('10', 10),
  jack('J', 20),
  queen('Q', 10),
  king('K', 10),
  ace('A', 15);

  CardRank(this.wireValue, this.penaltyPoints);

  final String wireValue;
  final int penaltyPoints;

  static CardRank fromWire(String value) {
    final parsed = tryFromWire(value);
    if (parsed == null) {
      throw ArgumentError.value(value, 'value', 'Unknown CardRank wire value');
    }
    return parsed;
  }

  static CardRank? tryFromWire(String value) {
    for (final rank in CardRank.values) {
      if (rank.wireValue == value) return rank;
    }
    return null;
  }
}

/// Immutable Street Bridge playing card.
final class PlayingCard extends Equatable {
  const PlayingCard({required this.suit, required this.rank});

  final CardSuit suit;
  final CardRank rank;

  /// Canonical key (`"<rank>:<suit>"`) matching the TypeScript rules engine.
  String get cardKey => '${rank.wireValue}:${suit.wireValue}';

  int get penaltyPoints => rank.penaltyPoints;

  @override
  List<Object?> get props => [suit, rank];

  @override
  String toString() => 'PlayingCard($cardKey)';
}

/// Returns the canonical `"<rank>:<suit>"` key for [card].
String cardKey(PlayingCard card) => card.cardKey;

/// Atomic ordered-sequence move command submitted by the active player.
final class PlayTurnCommand extends Equatable {
  const PlayTurnCommand({required this.cards, this.declaredSuit});

  final List<PlayingCard> cards;

  /// Required iff the final card in [cards] is a Jack ([CardRank.jack]).
  final CardSuit? declaredSuit;

  @override
  List<Object?> get props => [cards, declaredSuit];
}

/// Seated human player at a Street Bridge table.
final class PlayerSeat extends Equatable {
  const PlayerSeat({
    required this.seatIndex,
    required this.userId,
    required this.displayName,
    this.isBot = false,
  });

  final int seatIndex;

  /// Firebase UID for humans; synthetic `bot:XXXX` id for server bots.
  final String userId;
  final String displayName;

  /// Server-driven bot seat (never disconnects, auto-confirms Continue).
  final bool isBot;

  @override
  List<Object?> get props => [seatIndex, userId, displayName, isBot];
}

enum RuleErrorCode {
  invalidPlayerCount('INVALID_PLAYER_COUNT'),
  invalidSeat('INVALID_SEAT'),
  invalidSessionStatus('INVALID_SESSION_STATUS'),
  matchNotActive('MATCH_NOT_ACTIVE'),
  notActivePlayer('NOT_ACTIVE_PLAYER'),
  emptyTurn('EMPTY_TURN'),
  cardNotInHand('CARD_NOT_IN_HAND'),
  duplicateCardInTurn('DUPLICATE_CARD_IN_TURN'),
  illegalSequence('ILLEGAL_SEQUENCE'),
  uncoveredSix('UNCOVERED_SIX'),
  declaredSuitRequired('DECLARED_SUIT_REQUIRED'),
  unexpectedDeclaredSuit('UNEXPECTED_DECLARED_SUIT'),
  alreadyDrawn('ALREADY_DRAWN'),
  mustDrawBeforePass('MUST_DRAW_BEFORE_PASS'),
  cannotPassWithUncoveredSix('CANNOT_PASS_WITH_UNCOVERED_SIX'),
  roundAwaitingContinue('ROUND_AWAITING_CONTINUE'),
  roundNotAwaitingContinue('ROUND_NOT_AWAITING_CONTINUE');

  RuleErrorCode(this.wireValue);

  final String wireValue;

  static RuleErrorCode fromWire(String value) {
    for (final code in RuleErrorCode.values) {
      if (code.wireValue == value) return code;
    }
    throw ArgumentError.value(
      value,
      'value',
      'Unknown RuleErrorCode wire value',
    );
  }
}

/// Pure result union returned by all fallible rules engine operations.
sealed class RuleResult<T> extends Equatable {
  const RuleResult();

  bool get isOk => this is RuleOk<T>;
  bool get isErr => this is RuleErr<T>;
}

final class RuleOk<T> extends RuleResult<T> {
  const RuleOk(this.value);

  final T value;

  @override
  List<Object?> get props => [value];
}

final class RuleErr<T> extends RuleResult<T> {
  const RuleErr(this.code, this.message);

  final RuleErrorCode code;
  final String message;

  @override
  List<Object?> get props => [code, message];
}
