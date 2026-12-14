import 'package:flutter_test/flutter_test.dart';
import 'package:street_bridge/features/game/domain/entities/multiplayer_player_view.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';
import 'package:street_bridge/features/game/domain/usecases/compute_draft_turn_use_case.dart';
import 'package:street_bridge/features/game/presentation/bloc/game_reducer.dart';
import 'package:street_bridge/features/game/presentation/bloc/game_state.dart';

const _queenHearts = PlayingCard(suit: CardSuit.hearts, rank: CardRank.queen);
const _jackClubs = PlayingCard(suit: CardSuit.clubs, rank: CardRank.jack);

const _play = CardsPlayedEvent(
  seatIndex: 1,
  cards: [_queenHearts, _jackClubs],
  declaredSuit: CardSuit.diamonds,
  activeSuit: CardSuit.diamonds,
  consecutiveSameRankCount: 1,
);

MultiplayerPlayerView _view({
  int version = 2,
  int round = 1,
  String matchId = 'match-1',
  PlayingCard top = _jackClubs,
}) => MultiplayerPlayerView(
  matchId: matchId,
  tableId: 'table-1',
  stateVersion: version,
  matchStatus: MultiplayerMatchStatus.inProgress,
  handChannelTopic: 'hand:$matchId:secret',
  view: SanitizedPlayerView(
    tableId: 'table-1',
    hostUserId: 'uid-0',
    status: TableSessionStatus.playing,
    viewerSeatIndex: 0,
    matchNumber: 1,
    matchStatus: MatchStatus.inProgress,
    roundNumber: round,
    hand: const [PlayingCard(suit: CardSuit.spades, rank: CardRank.six)],
    players: const [
      SanitizedSeatSummary(
        seatIndex: 0,
        userId: 'uid-0',
        displayName: 'Guest_0001',
        cardCount: 1,
      ),
      SanitizedSeatSummary(
        seatIndex: 1,
        userId: 'bot:1001',
        displayName: 'Bot_1001',
        cardCount: 3,
        isBot: true,
      ),
    ],
    drawDeckCount: 10,
    topDiscardCard: top,
    activeSuit: CardSuit.diamonds,
    topRank: top.rank,
    consecutiveSameRankCount: 1,
    matchScores: const {0: 0, 1: 0},
    tableLosses: const {0: 0, 1: 0},
    activeSeatIndex: 0,
    hasDrawnThisTurn: false,
    uncoveredSixPending: false,
    winnerSeatIndex: null,
    loserSeatIndices: const [],
  ),
);

GameState _apply(
  GameState current,
  MultiplayerPlayerView view, {
  List<TurnEvent>? events,
}) => applyPlayerViewSnapshot(
  current: current,
  playerView: view,
  computeDraft: const ComputeDraftTurnUseCaseImpl(),
  serverNow: DateTime.utc(2026, 12, 14),
  events: events,
).state;

void main() {
  group('last move tracking', () {
    test('should keep the latest card play of the events batch', () {
      final state = _apply(
        const GameState(),
        _view(),
        events: const [
          CardDrawnEvent(seatIndex: 0, count: 1, voluntary: true),
          _play,
        ],
      );
      expect(state.lastPlayedMove, _play);
      expect(state.lastMoveOnDiscard, _play);
    });

    test('should keep the open panel for a resync of the same version', () {
      final open = _apply(
        const GameState(),
        _view(),
        events: const [_play],
      ).copyWith(isLastMoveVisible: true);
      final resynced = _apply(open, _view());
      expect(resynced.isLastMoveVisible, isTrue);
      expect(resynced.lastPlayedMove, _play);
    });

    test('should close the panel when a newer version arrives', () {
      final open = _apply(
        const GameState(),
        _view(),
        events: const [_play],
      ).copyWith(isLastMoveVisible: true);
      final next = _apply(open, _view(version: 3));
      expect(next.isLastMoveVisible, isFalse);
      expect(next.lastPlayedMove, _play);
    });

    test('should forget the play when the next round is dealt', () {
      final played = _apply(const GameState(), _view(), events: const [_play]);
      final nextRound = _apply(played, _view(version: 4, round: 2));
      expect(nextRound.lastPlayedMove, isNull);
    });

    test('should not explain a top card the play did not put down', () {
      final state = _apply(
        const GameState(),
        _view(top: _queenHearts),
        events: const [_play],
      );
      expect(state.lastMoveOnDiscard, isNull);
    });

    test('should take the play from a public turn_resolved batch', () {
      final state = applyTurnEventBatch(
        current: const GameState(isLastMoveVisible: true),
        events: const [_play],
      ).state;
      expect(state.lastPlayedMove, _play);
      expect(state.isLastMoveVisible, isFalse);
    });
  });
}
