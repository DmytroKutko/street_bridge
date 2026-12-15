import 'package:flame/components.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:street_bridge/core/audio/audio_service.dart';
import 'package:street_bridge/features/game/domain/entities/draft_turn_state.dart';
import 'package:street_bridge/features/game/domain/entities/game_realtime_event.dart';
import 'package:street_bridge/features/game/domain/entities/multiplayer_player_view.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';
import 'package:street_bridge/features/game/domain/usecases/compute_draft_turn_use_case.dart';
import 'package:street_bridge/features/game/presentation/bloc/game_realtime_reducer.dart';
import 'package:street_bridge/features/game/presentation/bloc/game_state.dart';
import 'package:street_bridge/features/game/presentation/flame/components/discard_pile_component.dart';
import 'package:street_bridge/features/game/presentation/flame/components/player_hand_component.dart';
import 'package:street_bridge/features/game/presentation/flame/components/procedural_card_component.dart';
import 'package:street_bridge/features/game/presentation/flame/street_bridge_game.dart';
import 'package:street_bridge/features/game/presentation/flame/table_labels.dart';
import 'package:street_bridge/features/game/presentation/flame/table_layout_metrics.dart';

class _MockAudioService extends Mock implements AudioService;

class _MockComputeDraft extends Mock implements ComputeDraftTurnUseCase;

MultiplayerPlayerView _sampleView({int roundNumber = 1, int activeSeat = 0}) {
  return MultiplayerPlayerView(
    matchId: 'match-flame-1',
    tableId: 'table-flame-1',
    stateVersion: 1,
    matchStatus: MultiplayerMatchStatus.inProgress,
    handChannelTopic: 'hand:match-flame-1:secret',
    view: SanitizedPlayerView(
      tableId: 'table-flame-1',
      hostUserId: 'uid-0',
      status: TableSessionStatus.playing,
      viewerSeatIndex: 0,
      matchNumber: 1,
      matchStatus: MatchStatus.inProgress,
      roundNumber: roundNumber,
      hand: const [
        PlayingCard(suit: CardSuit.spades, rank: CardRank.nine),
        PlayingCard(suit: CardSuit.hearts, rank: CardRank.nine),
        PlayingCard(suit: CardSuit.clubs, rank: CardRank.jack),
      ],
      players: const [
        SanitizedSeatSummary(
          seatIndex: 0,
          userId: 'uid-0',
          displayName: 'Guest_8401',
          cardCount: 3,
        ),
        SanitizedSeatSummary(
          seatIndex: 1,
          userId: 'uid-1',
          displayName: 'Guest_4192',
          cardCount: 5,
        ),
        SanitizedSeatSummary(
          seatIndex: 2,
          userId: 'uid-2',
          displayName: 'Guest_8537',
          cardCount: 5,
        ),
      ],
      drawDeckCount: 18,
      topDiscardCard: const PlayingCard(
        suit: CardSuit.spades,
        rank: CardRank.eight,
      ),
      activeSuit: CardSuit.spades,
      topRank: CardRank.eight,
      consecutiveSameRankCount: 1,
      matchScores: const {0: 10, 1: 25, 2: 40},
      tableLosses: const {0: 0, 1: 1, 2: 0},
      activeSeatIndex: activeSeat,
      hasDrawnThisTurn: false,
      uncoveredSixPending: false,
      winnerSeatIndex: null,
      loserSeatIndices: const [],
    ),
  );
}

final _labels = TableLabels(
  deckCards: (count) => '$count CARDS',
  bridgeBanner: () => 'BRIDGE!',
);

void main() {
  late _MockAudioService audioService;

  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    registerFallbackValue(GameSfx.cardDraw);
  });

  setUp(() {
    audioService = _MockAudioService();
    when(() => audioService.play(any(), volume: any(named: 'volume')))
        .thenAnswer((_) async {});
  });

  group('StreetBridgeGame', () {
    testWithGame<StreetBridgeGame>(
      'should load cleanly, sync state, and launch sequential flights on CardDrawnEvent and CardsPlayedEvent',
      () => StreetBridgeGame(audioService: audioService, labels: _labels),
      (game) async {
        final baseView = _sampleView();
        game
          ..syncState(
            GameState(status: GameStatus.active, playerView: baseView),
          )
          ..update(0.016);

        // Initial round deal queues sequential cards across 3 seats.
        expect(
          game.activeFlyingCardCount + game.queuedFlightCount,
          greaterThan(0),
        );

        // Drain deal flights cleanly.
        for (var i = 0; i < 30; i += 1) {
          game.update(0.1);
        }
        expect(game.activeFlyingCardCount, 0);
        expect(game.queuedFlightCount, 0);

        // Trigger sequential 3-card draw event.
        game
          ..syncState(
            GameState(
              status: GameStatus.active,
              playerView: baseView,
              eventBatchId: 1,
              latestEvents: const [
                CardDrawnEvent(seatIndex: 1, count: 3, voluntary: false),
              ],
            ),
          )
          ..update(0.016);
        expect(game.activeFlyingCardCount, greaterThanOrEqualTo(1));
        expect(game.queuedFlightCount, 2);

        // Advance time so staggered draw cards launch and complete.
        for (var i = 0; i < 10; i += 1) {
          game.update(0.1);
        }
        verify(
          () =>
              audioService.play(GameSfx.cardDraw, volume: any(named: 'volume')),
        ).called(3);

        // Trigger sequential 2-card play event.
        game
          ..syncState(
            GameState(
              status: GameStatus.active,
              playerView: baseView,
              eventBatchId: 2,
              latestEvents: const [
                CardsPlayedEvent(
                  seatIndex: 0,
                  cards: [
                    PlayingCard(suit: CardSuit.spades, rank: CardRank.nine),
                    PlayingCard(suit: CardSuit.hearts, rank: CardRank.nine),
                  ],
                  activeSuit: CardSuit.hearts,
                  consecutiveSameRankCount: 2,
                ),
              ],
            ),
          )
          ..update(0.016);
        expect(game.activeFlyingCardCount, greaterThanOrEqualTo(1));
        expect(game.queuedFlightCount, 1);

        for (var i = 0; i < 8; i += 1) {
          game.update(0.1);
        }
        verify(
          () =>
              audioService.play(GameSfx.cardPlay, volume: any(named: 'volume')),
        ).called(2);
      },
    );

    testWithGame<StreetBridgeGame>(
      'should adapt responsive layout across Phone, Tablet Portrait, Tablet Landscape, and Desktop with draw deck strictly on table felt',
      () => StreetBridgeGame(audioService: audioService, labels: _labels),
      (game) async {
        final viewports = <Vector2>[
          Vector2(390, 844), // Phone Portrait (compact)
          Vector2(411, 914), // Phone Portrait (Medium_Phone)
          Vector2(800, 1280), // Tablet Portrait (Medium_Tablet)
          Vector2(1280, 800), // Tablet Landscape / Web Desktop
          Vector2(1440, 900), // Wide Desktop
        ];

        for (final vp in viewports) {
          game.onGameResize(vp);
          final m = game.layoutMetrics;
          expect(m.viewportSize.x, vp.x);
          expect(m.viewportSize.y, vp.y);
          expect(m.isPhone, vp.x < 600);
          expect(m.handCenter.y, lessThan(vp.y));
          expect(m.discardPos.y, lessThan(m.handCenter.y));

          // Draw deck and discard center must always sit inside the blue felt.
          expect(m.feltRect.contains(m.drawDeckPos.toOffset()), isTrue);
          expect(m.feltRect.contains(m.discardPos.toOffset()), isTrue);
          expect(
            m.drawDeckPos.x - m.drawDeckSize.x * 0.5,
            greaterThanOrEqualTo(m.feltRect.left - 2),
          );
          expect(
            m.drawDeckPos.x + m.drawDeckSize.x * 0.5,
            lessThan(m.discardPos.x - m.discardCardSize.x * 0.5 + 4),
          );

          // Selection lift uses the subtle natural-fan lift ratio.
          expect(
            m.handSelectedLift / m.handCardSize.y,
            closeTo(TableLayoutMetrics.selectedLiftRatio, 0.001),
          );

          // Hand top gently meets the front wooden table rim so the player
          // feels seated at the table, while stacked action buttons sit below.
          final handTopY = m.handCenter.y - m.handCardSize.y * 0.5;
          expect(m.tableRimBottomY, greaterThanOrEqualTo(handTopY));
          if (m.useStackedActionBar) {
            final handBottomY = m.handCenter.y + m.handCardSize.y * 0.5;
            final actionBarBottomY = vp.y - m.actionBarBottomOffset;
            expect(actionBarBottomY, greaterThan(handBottomY));
          }
        }
      },
    );

    testWithGame<StreetBridgeGame>(
      'should keep the top discard card centered on the pile after a resize',
      () => StreetBridgeGame(audioService: audioService, labels: _labels),
      (game) async {
        game
          ..onGameResize(Vector2(1920, 1080))
          ..syncState(
            GameState(status: GameStatus.active, playerView: _sampleView()),
          )
          ..update(0.016);

        for (final vp in [Vector2(900, 500), Vector2(390, 844)]) {
          game
            ..onGameResize(vp)
            ..update(0.016);
          final pile = game
              .descendants()
              .whereType<DiscardPileComponent>()
              .single;
          final top = pile.children.whereType<ProceduralCardComponent>().single;
          expect(top.position.x, closeTo(pile.size.x / 2, 0.01));
          expect(top.position.y, closeTo(pile.size.y / 2, 0.01));
        }
      },
    );

    testWithGame<StreetBridgeGame>(
      'should lift selected cards subtly while preserving natural left-to-right fan z-order',
      () => StreetBridgeGame(audioService: audioService, labels: _labels),
      (game) async {
        game.onGameResize(Vector2(411, 914));
        final baseView = _sampleView();
        const leftCard = PlayingCard(
          suit: CardSuit.spades,
          rank: CardRank.nine,
        );
        const middleCard = PlayingCard(
          suit: CardSuit.hearts,
          rank: CardRank.nine,
        );
        const rightCard = PlayingCard(
          suit: CardSuit.clubs,
          rank: CardRank.jack,
        );

        game
          ..syncState(
            GameState(
              status: GameStatus.active,
              playerView: baseView,
              draftTurn: const DraftTurnState(
                selectedCards: [leftCard, rightCard],
              ),
            ),
          )
          ..update(0.5);

        final handComp = game.children.whereType<PlayerHandComponent>().single;
        final cards = handComp.children
            .whereType<ProceduralCardComponent>()
            .toList();
        expect(cards, hasLength(3));

        final leftComp = cards.firstWhere((c) => c.card == leftCard);
        final midComp = cards.firstWhere((c) => c.card == middleCard);
        final rightComp = cards.firstWhere((c) => c.card == rightCard);

        // Natural left-to-right fan priority is preserved even when left & right
        // are selected around the unselected middle card.
        expect(leftComp.priority, lessThan(midComp.priority));
        expect(midComp.priority, lessThan(rightComp.priority));

        // Selected outer cards lift smoothly above the middle card.
        expect(midComp.position.y - leftComp.position.y, greaterThan(10));
        expect(midComp.position.y - rightComp.position.y, greaterThan(10));
      },
    );

    testWithGame<StreetBridgeGame>(
      'should always converge to exact uniform fan spacing across rapid draw and play updates',
      () => StreetBridgeGame(audioService: audioService, labels: _labels),
      (game) async {
        game.onGameResize(Vector2(411, 914));
        final base = _sampleView();

        MultiplayerPlayerView viewWithHand(List<PlayingCard> hand) {
          return MultiplayerPlayerView(
            matchId: base.matchId,
            tableId: base.tableId,
            stateVersion: base.stateVersion,
            matchStatus: base.matchStatus,
            handChannelTopic: base.handChannelTopic,
            view: SanitizedPlayerView(
              tableId: base.view.tableId,
              hostUserId: base.view.hostUserId,
              status: base.view.status,
              viewerSeatIndex: base.view.viewerSeatIndex,
              matchNumber: base.view.matchNumber,
              matchStatus: base.view.matchStatus,
              roundNumber: base.view.roundNumber,
              hand: hand,
              players: base.view.players,
              drawDeckCount: base.view.drawDeckCount,
              topDiscardCard: base.view.topDiscardCard,
              activeSuit: base.view.activeSuit,
              topRank: base.view.topRank,
              consecutiveSameRankCount: base.view.consecutiveSameRankCount,
              matchScores: base.view.matchScores,
              tableLosses: base.view.tableLosses,
              activeSeatIndex: base.view.activeSeatIndex,
              hasDrawnThisTurn: base.view.hasDrawnThisTurn,
              uncoveredSixPending: base.view.uncoveredSixPending,
              winnerSeatIndex: base.view.winnerSeatIndex,
              loserSeatIndices: base.view.loserSeatIndices,
            ),
          );
        }

        const c1 = PlayingCard(suit: CardSuit.diamonds, rank: CardRank.six);
        const c2 = PlayingCard(suit: CardSuit.clubs, rank: CardRank.jack);
        const c3 = PlayingCard(suit: CardSuit.hearts, rank: CardRank.eight);
        const c4 = PlayingCard(suit: CardSuit.clubs, rank: CardRank.ten);
        const c5 = PlayingCard(suit: CardSuit.spades, rank: CardRank.ace);

        // Rapid mid-animation hand growth (3 -> 4 -> 5) and shrink (5 -> 4).
        game
          ..syncState(
            GameState(
              status: GameStatus.active,
              playerView: viewWithHand(const [c1, c2, c3]),
            ),
          )
          ..update(0.05)
          ..syncState(
            GameState(
              status: GameStatus.active,
              playerView: viewWithHand(const [c1, c2, c3, c4]),
            ),
          )
          ..update(0.05)
          ..syncState(
            GameState(
              status: GameStatus.active,
              playerView: viewWithHand(const [c1, c2, c3, c4, c5]),
            ),
          )
          ..update(0.05)
          ..syncState(
            GameState(
              status: GameStatus.active,
              playerView: viewWithHand(const [c1, c2, c3, c4]),
            ),
          );

        for (var i = 0; i < 6; i += 1) {
          game.update(0.05);
        }

        final handComp = game.children.whereType<PlayerHandComponent>().single;
        final cards =
            handComp.children.whereType<ProceduralCardComponent>().toList()
              ..sort((a, b) => a.priority.compareTo(b.priority));
        expect(cards, hasLength(4));

        final step0 = cards[1].position.x - cards[0].position.x;
        final step1 = cards[2].position.x - cards[1].position.x;
        final step2 = cards[3].position.x - cards[2].position.x;
        expect(step0, greaterThan(25));
        expect(step1, closeTo(step0, 0.01));
        expect(step2, closeTo(step0, 0.01));
      },
    );

    test('computeOpponentSlots should align with illustrated table seats for 2, 3, and 4 players', () {
      SanitizedSeatSummary seat(int idx) => SanitizedSeatSummary(
        seatIndex: idx,
        userId: 'u-$idx',
        displayName: 'Guest_$idx',
        cardCount: 5,
      );

      expect(computeOpponentSlots([seat(0), seat(1)], 0), const {
        1: OpponentSlot.top,
      });
      expect(computeOpponentSlots([seat(0), seat(1), seat(2)], 0), const {
        1: OpponentSlot.left,
        2: OpponentSlot.top,
      });
      expect(
        computeOpponentSlots([seat(0), seat(1), seat(2), seat(3)], 0),
        const {
          1: OpponentSlot.left,
          2: OpponentSlot.top,
          3: OpponentSlot.right,
        },
      );
    });

    test('reduceGameRealtimeEvent ignores duplicate stateVersion PlayerStateSynced so local draft selection is never wiped', () {
      final view = _sampleView();
      const selected = PlayingCard(suit: CardSuit.spades, rank: CardRank.nine);
      final current = GameState(
        status: GameStatus.active,
        playerView: view,
        draftTurn: const DraftTurnState(selectedCards: [selected]),
      );

      final reduction = reduceGameRealtimeEvent(
        current: current,
        event: PlayerStateSyncedRealtimeEvent(
          stateVersion: view.stateVersion,
          playerView: view,
        ),
        lastAppliedEventVersion: 1,
        computeDraft: _MockComputeDraft(),
        serverNow: DateTime.utc(2026),
      );

      expect(reduction.changed, isFalse);
      expect(reduction.state.draftTurn.selectedCards, const [selected]);
    });
  });
}
