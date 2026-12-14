import 'package:easy_localization/easy_localization.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';

/// Localized suit name in the nominative, e.g. `Hearts` / `Чирви`.
String suitName(CardSuit suit) => 'game.suits.${suit.wireValue}'.tr();

/// Localized full card name, e.g. `Jack of Spades` / `Валет пік`.
String cardName(PlayingCard card) => 'game.card_label'.tr(
  namedArgs: {
    'rank': 'game.ranks.${card.rank.name}'.tr(),
    'suit': 'game.suits_of.${card.suit.wireValue}'.tr(),
  },
);

/// Comma-separated localized names of [cards] in play order.
String cardNames(Iterable<PlayingCard> cards) => cards.map(cardName).join(', ');
