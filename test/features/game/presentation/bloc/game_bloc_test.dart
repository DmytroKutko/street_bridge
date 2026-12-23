import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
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
import 'package:street_bridge/features/game/presentation/bloc/game_state.dart';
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

const _spade9 = PlayingCard(suit: CardSuit.spades, rank: CardRank.nine);
const _heart9 = PlayingCard(suit: CardSuit.hearts, rank: CardRank.nine);
const _club7 = PlayingCard(suit: CardSuit.clubs, rank: CardRank.seven);
const _spadeJ = PlayingCard(suit: CardSuit.spades, rank: CardRank.jack);

MultiplayerPlayerView _buildView({
  int version = 1,
  MultiplayerMatchStatus status = MultiplayerMatchStatus.inProgress,
  MatchPauseState? pauseState,
  int activeSeat = 0,
  bool hasDrawn = false,
  List<PlayingCard> hand = const [_spade9, _heart9, _spadeJ, _club7],
  RoundContinueState? roundContinue,
  RoundEndedEvent? roundEnd,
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
      hostUserId: 'uid-host',
      status: TableSessionStatus.playing,
      viewerSeatIndex: 0,
      matchNumber: 1,
      matchStatus: MatchStatus.inProgress,
      roundNumber: 1,
      hand: hand,
      players: const [
        SanitizedSeatSummary(
          seatIndex: 0,
          userId: 'uid-host',
          displayName: 'Guest_8401',
          cardCount: 4,
        ),
        SanitizedSeatSummary(
          seatIndex: 1,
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
      matchScores: const {0: 20, 1: 35},
      tableLosses: const {0: 0, 1: 1},
      activeSeatIndex: activeSeat,
      hasDrawnThisTurn: hasDrawn,
      uncoveredSixPending: false,
      winnerSeatIndex: null,
      loserSeatIndices: const [],
      roundContinue: roundContinue,
      roundEnd: roundEnd,
    ),
  );
}

const _roundEnd = RoundEndedEvent(
  roundNumber: 1,
  reason: RoundEndReason.emptyHand,
  finisherSeatIndex: 1,
  trailingJackCount: 0,
  handPenalties: {0: 0, 1: 0},
  roundScoreDeltas: {0: 0, 1: 0},
  updatedMatchScores: {0: 20, 1: 35},
  resetToZeroSeatIndices: [],
  finalHands: {
    0: [_spade9],
    1: [],
  },
  finisherLastMove: [_heart9],
);

void main() {
  late RecordingAnalyticsService analytics;

  setUp(() => analytics = RecordingAnalyticsService());

  late _MockGetMatchState getMatchState;
  late _MockPlayTurn playTurn;
  late _MockDrawCard drawCard;
  late _MockPassTurn passTurn;
  late _MockPauseMatch pauseMatch;
  late _MockResumeMatch resumeMatch;
  late _MockAbortMatch abortMatch;
  late _MockContinueRound continueRound;
  late _MockWatchRealtime watchRealtime;
  late _MockWatchPresence watchPresence;
  late _MockGetServerNow getServerNow;
  late _MockConnectivity connectivity;
  late _MockAudio audio;
  late StreamController<Either<Failure, GameRealtimeEvent>> realtimeController;
  late StreamController<Either<Failure, TablePresenceSnapshot>>
  presenceController;
  late StreamController<bool> onlineController;
  late DateTime fakeNow;

  setUpAll(() {
    registerFallbackValue(const GetMatchStateParams(matchId: 'm'));
    registerFallbackValue(
      const PlayTurnParams(matchId: 'm', expectedVersion: 1, cards: [_spade9]),
    );
    registerFallbackValue(
      const DrawCardParams(matchId: 'm', expectedVersion: 1),
    );
    registerFallbackValue(
      const PassTurnParams(matchId: 'm', expectedVersion: 1),
    );
    registerFallbackValue(
      const PauseMatchParams(matchId: 'm', disconnectedUserId: 'u'),
    );
    registerFallbackValue(const ResumeMatchParams(matchId: 'm'));
    registerFallbackValue(const ContinueRoundParams(matchId: 'm'));
    registerFallbackValue(
      const AbortMatchParams(matchId: 'm', reason: 'user_decision'),
    );
    registerFallbackValue(
      const WatchGameRealtimeParams(tableId: 't', matchId: 'm'),
    );
    registerFallbackValue(const NoParams());
    registerFallbackValue(GameSfx.invalidMove);
  });

  setUp(() {
    getMatchState = _MockGetMatchState();
    playTurn = _MockPlayTurn();
    drawCard = _MockDrawCard();
    passTurn = _MockPassTurn();
    pauseMatch = _MockPauseMatch();
    resumeMatch = _MockResumeMatch();
    abortMatch = _MockAbortMatch();
    continueRound = _MockContinueRound();
    watchRealtime = _MockWatchRealtime();
    watchPresence = _MockWatchPresence();
    getServerNow = _MockGetServerNow();
    connectivity = _MockConnectivity();
    audio = _MockAudio();
    realtimeController =
        StreamController<Either<Failure, GameRealtimeEvent>>.broadcast();
    presenceController =
        StreamController<Either<Failure, TablePresenceSnapshot>>.broadcast();
    onlineController = StreamController<bool>.broadcast();
    fakeNow = DateTime.utc(2026, 12, 8, 18);

    when(() => watchRealtime(any()))
        .thenAnswer((_) => realtimeController.stream);
    when(() => watchPresence(any()))
        .thenAnswer((_) => presenceController.stream);
    when(() => connectivity.watchOnline())
        .thenAnswer((_) => onlineController.stream);
    when(() => getServerNow(any())).thenAnswer((_) => Right(fakeNow));
    when(() => audio.play(any(), volume: any(named: 'volume')))
        .thenAnswer((_) async {});
  });

  tearDown(() async {
    await realtimeController.close();
    await presenceController.close();
    await onlineController.close();
  });

  GameBloc buildBloc() => GameBloc.forTest(
    getMatchState,
    playTurn,
    drawCard,
    passTurn,
    pauseMatch,
    resumeMatch,
    abortMatch,
    continueRound,
    _MockAdvanceBotTurn(),
    watchRealtime,
    watchPresence,
    const ComputeDraftTurnUseCaseImpl(),
    getServerNow,
    connectivity,
    audio,
    Talker(settings: TalkerSettings(enabled: false)),
    GameAnalytics(analytics),
    graceDuration: const Duration(milliseconds: 25),
    pauseTickInterval: const Duration(milliseconds: 50),
  );

  group('GameBloc round continue gate', () {
    final deadline = DateTime.utc(2026, 12, 8, 18, 1);
    final awaiting = _buildView(
      version: 3,
      activeSeat: 1,
      roundEnd: _roundEnd,
      roundContinue: RoundContinueState(
        nextRoundLeadSeat: 1,
        confirmedSeatIndices: const [],
        deadlineAt: deadline,
      ),
    );
    final confirmed = _buildView(
      version: 4,
      activeSeat: 1,
      roundEnd: _roundEnd,
      roundContinue: RoundContinueState(
        nextRoundLeadSeat: 1,
        confirmedSeatIndices: const [0],
        deadlineAt: deadline,
      ),
    );

    blocTest<GameBloc, GameState>(
      'shows the server summary with a 60 s countdown and waits after Continue',
      build: () {
        when(() => continueRound(any()))
            .thenAnswer((_) async => Right(confirmed));
        return buildBloc();
      },
      act: (bloc) async {
        bloc.add(
          GameStarted(
            tableId: 'table-1',
            matchId: 'match-1',
            initialPlayerView: awaiting,
          ),
        );
        await Future<void>.delayed(Duration.zero);
        bloc.add(const RoundContinueRequested());
        await Future<void>.delayed(const Duration(milliseconds: 5));
        // A second tap while waiting is ignored (already confirmed).
        bloc.add(const RoundContinueRequested());
        await Future<void>.delayed(const Duration(milliseconds: 5));
        await bloc.close();
      },
      verify: (bloc) {
        verify(
          () => continueRound(const ContinueRoundParams(matchId: 'match-1')),
        ).called(1);
        expect(bloc.state.roundSummary, _roundEnd);
        expect(bloc.state.hasConfirmedRoundContinue, isTrue);
        expect(bloc.state.isConfirmingRoundContinue, isFalse);
        expect(bloc.state.roundContinueRemainingSeconds, 60);
        expect(bloc.state.isMyTurn, isFalse);
      },
    );

    blocTest<GameBloc, GameState>(
      'hides the summary only once the server dealt the next round',
      build: buildBloc,
      act: (bloc) async {
        bloc.add(
          GameStarted(
            tableId: 'table-1',
            matchId: 'match-1',
            initialPlayerView: awaiting,
          ),
        );
        await Future<void>.delayed(Duration.zero);
        realtimeController.add(
          Right(
            PlayerStateSyncedRealtimeEvent(
              stateVersion: 5,
              playerView: _buildView(version: 5),
            ),
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 5));
        await bloc.close();
      },
      verify: (bloc) {
        expect(bloc.state.roundSummary, isNull);
        expect(bloc.state.isAwaitingRoundContinue, isFalse);
        expect(bloc.state.isMyTurn, isTrue);
      },
    );

    blocTest<GameBloc, GameState>(
      'keeps the final round cards when match_ended arrives over realtime',
      build: buildBloc,
      act: (bloc) async {
        bloc.add(
          GameStarted(
            tableId: 'table-1',
            matchId: 'match-1',
            initialPlayerView: _buildView(version: 7, activeSeat: 1),
          ),
        );
        await Future<void>.delayed(Duration.zero);
        realtimeController
          ..add(
            const Right(
              TurnResolvedRealtimeEvent(
                stateVersion: 8,
                actorSeatIndex: 1,
                events: [_roundEnd],
              ),
            ),
          )
          ..add(
            const Right(
              MatchEndedRealtimeEvent(
                stateVersion: 8,
                matchNumber: 1,
                reason: MatchEndReason.scoreOverLimit,
                winnerSeatIndex: 1,
                loserSeatIndices: [0],
                finalMatchScores: {0: 130, 1: 35},
                updatedTableLosses: {0: 1, 1: 1},
              ),
            ),
          );
        await Future<void>.delayed(const Duration(milliseconds: 5));
        await bloc.close();
      },
      verify: (bloc) {
        expect(bloc.state.status, GameStatus.finished);
        expect(bloc.state.playerView?.view.roundEnd, _roundEnd);
        expect(analytics.names, ['match_finished']);
        expect(analytics.events.single.parameters, {
          'player_count': 2,
          'bot_count': 0,
          'round_count': 1,
          'result': 'lost',
        });
      },
    );

    blocTest<GameBloc, GameState>(
      'auto-sends Continue when the AFK countdown reaches zero',
      build: () {
        fakeNow = deadline.add(const Duration(milliseconds: 10));
        when(() => continueRound(any()))
            .thenAnswer((_) async => Right(_buildView(version: 4)));
        return buildBloc();
      },
      act: (bloc) async {
        bloc.add(
          GameStarted(
            tableId: 'table-1',
            matchId: 'match-1',
            initialPlayerView: awaiting,
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 80));
        await bloc.close();
      },
      verify: (bloc) {
        verify(() => continueRound(any())).called(1);
        expect(bloc.state.roundSummary, isNull);
        expect(bloc.state.playerView?.view.roundNumber, 1);
      },
    );
  });

  group('GameBloc', () {
    blocTest<GameBloc, GameState>(
      'should append legal cards, undo LIFO, and play invalidMove on unplayable card',
      build: buildBloc,
      act: (bloc) async {
        bloc
          ..add(
            GameStarted(
              tableId: 'table-1',
              matchId: 'match-1',
              initialPlayerView: _buildView(),
            ),
          )
          ..add(const CardTapped(_club7)) // unplayable against K♠
          ..add(const CardTapped(_spade9)) // legal suit match
          ..add(const CardTapped(_heart9)) // legal same-rank chain
          ..add(const CardTapped(_heart9)); // LIFO undo
      },
      expect: () => [
        isA<GameState>().having((s) => s.status, 'status', GameStatus.active),
        isA<GameState>()
            .having((s) => s.draftTurn.selectedCards, 'selected', [_spade9])
            .having((s) => s.draftTurn.selectableNextCards, 'next', {_heart9}),
        isA<GameState>().having((s) => s.draftTurn.selectedCards, 'selected', [
          _spade9,
          _heart9,
        ]),
        isA<GameState>().having((s) => s.draftTurn.selectedCards, 'selected', [
          _spade9,
        ]),
      ],
      verify: (_) {
        verify(() => audio.play(GameSfx.invalidMove)).called(1);
      },
    );

    blocTest<GameBloc, GameState>(
      'should open Jack suit picker when committing a Jack and submit declared suit',
      build: () {
        when(() => playTurn(any())).thenAnswer(
          (_) async => Right(
            MoveReceipt(
              matchId: 'match-1',
              moveId: 'move-1',
              idempotentReplay: false,
              stateVersion: 2,
              events: const [
                CardsPlayedEvent(
                  seatIndex: 0,
                  cards: [_spadeJ],
                  declaredSuit: CardSuit.hearts,
                  activeSuit: CardSuit.hearts,
                  consecutiveSameRankCount: 1,
                ),
              ],
              playerView: _buildView(version: 2, activeSeat: 1),
            ),
          ),
        );
        return buildBloc();
      },
      act: (bloc) async {
        bloc
          ..add(
            GameStarted(
              tableId: 'table-1',
              matchId: 'match-1',
              initialPlayerView: _buildView(),
            ),
          )
          ..add(const CardTapped(_spadeJ))
          ..add(const CommitTurnRequested())
          ..add(const JackSuitSelected(CardSuit.hearts));
      },
      expect: () => [
        isA<GameState>().having((s) => s.status, 'status', GameStatus.active),
        isA<GameState>().having(
          (s) => s.draftTurn.requiresSuitSelection,
          'requiresSuitSelection',
          isTrue,
        ),
        isA<GameState>().having(
          (s) => s.pendingSuitPicker,
          'pendingSuitPicker',
          isTrue,
        ),
        isA<GameState>().having(
          (s) => s.pendingSuitPicker,
          'pendingSuitPicker',
          isFalse,
        ),
        isA<GameState>().having(
          (s) => s.isSubmittingMove,
          'isSubmittingMove',
          isTrue,
        ),
        isA<GameState>()
            .having((s) => s.playerView?.stateVersion, 'version', 2)
            .having((s) => s.eventBatchId, 'eventBatchId', 1),
      ],
      verify: (_) {
        final captured =
            verify(() => playTurn(captureAny())).captured.single
                as PlayTurnParams;
        expect(captured.declaredSuit, CardSuit.hearts);
      },
    );

    blocTest<GameBloc, GameState>(
      'should skip JackSuitPickerModal and commit immediately when finishing hand on a Jack',
      build: () {
        when(() => playTurn(any())).thenAnswer(
          (_) async => Right(
            MoveReceipt(
              matchId: 'match-1',
              moveId: 'move-finish-jack',
              idempotentReplay: false,
              stateVersion: 2,
              events: const [
                CardsPlayedEvent(
                  seatIndex: 0,
                  cards: [_spadeJ],
                  declaredSuit: CardSuit.spades,
                  activeSuit: CardSuit.spades,
                  consecutiveSameRankCount: 1,
                ),
              ],
              playerView: _buildView(
                version: 2,
                activeSeat: 1,
                hand: const <PlayingCard>[],
              ),
            ),
          ),
        );
        return buildBloc();
      },
      act: (bloc) async {
        bloc
          ..add(
            GameStarted(
              tableId: 'table-1',
              matchId: 'match-1',
              initialPlayerView: _buildView(hand: const [_spadeJ]),
            ),
          )
          ..add(const CardTapped(_spadeJ))
          ..add(const CommitTurnRequested());
      },
      expect: () => [
        isA<GameState>().having((s) => s.status, 'status', GameStatus.active),
        isA<GameState>()
            .having((s) => s.draftTurn.canCommit, 'canCommit', isTrue)
            .having(
              (s) => s.draftTurn.requiresSuitSelection,
              'requiresSuitSelection',
              isFalse,
            ),
        isA<GameState>()
            .having((s) => s.pendingSuitPicker, 'pendingSuitPicker', isFalse)
            .having((s) => s.isSubmittingMove, 'isSubmittingMove', isTrue),
        isA<GameState>().having(
          (s) => s.playerView?.stateVersion,
          'version',
          2,
        ),
      ],
      verify: (_) {
        final captured =
            verify(() => playTurn(captureAny())).captured.single
                as PlayTurnParams;
        expect(captured.declaredSuit, CardSuit.spades);
        expect(captured.cards, const [_spadeJ]);
      },
    );

    blocTest<GameBloc, GameState>(
      'should submit only once on rapid CommitTurnRequested events',
      build: () {
        final completer = Completer<Either<Failure, MoveReceipt>>();
        when(() => playTurn(any())).thenAnswer((_) => completer.future);
        Future<void>.delayed(const Duration(milliseconds: 20), () {
          completer.complete(
            Right(
              MoveReceipt(
                matchId: 'match-1',
                moveId: 'm1',
                idempotentReplay: false,
                stateVersion: 2,
                events: const [],
                playerView: _buildView(version: 2, activeSeat: 1),
              ),
            ),
          );
        });
        return buildBloc();
      },
      act: (bloc) async {
        bloc
          ..add(
            GameStarted(
              tableId: 'table-1',
              matchId: 'match-1',
              initialPlayerView: _buildView(),
            ),
          )
          ..add(const CardTapped(_spade9))
          ..add(const CommitTurnRequested())
          ..add(const CommitTurnRequested());
        await Future<void>.delayed(const Duration(milliseconds: 40));
      },
      verify: (_) {
        verify(() => playTurn(any())).called(1);
      },
    );

    blocTest<GameBloc, GameState>(
      'should immediately resync state on VersionConflictFailure with resyncPayload',
      build: () {
        when(() => drawCard(any())).thenAnswer(
          (_) async => Left(
            VersionConflictFailure(
              'Conflict',
              resyncPayload: _buildView(version: 4, activeSeat: 1),
            ),
          ),
        );
        return buildBloc();
      },
      act: (bloc) async {
        bloc
          ..add(
            GameStarted(
              tableId: 'table-1',
              matchId: 'match-1',
              initialPlayerView: _buildView(),
            ),
          )
          ..add(const DrawCardRequested());
      },
      expect: () => [
        isA<GameState>().having((s) => s.playerView?.stateVersion, 'v', 1),
        isA<GameState>().having(
          (s) => s.isSubmittingMove,
          'submitting',
          isTrue,
        ),
        isA<GameState>()
            .having((s) => s.isSubmittingMove, 'submitting', isFalse)
            .having((s) => s.playerView?.stateVersion, 'v', 4)
            .having((s) => s.failure, 'failure', isNull),
      ],
    );

    blocTest<GameBloc, GameState>(
      'should transition to paused on MatchPausedFailure and auto-abort when countdown hits 0',
      build: () {
        final pauseState = MatchPauseState(
          disconnectedUserIds: const ['uid-guest'],
          disconnectedDisplayNames: const ['Guest_4192'],
          pausedAt: fakeNow.subtract(const Duration(seconds: 120)),
          pauseExpiresAt: fakeNow,
        );
        when(() => drawCard(any())).thenAnswer(
          (_) async => Left(
            MatchPausedFailure(
              'Paused',
              resyncPayload: _buildView(
                version: 2,
                status: MultiplayerMatchStatus.paused,
                pauseState: pauseState,
              ),
            ),
          ),
        );
        when(() => abortMatch(any())).thenAnswer(
          (_) async => const Right(AbortMatchOutcome.abortedToLobby),
        );
        return buildBloc();
      },
      act: (bloc) async {
        bloc
          ..add(
            GameStarted(
              tableId: 'table-1',
              matchId: 'match-1',
              initialPlayerView: _buildView(),
            ),
          )
          ..add(const DrawCardRequested())
          ..add(const PauseTicked());
        await Future<void>.delayed(const Duration(milliseconds: 20));
      },
      verify: (_) {
        final captured =
            verify(() => abortMatch(captureAny())).captured.single
                as AbortMatchParams;
        expect(captured.reason, 'disconnect_timeout');
        expect(analytics.names, ['match_aborted']);
        expect(analytics.events.single.parameters, {
          'reason': 'disconnect_timeout',
        });
      },
    );

    blocTest<GameBloc, GameState>(
      'should not replay animations when the receipt follows its own turn_resolved',
      build: () {
        when(() => drawCard(any())).thenAnswer(
          (_) async => Right(
            MoveReceipt(
              matchId: 'match-1',
              moveId: 'move-1',
              idempotentReplay: false,
              stateVersion: 2,
              events: const [
                CardDrawnEvent(seatIndex: 0, count: 1, voluntary: true),
              ],
              playerView: _buildView(version: 2, hasDrawn: true),
            ),
          ),
        );
        return buildBloc();
      },
      act: (bloc) async {
        bloc.add(
          GameStarted(
            tableId: 'table-1',
            matchId: 'match-1',
            initialPlayerView: _buildView(),
          ),
        );
        await Future<void>.delayed(Duration.zero);
        // The broadcast wins the race against the HTTP reply.
        realtimeController.add(
          const Right(
            TurnResolvedRealtimeEvent(
              stateVersion: 2,
              actorSeatIndex: 0,
              events: [CardDrawnEvent(seatIndex: 0, count: 1, voluntary: true)],
            ),
          ),
        );
        await Future<void>.delayed(Duration.zero);
        bloc.add(const DrawCardRequested());
        await Future<void>.delayed(const Duration(milliseconds: 10));
      },
      verify: (bloc) {
        expect(bloc.state.eventBatchId, 1);
        expect(bloc.state.playerView?.stateVersion, 2);
        expect(bloc.state.isSubmittingMove, isFalse);
      },
    );

    blocTest<GameBloc, GameState>(
      'should ignore a receipt older than an already applied player_state_synced',
      build: () {
        final receipt = Completer<Either<Failure, MoveReceipt>>();
        when(() => drawCard(any())).thenAnswer((_) => receipt.future);
        addTearDown(() {
          if (!receipt.isCompleted) {
            receipt.complete(
              Right(
                MoveReceipt(
                  matchId: 'match-1',
                  moveId: 'move-1',
                  idempotentReplay: false,
                  stateVersion: 2,
                  events: const [],
                  playerView: _buildView(version: 2),
                ),
              ),
            );
          }
        });
        return buildBloc();
      },
      act: (bloc) async {
        bloc
          ..add(
            GameStarted(
              tableId: 'table-1',
              matchId: 'match-1',
              initialPlayerView: _buildView(),
            ),
          )
          ..add(const DrawCardRequested());
        await Future<void>.delayed(Duration.zero);
        realtimeController.add(
          Right(
            PlayerStateSyncedRealtimeEvent(
              stateVersion: 3,
              playerView: _buildView(version: 3, activeSeat: 1),
            ),
          ),
        );
        await Future<void>.delayed(Duration.zero);
        final pending =
            verify(() => drawCard(captureAny())).captured.single
                as DrawCardParams;
        expect(pending.expectedVersion, 1);
      },
      verify: (bloc) {
        expect(bloc.state.playerView?.stateVersion, 3);
        expect(bloc.state.playerView?.view.activeSeatIndex, 1);
      },
    );

    blocTest<GameBloc, GameState>(
      'should clear a stale nextMatchId when a new match starts',
      build: buildBloc,
      seed: () => const GameState(nextMatchId: 'match-old'),
      act: (bloc) => bloc.add(
        GameStarted(
          tableId: 'table-1',
          matchId: 'match-1',
          initialPlayerView: _buildView(),
        ),
      ),
      verify: (bloc) => expect(bloc.state.nextMatchId, isNull),
    );

    blocTest<GameBloc, GameState>(
      'should show failure on a failed first load and recover on retry',
      build: () {
        var calls = 0;
        when(() => getMatchState(any())).thenAnswer((_) async {
          calls++;
          return calls == 1
              ? const Left(NetworkFailure('offline'))
              : Right(_buildView());
        });
        return buildBloc();
      },
      act: (bloc) async {
        bloc.add(const GameStarted(tableId: 'table-1', matchId: 'match-1'));
        await Future<void>.delayed(Duration.zero);
        expect(bloc.state.status, GameStatus.failure);
        expect(bloc.state.playerView, isNull);
        bloc.add(const GameRetryRequested());
        await Future<void>.delayed(const Duration(milliseconds: 10));
      },
      verify: (bloc) {
        expect(bloc.state.status, GameStatus.active);
        expect(bloc.state.playerView?.matchId, 'match-1');
        verify(() => getMatchState(any())).called(2);
      },
    );

    group('resync after a channel drop', () {
      Future<void> startAndSignal(
        GameBloc bloc,
        GameRealtimeEvent signal,
      ) async {
        bloc.add(
          GameStarted(
            tableId: 'table-1',
            matchId: 'match-1',
            initialPlayerView: _buildView(),
          ),
        );
        await Future<void>.delayed(Duration.zero);
        realtimeController.add(Right(signal));
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }

      blocTest<GameBloc, GameState>(
        'rejoining the table channel resumes and applies the fresh view',
        build: () {
          when(() => resumeMatch(any())).thenAnswer(
            (_) async => Right(
              ResumeMatchResult(
                resumed: true,
                playerView: _buildView(version: 5, activeSeat: 1),
              ),
            ),
          );
          return buildBloc();
        },
        act: (bloc) =>
            startAndSignal(bloc, const TableChannelRejoinedRealtimeEvent()),
        verify: (bloc) {
          verify(() => resumeMatch(any())).called(1);
          expect(bloc.state.playerView?.stateVersion, 5);
          expect(analytics.events, isEmpty);
        },
      );

      blocTest<GameBloc, GameState>(
        'opening a match that is already over logs nothing',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(
            GameStarted(
              tableId: 'table-1',
              matchId: 'match-1',
              initialPlayerView: _buildView(
                status: MultiplayerMatchStatus.finished,
              ),
            ),
          );
          await Future<void>.delayed(const Duration(milliseconds: 5));
        },
        verify: (bloc) {
          expect(bloc.state.status, GameStatus.finished);
          expect(analytics.events, isEmpty);
        },
      );

      blocTest<GameBloc, GameState>(
        'being removed while away (FORBIDDEN) leaves the table',
        build: () {
          when(() => resumeMatch(any())).thenAnswer(
            (_) async => const Left(
              AuthFailure(
                'Only active seated participants can resume this match.',
                code: 'FORBIDDEN',
              ),
            ),
          );
          return buildBloc();
        },
        act: (bloc) =>
            startAndSignal(bloc, const TableChannelAccessDeniedRealtimeEvent()),
        verify: (bloc) {
          expect(bloc.state.status, GameStatus.abortedToLobby);
          expect(bloc.state.removedUserIds, ['uid-host']);
        },
      );

      blocTest<GameBloc, GameState>(
        'a match that ended meanwhile is reloaded from the server',
        build: () {
          when(() => resumeMatch(any())).thenAnswer(
            (_) async => const Left(
              ServerFailure('Match ended', code: 'MATCH_NOT_PAUSED'),
            ),
          );
          when(() => getMatchState(any())).thenAnswer(
            (_) async => Right(
              _buildView(version: 9, status: MultiplayerMatchStatus.aborted),
            ),
          );
          return buildBloc();
        },
        act: (bloc) =>
            startAndSignal(bloc, const TableChannelRejoinedRealtimeEvent()),
        verify: (bloc) {
          expect(bloc.state.status, GameStatus.abortedToLobby);
          expect(bloc.state.playerView?.stateVersion, 9);
        },
      );
    });
  });

  group('GameBloc move reliability', () {
    MoveReceipt receipt(
      int version, {
      bool hasDrawn = true,
      int activeSeat = 0,
    }) => MoveReceipt(
      matchId: 'match-1',
      moveId: 'reply-$version',
      idempotentReplay: false,
      stateVersion: version,
      events: const [],
      playerView: _buildView(
        version: version,
        hasDrawn: hasDrawn,
        activeSeat: activeSeat,
      ),
    );

    void start(GameBloc bloc, {int activeSeat = 0}) => bloc.add(
      GameStarted(
        tableId: 'table-1',
        matchId: 'match-1',
        initialPlayerView: _buildView(activeSeat: activeSeat),
      ),
    );

    void syncHand(int version) => realtimeController.add(
      Right(
        PlayerStateSyncedRealtimeEvent(
          stateVersion: version,
          playerView: _buildView(version: version, hasDrawn: true),
        ),
      ),
    );

    Future<void> settle() =>
        Future<void>.delayed(const Duration(milliseconds: 5));

    late Completer<Either<Failure, MoveReceipt>> drawReply;

    blocTest<GameBloc, GameState>(
      'an equal-version move reply keeps the selection made after '
      'player_state_synced and releases the lock',
      build: () {
        drawReply = Completer<Either<Failure, MoveReceipt>>();
        when(() => drawCard(any())).thenAnswer((_) => drawReply.future);
        return buildBloc();
      },
      act: (bloc) async {
        start(bloc);
        await settle();
        bloc.add(const DrawCardRequested());
        await settle();
        syncHand(2);
        await settle();
        bloc.add(const CardTapped(_spade9));
        await settle();
        drawReply.complete(Right(receipt(2)));
        await settle();
      },
      verify: (bloc) {
        expect(bloc.state.playerView?.stateVersion, 2);
        expect(bloc.state.draftTurn.selectedCards, const [_spade9]);
        expect(bloc.state.isSubmittingMove, isFalse);
      },
    );

    blocTest<GameBloc, GameState>(
      'a late reply of an earlier move never releases the lock of a newer one',
      build: () {
        drawReply = Completer<Either<Failure, MoveReceipt>>();
        when(() => drawCard(any())).thenAnswer((_) => drawReply.future);
        when(
          () => playTurn(any()),
        ).thenAnswer((_) => Completer<Either<Failure, MoveReceipt>>().future);
        return buildBloc();
      },
      act: (bloc) async {
        start(bloc);
        await settle();
        bloc.add(const DrawCardRequested());
        await settle();
        syncHand(2);
        await settle();
        bloc
          ..add(const CardTapped(_spade9))
          ..add(const CommitTurnRequested());
        await settle();
        drawReply.complete(Right(receipt(2)));
        await settle();
      },
      verify: (bloc) {
        verify(() => playTurn(any())).called(1);
        expect(bloc.state.isSubmittingMove, isTrue);
        expect(bloc.state.draftTurn.selectedCards, const [_spade9]);
      },
    );

    blocTest<GameBloc, GameState>(
      'taps during a submit are hinted, not silently dropped',
      build: () {
        drawReply = Completer<Either<Failure, MoveReceipt>>();
        when(() => drawCard(any())).thenAnswer((_) => drawReply.future);
        return buildBloc();
      },
      act: (bloc) async {
        start(bloc);
        await settle();
        bloc.add(const DrawCardRequested());
        await settle();
        bloc
          ..add(const CardTapped(_spade9))
          ..add(const DrawCardRequested());
        await settle();
      },
      verify: (bloc) {
        verify(() => drawCard(any())).called(1);
        expect(bloc.state.inputRejection, GameInputRejection.moveInFlight);
        expect(bloc.state.draftTurn.selectedCards, isEmpty);
        verify(
          () => audio.play(GameSfx.invalidMove, volume: any(named: 'volume')),
        ).called(2);
      },
    );

    blocTest<GameBloc, GameState>(
      "a tap on the opponent's turn hints once per cooldown",
      build: buildBloc,
      act: (bloc) async {
        start(bloc, activeSeat: 1);
        await settle();
        bloc.add(const CardTapped(_spade9));
        await settle();
        bloc.add(const InputRejectionCleared());
        await settle();
        bloc.add(const CardTapped(_heart9));
        await settle();
      },
      skip: 1,
      expect: () => [
        isA<GameState>().having(
          (s) => s.inputRejection,
          'rejection',
          GameInputRejection.notYourTurn,
        ),
        isA<GameState>().having((s) => s.inputRejection, 'rejection', isNull),
      ],
    );

    blocTest<GameBloc, GameState>(
      'a card that is not playable only plays the invalid sound',
      build: buildBloc,
      act: (bloc) async {
        start(bloc);
        await settle();
        bloc.add(const CardTapped(_club7));
        await settle();
      },
      verify: (bloc) {
        expect(bloc.state.inputRejection, isNull);
        verify(
          () => audio.play(GameSfx.invalidMove, volume: any(named: 'volume')),
        ).called(1);
      },
    );
  });

  group('GameBloc last move panel', () {
    const kingSpades = PlayingCard(suit: CardSuit.spades, rank: CardRank.king);
    const botPlay = CardsPlayedEvent(
      seatIndex: 1,
      cards: [_heart9, kingSpades],
      activeSuit: CardSuit.spades,
      consecutiveSameRankCount: 1,
    );

    Future<void> start(GameBloc bloc) async {
      bloc.add(
        GameStarted(
          tableId: 'table-1',
          matchId: 'match-1',
          initialPlayerView: _buildView(),
        ),
      );
      await Future<void>.delayed(Duration.zero);
    }

    blocTest<GameBloc, GameState>(
      'should open and close the panel on taps of the top discard card',
      build: buildBloc,
      act: (bloc) async {
        await start(bloc);
        bloc.add(const LastMoveToggled());
        await Future<void>.delayed(Duration.zero);
        expect(bloc.state.isLastMoveVisible, isTrue);
        bloc.add(const LastMoveToggled());
      },
      verify: (bloc) => expect(bloc.state.isLastMoveVisible, isFalse),
    );

    blocTest<GameBloc, GameState>(
      'should close the panel when its display time runs out',
      build: buildBloc,
      act: (bloc) async {
        await start(bloc);
        bloc
          ..add(const LastMoveToggled())
          ..add(const LastMoveHidden());
      },
      verify: (bloc) => expect(bloc.state.isLastMoveVisible, isFalse),
    );

    blocTest<GameBloc, GameState>(
      'should ignore taps while no card is on the discard pile',
      build: buildBloc,
      act: (bloc) => bloc.add(const LastMoveToggled()),
      expect: () => const <GameState>[],
    );

    blocTest<GameBloc, GameState>(
      'should remember a broadcast card play (bot or human) and close an '
      'open panel when that new move arrives',
      build: buildBloc,
      act: (bloc) async {
        await start(bloc);
        bloc.add(const LastMoveToggled());
        await Future<void>.delayed(Duration.zero);
        realtimeController.add(
          const Right(
            TurnResolvedRealtimeEvent(
              stateVersion: 2,
              actorSeatIndex: 1,
              events: [botPlay],
            ),
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 10));
      },
      verify: (bloc) {
        expect(bloc.state.lastPlayedMove, botPlay);
        expect(bloc.state.lastMoveOnDiscard, botPlay);
        expect(bloc.state.isLastMoveVisible, isFalse);
      },
    );

    blocTest<GameBloc, GameState>(
      'should remember the card play returned with the own move receipt',
      build: () {
        const ownPlay = CardsPlayedEvent(
          seatIndex: 0,
          cards: [_spade9],
          activeSuit: CardSuit.spades,
          consecutiveSameRankCount: 1,
        );
        when(() => playTurn(any())).thenAnswer(
          (_) async => Right(
            MoveReceipt(
              matchId: 'match-1',
              moveId: 'move-1',
              idempotentReplay: false,
              stateVersion: 2,
              events: const [ownPlay],
              playerView: _buildView(version: 2, activeSeat: 1),
            ),
          ),
        );
        return buildBloc();
      },
      act: (bloc) async {
        await start(bloc);
        bloc
          ..add(const CardTapped(_spade9))
          ..add(const CommitTurnRequested());
        await Future<void>.delayed(const Duration(milliseconds: 10));
      },
      verify: (bloc) {
        expect(bloc.state.lastPlayedMove?.seatIndex, 0);
        expect(bloc.state.lastPlayedMove?.cards, const [_spade9]);
        // The test view keeps K♠ on top, so the play does not explain it.
        expect(bloc.state.lastMoveOnDiscard, isNull);
      },
    );

    blocTest<GameBloc, GameState>(
      'should toast a translation key, never the raw backend message, when '
      'a move is refused',
      build: () {
        when(() => drawCard(any())).thenAnswer(
          (_) async => const Left(
            RuleFailure(
              'Must draw before passing',
              code: 'RULE_MUST_DRAW_BEFORE_PASS',
            ),
          ),
        );
        return buildBloc();
      },
      act: (bloc) async {
        await start(bloc);
        bloc.add(const DrawCardRequested());
        await Future<void>.delayed(const Duration(milliseconds: 10));
      },
      verify: (bloc) => expect(
        bloc.state.toastMessage,
        'common.errors.rules.must_draw_before_pass',
      ),
    );
  });
}
