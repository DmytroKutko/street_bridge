import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:street_bridge/features/game/domain/entities/multiplayer_player_view.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';
import 'package:street_bridge/features/game/presentation/bloc/game_state.dart';
import 'package:street_bridge/features/game/presentation/flame/table_layout_metrics.dart';
import 'package:street_bridge/features/game/presentation/widgets/active_match_hud.dart';
import 'package:street_bridge/features/game/presentation/widgets/opponent_pills.dart';
import 'package:street_bridge/features/game/presentation/widgets/player_score_pill.dart';

import '../../../../helpers/file_translations_loader.dart';

const _viewports = [
  Size(390, 844), // phone
  Size(360, 640), // small phone
  Size(390, 560), // short phone-width window
  Size(500, 500), // smallest Chrome window
  Size(768, 1024), // tablet portrait
  Size(1024, 768), // tablet landscape
  Size(1024, 600), // short and narrow
  Size(900, 500),
  Size(600, 480),
  Size(1280, 720), // laptop
  Size(1280, 600), // short laptop window
  Size(1120, 480),
  Size(1440, 900),
  Size(1920, 1080), // full HD
  Size(2560, 1080), // ultrawide
  Size(3440, 1440),
];

/// Where `table_*_players.png` draws each opponent, in fractions of the
/// sprite: the x center and top of the head, and the face with the cards.
const Map<OpponentSlot, ({Offset head, Rect face, Rect cards})> _characters = {
  OpponentSlot.left: (
    head: Offset(0.325, 0.307),
    face: Rect.fromLTRB(0.300, 0.350, 0.345, 0.425),
    cards: Rect.fromLTRB(0.355, 0.440, 0.390, 0.500),
  ),
  OpponentSlot.top: (
    head: Offset(0.500, 0.174),
    face: Rect.fromLTRB(0.485, 0.215, 0.515, 0.275),
    cards: Rect.fromLTRB(0.480, 0.293, 0.520, 0.345),
  ),
  OpponentSlot.right: (
    head: Offset(0.675, 0.307),
    face: Rect.fromLTRB(0.655, 0.350, 0.700, 0.425),
    cards: Rect.fromLTRB(0.610, 0.440, 0.645, 0.500),
  ),
};

/// Sizes measured in Chrome with the production fonts (the test font is far
/// wider): `Bot_1234`, and a nickname of the maximum 16 characters.
typedef _PillSizes = ({Size usual, Size longest, Size ownPanel});

const _PillSizes _compact = (
  usual: Size(102, 47),
  longest: Size(178, 47),
  ownPanel: Size(252, 70),
);
const _PillSizes _full = (
  usual: Size(174, 56),
  longest: Size(214, 56),
  ownPanel: Size(415, 56),
);
const _topControls = Size(124, 40);

List<OpponentSlot> _slotsFor(int players) => switch (players) {
  2 => const [OpponentSlot.top],
  3 => const [OpponentSlot.left, OpponentSlot.top],
  _ => OpponentSlot.values,
};

const _names = ['Guest_0001', 'Bot_1001', 'Bot_1002', 'Bot_1003'];

MultiplayerPlayerView _view(List<String> names, {required int activeSeat}) {
  return MultiplayerPlayerView(
    matchId: 'match-1',
    tableId: 'table-1',
    stateVersion: 1,
    matchStatus: MultiplayerMatchStatus.inProgress,
    handChannelTopic: 'hand:match-1:secret',
    view: SanitizedPlayerView(
      tableId: 'table-1',
      hostUserId: 'uid-0',
      status: TableSessionStatus.playing,
      viewerSeatIndex: 0,
      matchNumber: 1,
      matchStatus: MatchStatus.inProgress,
      roundNumber: 1,
      hand: const [],
      players: [
        for (final (index, name) in names.indexed)
          SanitizedSeatSummary(
            seatIndex: index,
            userId: index == 0 ? 'uid-0' : 'bot:$index',
            displayName: name,
            cardCount: 5,
            isBot: index > 0,
          ),
      ],
      drawDeckCount: 10,
      topDiscardCard: const PlayingCard(
        suit: CardSuit.clubs,
        rank: CardRank.king,
      ),
      activeSuit: CardSuit.clubs,
      topRank: CardRank.king,
      consecutiveSameRankCount: 1,
      matchScores: const {},
      tableLosses: const {},
      activeSeatIndex: activeSeat,
      hasDrawnThisTurn: false,
      uncoveredSixPending: false,
      winnerSeatIndex: null,
      loserSeatIndices: const [],
    ),
  );
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await EasyLocalization.ensureInitialized();
  });

  Future<void> pumpHud(
    WidgetTester tester, {
    required List<String> names,
    required Size viewport,
    Locale locale = const Locale('en'),
    int activeSeat = 1,
  }) async {
    tester.view
      ..physicalSize = viewport
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      localizedTestApp(
        locale: locale,
        child: Scaffold(
          body: ActiveMatchHud(
            gameState: GameState(
              status: GameStatus.active,
              playerView: _view(names, activeSeat: activeSeat),
            ),
            sfxEnabled: true,
            onToggleSfx: () {},
            onLeaveConfirmed: () {},
            onPlayTurn: () {},
            onClearDraft: () {},
            onDrawCard: () {},
            onPassTurn: () {},
            onDiscardTapped: () {},
            onLastMoveExpired: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Lays out pills of fixed [sizes] and checks each against its character and
  /// the rest of the table. Returns the pills by slot.
  Future<Map<OpponentSlot, Rect>> layOut(
    WidgetTester tester, {
    required Size viewport,
    required Map<OpponentSlot, Size> sizes,
  }) async {
    tester.view
      ..physicalSize = viewport
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final metrics = TableLayoutMetrics.compute(
      Vector2(viewport.width, viewport.height),
    );
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: CustomMultiChildLayout(
          delegate: OpponentPillsLayout(metrics),
          children: [
            for (final MapEntry(key: slot, value: size) in sizes.entries)
              LayoutId(
                id: slot,
                child: SizedBox.fromSize(key: ValueKey(slot), size: size),
              ),
          ],
        ),
      ),
    );
    final pills = {
      for (final slot in sizes.keys)
        slot: tester.getRect(find.byKey(ValueKey(slot))),
    };

    final sprite = metrics.tableSpriteTopLeft & metrics.tableSize;
    Rect onTable(Rect r) => Rect.fromLTRB(
      sprite.left + sprite.width * r.left,
      sprite.top + sprite.height * r.top,
      sprite.left + sprite.width * r.right,
      sprite.top + sprite.height * r.bottom,
    );
    final obstacles = {
      'own panel':
          const Offset(12, 8) & (metrics.isPhone ? _compact : _full).ownPanel,
      'SFX / exit buttons':
          Offset(viewport.width - 12 - _topControls.width, 8) & _topControls,
      'discard pile': Rect.fromCenter(
        center: metrics.discardPos.toOffset(),
        width: metrics.discardCardSize.x,
        height: metrics.discardCardSize.y,
      ),
      for (final slot in sizes.keys) ...{
        '${slot.name} face': onTable(_characters[slot]!.face),
        '${slot.name} cards': onTable(_characters[slot]!.cards),
      },
      for (final slot in sizes.keys) '${slot.name} pill': pills[slot]!,
    };

    for (final MapEntry(key: slot, value: pill) in pills.entries) {
      final reason = '${slot.name} pill $pill on $viewport';
      final head = _characters[slot]!.head;
      final headX = sprite.left + sprite.width * head.dx;
      final headTop = sprite.top + sprite.height * head.dy;

      expect(pill.left, greaterThanOrEqualTo(0), reason: reason);
      expect(pill.top, greaterThanOrEqualTo(0), reason: reason);
      expect(pill.right, lessThanOrEqualTo(viewport.width), reason: reason);
      expect(
        pill.bottom,
        inInclusiveRange(headTop - 12, headTop),
        reason: reason,
      );
      expect(headX, inExclusiveRange(pill.left, pill.right), reason: reason);
      for (final MapEntry(key: name, value: rect) in obstacles.entries) {
        if (name == '${slot.name} pill') continue;
        expect(pill.overlaps(rect), isFalse, reason: '$reason covers $name');
      }
    }
    return pills;
  }

  _PillSizes pillSizes(Size viewport) =>
      viewport.width < 600 ? _compact : _full;

  group('layout', () {
    for (final viewport in _viewports) {
      final name = '${viewport.width.toInt()}x${viewport.height.toInt()}';

      testWidgets('should hang each pill over its character on $name', (
        tester,
      ) async {
        final usual = pillSizes(viewport).usual;
        for (final players in [2, 3, 4]) {
          final pills = await layOut(
            tester,
            viewport: viewport,
            sizes: {for (final slot in _slotsFor(players)) slot: usual},
          );
          for (final pill in pills.values) {
            expect(
              pill.width,
              closeTo(usual.width, 0.01),
              reason: 'no need to shorten $pill',
            );
          }

          final axisX = viewport.width / 2;
          expect(pills[OpponentSlot.top]!.center.dx, closeTo(axisX, 0.01));
          if (players == 4) {
            final left = pills[OpponentSlot.left]!;
            final right = pills[OpponentSlot.right]!;
            expect(axisX - left.right, closeTo(right.left - axisX, 0.01));
            expect(left.bottom, closeTo(right.bottom, 0.01));
          }
        }
      });

      testWidgets('should keep the longest nicknames clear on $name', (
        tester,
      ) async {
        final sizes = pillSizes(viewport);
        for (final long in [
          OpponentSlot.values.toSet(),
          for (final slot in OpponentSlot.values) {slot},
        ]) {
          await layOut(
            tester,
            viewport: viewport,
            sizes: {
              for (final slot in OpponentSlot.values)
                slot: long.contains(slot) ? sizes.longest : sizes.usual,
            },
          );
        }
      });
    }

    testWidgets('should follow the characters while the window is resized', (
      tester,
    ) async {
      for (var width = 2600.0; width >= 360; width -= 35) {
        for (final height in [480.0, 560.0, 700.0, 900.0, 1200.0]) {
          final viewport = Size(width, height);
          final usual = pillSizes(viewport).usual;
          await layOut(
            tester,
            viewport: viewport,
            sizes: {for (final slot in OpponentSlot.values) slot: usual},
          );
        }
      }
    });

    testWidgets('should center side pills on the heads when there is room', (
      tester,
    ) async {
      for (final viewport in const [
        Size(768, 1024),
        Size(1024, 768),
        Size(1280, 600),
        Size(1920, 1080),
        Size(2560, 1080),
      ]) {
        final spriteW = TableLayoutMetrics.compute(
          Vector2(viewport.width, viewport.height),
        ).tableSize.x;
        final pills = await layOut(
          tester,
          viewport: viewport,
          sizes: {for (final slot in OpponentSlot.values) slot: _full.usual},
        );
        final axisX = viewport.width / 2;
        expect(
          pills[OpponentSlot.left]!.center.dx,
          closeTo(axisX - spriteW * 0.175, 0.01),
        );
        expect(
          pills[OpponentSlot.right]!.center.dx,
          closeTo(axisX + spriteW * 0.175, 0.01),
        );
      }
    });
  });

  group('HUD', () {
    Rect pillOf(WidgetTester tester, String name) => tester.getRect(
      find.byWidgetPredicate(
        (w) => w is PlayerScorePill && w.displayName == name,
      ),
    );

    for (final locale in const [Locale('en'), Locale('uk')]) {
      testWidgets('should seat opponents clockwise at 2-4 players ($locale)', (
        tester,
      ) async {
        const viewport = Size(1920, 1080);
        for (final players in [2, 3, 4]) {
          await pumpHud(
            tester,
            names: _names.sublist(0, players),
            viewport: viewport,
            locale: locale,
          );
          expect(find.byType(PlayerScorePill), findsNWidgets(players));
          for (final (index, slot) in _slotsFor(players).indexed) {
            final x = pillOf(tester, _names[index + 1]).center.dx;
            final expected = switch (slot) {
              OpponentSlot.left => lessThan(viewport.width / 2 - 200),
              OpponentSlot.top => closeTo(viewport.width / 2, 0.01),
              OpponentSlot.right => greaterThan(viewport.width / 2 + 200),
            };
            expect(x, expected, reason: '${slot.name} at $players players');
          }
        }
        expect(tester.takeException(), isNull);
      });
    }

    for (final viewport in const [Size(360, 640), Size(390, 560)]) {
      testWidgets('should shorten names without overflow on $viewport', (
        tester,
      ) async {
        const names = [
          'Guest_0001',
          'Oleksandr_Kovalh',
          'Maksymilian_2026',
          'Wolodymyr_Shevch',
        ];
        await pumpHud(
          tester,
          names: names,
          viewport: viewport,
          locale: const Locale('uk'),
        );
        for (final name in names.skip(1)) {
          final pill = pillOf(tester, name);
          expect(pill.left, greaterThanOrEqualTo(0));
          expect(pill.right, lessThanOrEqualTo(viewport.width));
        }
        expect(tester.takeException(), isNull);
      });
    }
  });
}
