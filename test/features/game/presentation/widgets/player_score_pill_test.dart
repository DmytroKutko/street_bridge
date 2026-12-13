import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:street_bridge/core/widgets/player_status_dot.dart';
import 'package:street_bridge/features/game/presentation/widgets/player_score_pill.dart';

import '../../../../helpers/file_translations_loader.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await EasyLocalization.ensureInitialized();
  });

  testWidgets(
    'PlayerScorePill keeps displayName and long turn badge visible without overflow on narrow Phone width',
    (tester) async {
      await tester.pumpWidget(
        localizedTestApp(
          child: const Scaffold(
            body: SizedBox(
              width: 240,
              child: Align(
                alignment: Alignment.topLeft,
                child: PlayerScorePill(
                  displayName: 'Guest_2223',
                  cardCount: 5,
                  matchScore: 0,
                  tableLosses: 0,
                  isActiveTurn: false,
                  isConnected: true,
                  isSelf: true,
                  compact: true,
                  turnBadgeLabel: "Guest_8039's Turn",
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Guest_2223'), findsOneWidget);
      expect(find.text("GUEST_8039'S TURN"), findsOneWidget);
      expect(find.text('0/125 • L:0'), findsOneWidget);
    },
  );

  testWidgets(
    'PlayerScorePill shows the robot icon instead of the dot for bots',
    (tester) async {
      await tester.pumpWidget(
        localizedTestApp(
          child: const Scaffold(
            body: Center(
              child: PlayerScorePill(
                displayName: 'Bot_1234',
                cardCount: 5,
                matchScore: 0,
                tableLosses: 0,
                isActiveTurn: true,
                isConnected: true,
                isBot: true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey<String>('bot_icon')), findsOneWidget);
      expect(find.byType(PlayerStatusDot), findsNothing);
      expect(find.text('Bot_1234'), findsOneWidget);
    },
  );
}
