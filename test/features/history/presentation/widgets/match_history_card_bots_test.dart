import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:street_bridge/features/history/domain/entities/match_history_record.dart';
import 'package:street_bridge/features/history/presentation/widgets/match_history_card_widget.dart';

import '../../../../helpers/file_translations_loader.dart';

MatchHistoryRecord _record({required bool withBots}) => MatchHistoryRecord(
  id: 'hist-1',
  tableId: 'table-1',
  matchId: 'match-1',
  matchNumber: 1,
  endReason: 'score_over_limit',
  finishedAt: DateTime.utc(2026, 12, 8, 19, 30),
  withBots: withBots,
  players: [
    const MatchHistoryPlayerSummary(
      seatIndex: 0,
      userId: 'uid-a',
      displayName: 'Guest_1111',
      finalMatchScore: 40,
      tableLossesAfter: 0,
      isWinner: true,
      isLoser: false,
    ),
    MatchHistoryPlayerSummary(
      seatIndex: 1,
      userId: withBots ? 'bot:1234' : 'uid-b',
      displayName: withBots ? 'Bot_1234' : 'Guest_2222',
      finalMatchScore: 130,
      tableLossesAfter: 1,
      isWinner: false,
      isLoser: true,
      isBot: withBots,
    ),
  ],
);

Finder _badge() => find.byWidgetPredicate(
  (widget) =>
      widget is Semantics &&
      widget.properties.identifier == 'history_with_bots_badge',
);

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await EasyLocalization.ensureInitialized();
  });

  Future<void> pumpCard(WidgetTester tester, MatchHistoryRecord record) async {
    await tester.pumpWidget(
      localizedTestApp(
        child: Scaffold(body: MatchHistoryCardWidget(record: record)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('should show the With bots badge and a robot icon for bots', (
    tester,
  ) async {
    await pumpCard(tester, _record(withBots: true));

    expect(_badge(), findsOneWidget);
    expect(find.text('With bots'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('bot_icon')), findsOneWidget);
  });

  testWidgets('should hide the badge for human-only matches', (tester) async {
    await pumpCard(tester, _record(withBots: false));

    expect(_badge(), findsNothing);
    expect(find.byKey(const ValueKey<String>('bot_icon')), findsNothing);
  });
}
