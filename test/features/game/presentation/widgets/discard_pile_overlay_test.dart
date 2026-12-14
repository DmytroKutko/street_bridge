import 'package:easy_localization/easy_localization.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';
import 'package:street_bridge/features/game/presentation/flame/table_layout_metrics.dart';
import 'package:street_bridge/features/game/presentation/widgets/discard_pile_overlay.dart';
import 'package:street_bridge/features/game/presentation/widgets/last_move_panel.dart';
import 'package:street_bridge/features/game/presentation/widgets/mini_card.dart';

import '../../../../helpers/file_translations_loader.dart';

const _queenHearts = PlayingCard(suit: CardSuit.hearts, rank: CardRank.queen);
const _jackClubs = PlayingCard(suit: CardSuit.clubs, rank: CardRank.jack);
const _kingSpades = PlayingCard(suit: CardSuit.spades, rank: CardRank.king);

const _botPlay = CardsPlayedEvent(
  seatIndex: 1,
  cards: [_queenHearts, _jackClubs],
  declaredSuit: CardSuit.diamonds,
  activeSuit: CardSuit.diamonds,
  consecutiveSameRankCount: 1,
);

SanitizedPlayerView _view({
  PlayingCard? top = _jackClubs,
  CardSuit activeSuit = CardSuit.diamonds,
  String botName = 'Bot_1001',
}) => SanitizedPlayerView(
  tableId: 'table-1',
  hostUserId: 'uid-0',
  status: TableSessionStatus.playing,
  viewerSeatIndex: 0,
  matchNumber: 1,
  matchStatus: MatchStatus.inProgress,
  roundNumber: 1,
  hand: const [],
  players: [
    const SanitizedSeatSummary(
      seatIndex: 0,
      userId: 'uid-0',
      displayName: 'Guest_0001',
      cardCount: 4,
    ),
    SanitizedSeatSummary(
      seatIndex: 1,
      userId: 'bot:1001',
      displayName: botName,
      cardCount: 3,
      isBot: true,
    ),
  ],
  drawDeckCount: 10,
  topDiscardCard: top,
  activeSuit: activeSuit,
  topRank: top?.rank,
  consecutiveSameRankCount: 1,
  matchScores: const {0: 0, 1: 0},
  tableLosses: const {0: 0, 1: 0},
  activeSeatIndex: 0,
  hasDrawnThisTurn: false,
  uncoveredSixPending: false,
  winnerSeatIndex: null,
  loserSeatIndices: const [],
);

Finder _semantics(String identifier) => find.byWidgetPredicate(
  (widget) => widget is Semantics && widget.properties.identifier == identifier,
);

String? _label(WidgetTester tester, String identifier) =>
    tester.widget<Semantics>(_semantics(identifier)).properties.label;

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await EasyLocalization.ensureInitialized();
  });

  late int discardTaps;
  late int expired;
  late int tableTaps;

  setUp(() {
    discardTaps = 0;
    expired = 0;
    tableTaps = 0;
  });

  Future<TableLayoutMetrics> pump(
    WidgetTester tester, {
    SanitizedPlayerView? view,
    CardsPlayedEvent? lastMove = _botPlay,
    bool visible = false,
    Locale locale = const Locale('en'),
    Size viewport = const Size(390, 844),
  }) async {
    tester.view
      ..physicalSize = viewport
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final metrics = TableLayoutMetrics.compute(
      Vector2(viewport.width, viewport.height),
    );
    await tester.pumpWidget(
      localizedTestApp(
        locale: locale,
        child: Scaffold(
          body: Stack(
            fit: StackFit.expand,
            children: [
              // Stands in for the Flame canvas under the overlay.
              GestureDetector(
                key: const ValueKey<String>('table'),
                behavior: HitTestBehavior.opaque,
                onTap: () => tableTaps++,
              ),
              DiscardPileOverlay(
                metrics: metrics,
                view: view ?? _view(),
                lastMove: lastMove,
                isLastMoveVisible: visible,
                onDiscardTapped: () => discardTaps++,
                onLastMoveExpired: () => expired++,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return metrics;
  }

  group('declared suit badge', () {
    testWidgets('should show the suit chosen with a Jack under the pile', (
      tester,
    ) async {
      final metrics = await pump(tester);

      final badge = find.byKey(
        const ValueKey<String>('game_declared_suit_diamonds'),
      );
      expect(badge, findsOneWidget);
      expect(_label(tester, 'game_declared_suit'), 'Suit in play: Diamonds');
      final rect = tester.getRect(badge);
      expect(rect.center.dx, closeTo(metrics.suitPillPos.x, 0.5));
      // Directly under the discard card, without covering it.
      expect(
        rect.top,
        greaterThanOrEqualTo(
          metrics.discardPos.y + metrics.discardCardSize.y / 2,
        ),
      );
    });

    testWidgets('should name the suit in Ukrainian', (tester) async {
      await pump(tester, locale: const Locale('uk'));
      expect(_label(tester, 'game_declared_suit'), 'Масть у грі: Бубни');
    });

    testWidgets('should hide the badge when no Jack is on top', (tester) async {
      await pump(tester, view: _view(top: _kingSpades));
      expect(_semantics('game_declared_suit'), findsNothing);
    });

    testWidgets('should render nothing while the pile is empty', (
      tester,
    ) async {
      await pump(tester, view: _view(top: null));
      expect(_semantics('game_discard_pile'), findsNothing);
    });
  });

  group('last move panel', () {
    testWidgets('should report a tap on the top discard card', (tester) async {
      await pump(tester);
      await tester.tap(find.byKey(const ValueKey<String>('game_discard_pile')));
      expect(discardTaps, 1);
      expect(find.byType(LastMovePanel), findsNothing);
    });

    testWidgets('should list the player and the cards in play order', (
      tester,
    ) async {
      await pump(tester, visible: true);

      expect(find.text('LAST MOVE'), findsOneWidget);
      expect(find.text('Bot_1001'), findsOneWidget);
      final cards = tester.widgetList<MiniCard>(find.byType(MiniCard));
      expect(cards.map((c) => c.card), const [_queenHearts, _jackClubs]);
      expect(
        _label(tester, 'game_last_move_panel'),
        'Last move by Bot_1001: Queen of Hearts, Jack of Clubs. '
        'Suit in play: Diamonds',
      );
    });

    testWidgets('should describe the move in Ukrainian', (tester) async {
      await pump(tester, visible: true, locale: const Locale('uk'));
      expect(find.text('ОСТАННІЙ ХІД'), findsOneWidget);
      expect(
        _label(tester, 'game_last_move_panel'),
        'Останній хід — Bot_1001: Дама чирв, Валет треф. '
        'Масть у грі: Бубни',
      );
    });

    testWidgets('should say when the move behind the top card is unknown', (
      tester,
    ) async {
      await pump(tester, visible: true, lastMove: null);
      expect(find.text('This move was not received'), findsOneWidget);
      expect(find.byType(MiniCard), findsNothing);
    });

    for (final viewport in const [
      Size(360, 740),
      Size(390, 844),
      Size(834, 1194),
      Size(1440, 900),
    ]) {
      testWidgets('should sit above the pile and pass taps through on '
          '$viewport', (tester) async {
        final metrics = await pump(
          tester,
          visible: true,
          viewport: viewport,
          locale: const Locale('uk'),
          view: _view(botName: 'Bot_1001_з_дуже_довгим_іменем'),
        );

        final panel = tester.getRect(find.byType(LastMovePanel));
        final discardTop = metrics.discardPos.y - metrics.discardCardSize.y / 2;
        expect(panel.bottom, lessThanOrEqualTo(discardTop));
        expect(panel.left, greaterThanOrEqualTo(0));
        expect(panel.right, lessThanOrEqualTo(viewport.width));
        // Clear of the hand (and the action buttons below it).
        final handTop = metrics.handCenter.y - metrics.handCardSize.y / 2;
        expect(panel.bottom, lessThan(handTop));
        expect(tester.takeException(), isNull);

        // No modal barrier: a tap on the panel reaches the table below.
        await tester.tapAt(panel.center);
        expect(tableTaps, 1);
        // A second tap on the card toggles it closed via the bloc.
        await tester.tap(
          find.byKey(const ValueKey<String>('game_discard_pile')),
        );
        expect(discardTaps, 1);
      });
    }

    testWidgets('should expire after a few seconds', (tester) async {
      await pump(tester, visible: true);
      await tester.pump(const Duration(seconds: 4));
      expect(expired, 0);
      await tester.pump(const Duration(seconds: 2));
      expect(expired, 1);
    });
  });
}
