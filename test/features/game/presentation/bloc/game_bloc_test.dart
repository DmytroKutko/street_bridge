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
import 'package:street_bridge/features/game/domain/entities/game_realtime_event.dart';
import 'package:street_bridge/features/game/domain/entities/match_pause_state.dart';
import 'package:street_bridge/features/game/domain/entities/move_receipt.dart';
import 'package:street_bridge/features/game/domain/entities/multiplayer_player_view.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';
import 'package:street_bridge/features/game/domain/usecases/abort_match_use_case.dart';
import 'package:street_bridge/features/game/domain/usecases/compute_draft_turn_use_case.dart';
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

class _MockGetMatchState extends Mock implements GetMatchStateUseCase;

class _MockPlayTurn extends Mock implements PlayTurnUseCase;

class _MockDrawCard extends Mock implements DrawCardUseCase;

class _MockPassTurn extends Mock implements PassTurnUseCase;

class _MockPauseMatch extends Mock implements PauseMatchUseCase;

class _MockResumeMatch extends Mock implements ResumeMatchUseCase;

class _MockAbortMatch extends Mock implements AbortMatchUseCase;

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
    ),
  );
}

void main() {
  late _MockGetMatchState getMatchState;
  late _MockPlayTurn playTurn;
  late _MockDrawCard drawCard;
  late _MockPassTurn passTurn;
  late _MockPauseMatch pauseMatch;
  late _MockResumeMatch resumeMatch;
  late _MockAbortMatch abortMatch;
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
    watchRealtime,
    watchPresence,
    const ComputeDraftTurnUseCaseImpl(),
    getServerNow,
    connectivity,
    audio,
    graceDuration: const Duration(milliseconds: 25),
    pauseTickInterval: const Duration(milliseconds: 50),
  );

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
      'should enforce droppable() guard on rapid CommitTurnRequested events',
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
      },
    );
  });
}
