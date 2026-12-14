import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';
import 'package:street_bridge/features/game/presentation/widgets/card_names.dart';

import '../../../../helpers/file_translations_loader.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await EasyLocalization.ensureInitialized();
  });

  Future<void> inLocale(
    WidgetTester tester,
    Locale locale,
    void Function() body,
  ) async {
    await tester.pumpWidget(
      localizedTestApp(locale: locale, child: const SizedBox.shrink()),
    );
    await tester.pumpAndSettle();
    body();
  }

  testWidgets('should name every card of the deck in English', (tester) async {
    await inLocale(tester, const Locale('en'), () {
      expect(
        cardName(const PlayingCard(suit: CardSuit.spades, rank: CardRank.jack)),
        'Jack of Spades',
      );
      expect(
        cardNames(const [
          PlayingCard(suit: CardSuit.hearts, rank: CardRank.ten),
          PlayingCard(suit: CardSuit.clubs, rank: CardRank.six),
        ]),
        'Ten of Hearts, Six of Clubs',
      );
      expect(suitName(CardSuit.diamonds), 'Diamonds');
    });
  });

  testWidgets('should name every card of the deck in Ukrainian', (
    tester,
  ) async {
    await inLocale(tester, const Locale('uk'), () {
      expect(
        cardName(const PlayingCard(suit: CardSuit.spades, rank: CardRank.ace)),
        'Туз пік',
      );
      expect(
        cardName(const PlayingCard(suit: CardSuit.hearts, rank: CardRank.nine)),
        "Дев'ятка чирв",
      );
      expect(suitName(CardSuit.clubs), 'Трефи');
      for (final suit in CardSuit.values) {
        for (final rank in CardRank.values) {
          final name = cardName(PlayingCard(suit: suit, rank: rank));
          // An unresolved key would leak as `game.ranks.*` text.
          expect(name, isNot(contains('game.')), reason: '$rank $suit');
          expect(name, isNot(contains(' of ')), reason: '$rank $suit');
        }
      }
    });
  });
}
