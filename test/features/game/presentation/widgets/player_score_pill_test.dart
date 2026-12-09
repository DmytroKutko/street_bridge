import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:street_bridge/features/game/presentation/widgets/player_score_pill.dart';

void main() {
  testWidgets(
    'PlayerScorePill keeps displayName and long turn badge visible without overflow on narrow Phone width',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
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

      expect(tester.takeException(), isNull);
      expect(find.text('Guest_2223'), findsOneWidget);
      expect(find.text("GUEST_8039'S TURN"), findsOneWidget);
      expect(find.text('0/125 • L:0'), findsOneWidget);
    },
  );
}
