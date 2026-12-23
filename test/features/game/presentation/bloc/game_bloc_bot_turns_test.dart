import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:street_bridge/core/audio/audio_service.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/network/connectivity_service.dart';
import 'package:street_bridge/core/network/realtime_connection_service.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/game/analytics/game_analytics.dart';
import 'package:street_bridge/features/game/domain/entities/game_realtime_event.dart';
import 'package:street_bridge/features/game/domain/entities/match_pause_state.dart';
import 'package:street_bridge/features/game/domain/entities/move_receipt.dart';
import 'package:street_bridge/features/game/domain/entities/multiplayer_player_view.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';
import 'package:street_bridge/features/game/domain/usecases/abort_match_use_case.dart';
import 'package:street_bridge/features/game/domain/usecases/advance_bot_turn_use_case.dart';
import 'package:street_bridge/features/game/domain/usecases/compute_draft_turn_use_case.dart';
import 'package:street_bridge/features/game/domain/usecases/continue_round_use_case.dart';
import 'package:street_bridge/features/game/domain/usecases/draw_card_use_case.dart';
import 'package:street_bridge/features/game/domain/usecases/get_match_state_use_case.dart';
import 'package:street_bridge/features/game/domain/usecases/get_server_now_use_case.dart';
import 'package:street_bridge/features/game/domain/usecases/pass_turn_use_case.dart';
import 'package:street_bridge/features/game/domain/usecases/pause_match_use_case.dart';
import 'package:street_bridge/features/game/domain/usecases/play_turn_use_case.dart';
import 'package:street_bridge/features/game/domain/usecases/resume_match_use_case.dart';
import 'package:street_bridge/features/game/domain/usecases/watch_game_realtime_use_case.dart';
import 'package:street_bridge/features/game/domain/usecases/watch_table_presence_use_case.dart';
import 'package:street_bridge/features/game/presentation/bloc/game_bloc.dart';
import 'package:street_bridge/features/game/presentation/bloc/game_event.dart';
import 'package:talker_flutter/talker_flutter.dart';

import '../../../../helpers/recording_analytics_service.dart';

class _MockGetMatchState extends Mock implements GetMatchStateUseCase;

class _MockPlayTurn extends Mock implements PlayTurnUseCase;

class _MockDrawCard extends Mock implements DrawCardUseCase;

class _MockPassTurn extends Mock implements PassTurnUseCase;

class _MockPauseMatch extends Mock implements PauseMatchUseCase;

class _MockResumeMatch extends Mock implements ResumeMatchUseCase;

class _MockAbortMatch extends Mock implements AbortMatchUseCase;

class _MockContinueRound extends Mock implements ContinueRoundUseCase;

class _MockAdvanceBotTurn extends Mock implements AdvanceBotTurnUseCase;

class _MockWatchRealtime extends Mock implements WatchGameRealtimeUseCase;

class _MockWatchPresence extends Mock implements WatchTablePresenceUseCase;

class _MockGetServerNow extends Mock implements GetServerNowUseCase;

class _MockConnectivity extends Mock implements ConnectivityService;

class _MockAudio extends Mock implements AudioService;

const _botSeat = 1;
const _botUserId = 'bot:1234';
final _now = DateTime.utc(2026, 12, 8, 18);

/// Seat 0 is the viewer, seat 1 a server bot, seat 2 another human.
MultiplayerPlayerView _view({
  required int version,
  int activeSeat = _botSeat,
  String hostUserId = 'uid-viewer',
  MultiplayerMatchStatus status = MultiplayerMatchStatus.inProgress,
  MatchPauseState? pauseState,
  RoundContinueState? roundContinue,
}) {
  return MultiplayerPlayerView(
    matchId: 'match-1',
    tableId: 'table-1',
    stateVersion: version,
    matchStatus: status,
    pauseState: pauseState,
    handChannelTopic: 'hand:match-1:secret',
    view: SanitizedPlayerView(
      tableId: 'table-1',
      hostUserId: hostUserId,
      status: TableSessionStatus.playing,
      viewerSeatIndex: 0,
      matchNumber: 1,
      matchStatus: MatchStatus.inProgress,
      roundNumber: 1,
      hand: const [PlayingCard(suit: CardSuit.spades, rank: CardRank.nine)],
      players: const [
        SanitizedSeatSummary(
          seatIndex: 0,
          userId: 'uid-viewer',
          displayName: 'Guest_8401',
          cardCount: 1,
        ),
        SanitizedSeatSummary(
          seatIndex: _botSeat,
          userId: _botUserId,
          displayName: 'Bot_1234',
          cardCount: 5,
          isBot: true,
        ),
        SanitizedSeatSummary(
          seatIndex: 2,
          userId: 'uid-guest',
          displayName: 'Guest_4192',
          cardCount: 5,
        ),
      ],
      drawDeckCount: 16,
      topDiscardCard: const PlayingCard(
        suit: CardSuit.spades,
        rank: CardRank.king,
      ),
      activeSuit: CardSuit.spades,
      topRank: CardRank.king,
      consecutiveSameRankCount: 1,
      matchScores: const {0: 0, 1: 0, 2: 0},
      tableLosses: const {0: 0, 1: 0, 2: 0},
      activeSeatIndex: activeSeat,
      hasDrawnThisTurn: false,
      uncoveredSixPending: false,
      winnerSeatIndex: null,
      loserSeatIndices: const [],
      roundContinue: roundContinue,
    ),
  );
}

BotMoveResult _reply(MultiplayerPlayerView view, {required bool advanced}) =>
    BotMoveResult(
      matchId: 'match-1',
      stateVersion: view.stateVersion,
      advanced: advanced,
      events: const [],
      playerView: view,
    );

// Bot pacing scaled down 10x so the real-time tests stay fast; the ratios
// (host 1 : others 3 : retry 3) match `BotTurnPacing`.
const _hostDelay = Duration(milliseconds: 100);
const _fallbackDelay = Duration(milliseconds: 300);
const _retryDelay = Duration(milliseconds: 300);

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

void main() {
  late _MockAdvanceBotTurn advanceBotTurn;
  late _MockPauseMatch pauseMatch;
  late _MockWatchRealtime watchRealtime;
  late _MockWatchPresence watchPresence;
  late _MockGetServerNow getServerNow;
  late _MockConnectivity connectivity;
  late _MockAudio audio;
  late StreamController<Either<Failure, GameRealtimeEvent>> realtime;
  late StreamController<Either<Failure, TablePresenceSnapshot>> presence;
  GameBloc? bloc;

  setUpAll(() {
    registerFallbackValue(
      const AdvanceBotTurnParams(matchId: 'm', expectedVersion: 1),
    );
    registerFallbackValue(
      const PauseMatchParams(matchId: 'm', disconnectedUserId: 'u'),
    );
    registerFallbackValue(
      const WatchGameRealtimeParams(tableId: 't', matchId: 'm'),
    );
    registerFallbackValue(const NoParams());
    registerFallbackValue(GameSfx.invalidMove);
  });

  setUp(() {
    advanceBotTurn = _MockAdvanceBotTurn();
    pauseMatch = _MockPauseMatch();
    watchRealtime = _MockWatchRealtime();
    watchPresence = _MockWatchPresence();
    getServerNow = _MockGetServerNow();
    connectivity = _MockConnectivity();
    audio = _MockAudio();
    realtime = StreamController<Either<Failure, GameRealtimeEvent>>.broadcast();
    presence =
        StreamController<Either<Failure, TablePresenceSnapshot>>.broadcast();

    when(() => watchRealtime(any())).thenAnswer((_) => realtime.stream);
    when(() => watchPresence(any())).thenAnswer((_) => presence.stream);
    when(() => connectivity.watchOnline())
        .thenAnswer((_) => const Stream<bool>.empty());
    when(() => getServerNow(any())).thenAnswer((_) => Right(_now));
    when(() => audio.play(any(), volume: any(named: 'volume')))
        .thenAnswer((_) async {});
  });

  tearDown(() async {
    await bloc?.close();
    bloc = null;
    await realtime.close();
    await presence.close();
  });

  GameBloc start(MultiplayerPlayerView initial) {
    final created =
        GameBloc.forTest(
          _MockGetMatchState(),
          _MockPlayTurn(),
          _MockDrawCard(),
          _MockPassTurn(),
          pauseMatch,
          _MockResumeMatch(),
          _MockAbortMatch(),
          _MockContinueRound(),
          advanceBotTurn,
          watchRealtime,
          watchPresence,
          const ComputeDraftTurnUseCaseImpl(),
          getServerNow,
          connectivity,
          audio,
          Talker(settings: TalkerSettings(enabled: false)),
          GameAnalytics(RecordingAnalyticsService()),
          graceDuration: const Duration(milliseconds: 25),
          botHostDelay: _hostDelay,
          botFallbackDelay: _fallbackDelay,
          botRetryDelay: _retryDelay,
        )..add(
          GameStarted(
            tableId: 'table-1',
            matchId: 'match-1',
            initialPlayerView: initial,
          ),
        );
    return bloc = created;
  }

  int botMoveCalls({int? version}) => verify(
    () => advanceBotTurn(
      any(
        that: version == null
            ? isA<AdvanceBotTurnParams>()
            : isA<AdvanceBotTurnParams>().having(
                (p) => p.expectedVersion,
                'expectedVersion',
                version,
              ),
      ),
    ),
  ).callCount;

  group('GameBloc bot-turn driver', () {
    test('should nudge the bot move after the host delay when host', () async {
      when(() => advanceBotTurn(any())).thenAnswer(
        (_) async =>
            Right(_reply(_view(version: 6, activeSeat: 0), advanced: true)),
      );
      final game = start(_view(version: 5));

      await _wait(50);
      verifyNever(() => advanceBotTurn(any()));

      await _wait(100);
      verify(
        () => advanceBotTurn(
          const AdvanceBotTurnParams(matchId: 'match-1', expectedVersion: 5),
        ),
      ).called(1);
      expect(game.state.playerView?.stateVersion, 6);
      expect(game.state.isMyTurn, isTrue);

      await _wait(400);
      verifyNever(() => advanceBotTurn(any()));
    });

    test('should wait the longer fallback delay when not host', () async {
      when(() => advanceBotTurn(any())).thenAnswer(
        (_) async => Right(
          _reply(
            _view(version: 6, activeSeat: 0, hostUserId: 'uid-guest'),
            advanced: true,
          ),
        ),
      );
      start(_view(version: 5, hostUserId: 'uid-guest'));

      await _wait(200);
      verifyNever(() => advanceBotTurn(any()));

      await _wait(200);
      expect(botMoveCalls(version: 5), 1);
    });

    test(
      'should reschedule for the new version when the state moves on',
      () async {
        when(() => advanceBotTurn(any())).thenAnswer(
          (_) async =>
              Right(_reply(_view(version: 7, activeSeat: 0), advanced: true)),
        );
        start(_view(version: 5));

        await _wait(50);
        realtime.add(
          Right(
            PlayerStateSyncedRealtimeEvent(
              stateVersion: 6,
              playerView: _view(version: 6),
            ),
          ),
        );

        // v5 would have fired at 100 ms; v6 is re-armed to fire at ~150 ms.
        await _wait(70);
        verifyNever(() => advanceBotTurn(any()));

        await _wait(130);
        expect(botMoveCalls(version: 6), 1);
        verifyNever(
          () => advanceBotTurn(
            const AdvanceBotTurnParams(matchId: 'match-1', expectedVersion: 5),
          ),
        );
      },
    );

    test('should cancel the tick when the turn passes to a human', () async {
      start(_view(version: 5));

      await _wait(50);
      realtime.add(
        Right(
          PlayerStateSyncedRealtimeEvent(
            stateVersion: 6,
            playerView: _view(version: 6, activeSeat: 2),
          ),
        ),
      );
      await _wait(450);

      verifyNever(() => advanceBotTurn(any()));
    });

    test('should retry after the retry delay when not advanced', () async {
      when(() => advanceBotTurn(any())).thenAnswer(
        (_) async => Right(_reply(_view(version: 5), advanced: false)),
      );
      start(_view(version: 5));

      await _wait(200);
      expect(botMoveCalls(), 1);

      // Retry lands at ~400 ms (100 ms first tick + 300 ms retry delay).
      await _wait(100);
      verifyNever(() => advanceBotTurn(any()));

      await _wait(200);
      expect(botMoveCalls(version: 5), 1);
    });

    test('should retry after the retry delay when the call fails', () async {
      when(() => advanceBotTurn(any()))
          .thenAnswer((_) async => const Left(NetworkFailure()));
      start(_view(version: 5));

      await _wait(200);
      expect(botMoveCalls(), 1);
      await _wait(300);
      expect(botMoveCalls(), 1);
    });

    test('should not tick while it is a human turn', () async {
      start(_view(version: 5, activeSeat: 2));

      await _wait(450);
      verifyNever(() => advanceBotTurn(any()));
    });

    test('should not tick while the round results gate is open', () async {
      start(
        _view(
          version: 5,
          roundContinue: const RoundContinueState(
            nextRoundLeadSeat: _botSeat,
            confirmedSeatIndices: [_botSeat],
          ),
        ),
      );

      await _wait(450);
      verifyNever(() => advanceBotTurn(any()));
    });

    test('should not tick while the match is paused', () async {
      start(
        _view(
          version: 5,
          status: MultiplayerMatchStatus.paused,
          pauseState: MatchPauseState(
            disconnectedUserIds: const ['uid-guest'],
            disconnectedDisplayNames: const ['Guest_4192'],
            pausedAt: _now,
            pauseExpiresAt: _now.add(const Duration(hours: 1)),
          ),
        ),
      );

      await _wait(450);
      verifyNever(() => advanceBotTurn(any()));
    });
  });

  group('GameBloc presence with bots', () {
    setUp(() {
      when(() => pauseMatch(any()))
          .thenAnswer((_) async => const Left(NetworkFailure()));
    });

    test('should never start a disconnect pause for a bot seat', () async {
      final game = start(_view(version: 5, activeSeat: 0));
      await _wait(10);

      presence.add(
        const Right(
          TablePresenceSnapshot(
            presentUserIds: {'uid-viewer', 'uid-guest'},
            leftUserIds: {_botUserId},
          ),
        ),
      );
      await _wait(10);
      game.add(const PresenceGraceExpired(_botUserId));
      await _wait(100);

      verifyNever(() => pauseMatch(any()));
    });

    test('should still pause for a human seat that left', () async {
      start(_view(version: 5, activeSeat: 0));
      await _wait(10);

      presence.add(
        const Right(
          TablePresenceSnapshot(
            presentUserIds: {'uid-viewer'},
            leftUserIds: {'uid-guest'},
          ),
        ),
      );
      await _wait(100);

      verify(
        () => pauseMatch(
          const PauseMatchParams(
            matchId: 'match-1',
            disconnectedUserId: 'uid-guest',
          ),
        ),
      ).called(1);
    });
  });
}
