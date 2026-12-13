import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';
import 'package:street_bridge/features/game/presentation/widgets/round_summary_banner.dart';

final class _EnAssetLoader extends AssetLoader {
  const _EnAssetLoader(this.translations);

  final Map<String, dynamic> translations;

  @override
  Future<Map<String, dynamic>?> load(String path, Locale locale) async =>
      translations;
}

late Map<String, dynamic> _enTranslations;

const _players = [
  SanitizedSeatSummary(
    seatIndex: 0,
    userId: 'uid-0',
    displayName: 'Guest_0001',
    cardCount: 0,
  ),
  SanitizedSeatSummary(
    seatIndex: 1,
    userId: 'uid-1',
    displayName: 'Guest_0002',
    cardCount: 2,
  ),
];

RoundEndedEvent _summary({
  RoundEndReason reason = RoundEndReason.emptyHand,
  List<PlayingCard>? lastMove = const [
    PlayingCard(suit: CardSuit.hearts, rank: CardRank.nine),
    PlayingCard(suit: CardSuit.spades, rank: CardRank.nine),
  ],
}) => RoundEndedEvent(
  roundNumber: 2,
  reason: reason,
  finisherSeatIndex: reason == RoundEndReason.emptyHand ? 0 : null,
  trailingJackCount: 0,
  handPenalties: const {0: 0, 1: 25},
  roundScoreDeltas: const {0: 0, 1: 25},
  updatedMatchScores: const {0: 10, 1: 60},
  resetToZeroSeatIndices: const [],
  finalHands: const {
    0: [],
    1: [
      PlayingCard(suit: CardSuit.clubs, rank: CardRank.queen),
      PlayingCard(suit: CardSuit.diamonds, rank: CardRank.ace),
    ],
  },
  finisherLastMove: reason == RoundEndReason.emptyHand ? lastMove : null,
);

Future<void> _pump(
  WidgetTester tester, {
  required RoundEndedEvent summary,
  bool hasConfirmed = false,
  List<int> confirmed = const [],
  int remainingSeconds = 0,
  VoidCallback? onContinue,
  Size viewport = const Size(390, 844),
}) async {
  tester.view
    ..physicalSize = viewport
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    EasyLocalization(
      supportedLocales: const [Locale('en')],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      assetLoader: _EnAssetLoader(_enTranslations),
      child: Builder(
        builder: (context) => MaterialApp(
          localizationsDelegates: context.localizationDelegates,
          supportedLocales: context.supportedLocales,
          locale: context.locale,
          home: Scaffold(
            body: RoundSummaryBanner(
              summary: summary,
              players: _players,
              confirmedSeatIndices: confirmed,
              hasConfirmed: hasConfirmed,
              remainingSeconds: remainingSeconds,
              onContinue: onContinue ?? () {},
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await EasyLocalization.ensureInitialized();
    _enTranslations = jsonDecode(
      File('assets/translations/en.json').readAsStringSync(),
    ) as Map<String, dynamic>;
  });

  testWidgets('shows the finisher last move and remaining hands', (
    tester,
  ) async {
    var tapped = 0;
    await _pump(
      tester,
      summary: _summary(),
      remainingSeconds: 42,
      onContinue: () => tapped += 1,
    );

    expect(tester.takeException(), isNull);
    expect(find.text('LAST MOVE'), findsOneWidget);
    expect(find.text('Q'), findsOneWidget);
    expect(find.text('A'), findsOneWidget);
    expect(find.text('9'), findsNWidgets(2));
    expect(find.text('Next round starts in 42s'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    expect(tapped, 1);
  });

  testWidgets('Bridge! shows remaining hands only, no last move', (
    tester,
  ) async {
    await _pump(tester, summary: _summary(reason: RoundEndReason.bridge));

    expect(find.text('LAST MOVE'), findsNothing);
    expect(find.text('No cards left'), findsOneWidget);
    expect(find.text('Q'), findsOneWidget);
  });

  testWidgets('after Continue lists who has not confirmed and disables it', (
    tester,
  ) async {
    var tapped = 0;
    await _pump(
      tester,
      summary: _summary(),
      hasConfirmed: true,
      confirmed: const [0],
      remainingSeconds: 30,
      onContinue: () => tapped += 1,
    );

    expect(find.text('Waiting for: Guest_0002'), findsOneWidget);
    expect(find.text('Waiting…'), findsOneWidget);
    await tester.tap(find.text('Waiting…'));
    expect(tapped, 0);
  });
}
