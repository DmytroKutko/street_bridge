import 'package:flame/components.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:street_bridge/core/audio/audio_service.dart';
import 'package:street_bridge/features/game/domain/entities/multiplayer_player_view.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';
import 'package:street_bridge/features/game/presentation/bloc/game_state.dart';
import 'package:street_bridge/features/game/presentation/flame/street_bridge_game.dart';

class _MockAudioService extends Mock implements AudioService;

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
      () => StreetBridgeGame(audioService: audioService),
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
      'should adapt responsive layout across Phone, Tablet Portrait, Tablet Landscape, and Desktop',
      () => StreetBridgeGame(audioService: audioService),
      (game) async {
        final viewports = <Vector2>[
          Vector2(390, 844), // Phone Portrait
          Vector2(834, 1194), // Tablet Portrait
          Vector2(1194, 834), // Tablet Landscape
          Vector2(1440, 900), // Desktop
        ];

        for (final vp in viewports) {
          game.onGameResize(vp);
          final m = game.layoutMetrics;
          expect(m.viewportSize.x, vp.x);
          expect(m.viewportSize.y, vp.y);
          expect(m.isPhone, vp.x < 600);
          expect(m.handCenter.y, lessThan(vp.y));
          expect(m.discardPos.y, lessThan(m.handCenter.y));
          expect(m.drawDeckPos.x, greaterThan(0));
          expect(m.drawDeckPos.x, lessThan(vp.x));
        }
      },
    );
  });
}
