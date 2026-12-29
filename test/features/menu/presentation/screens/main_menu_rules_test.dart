import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:street_bridge/core/audio/audio_service.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/router/app_routes.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/auth/domain/repositories/auth_repository.dart';
import 'package:street_bridge/features/auth/domain/usecases/disconnect_guest_session_use_case.dart';
import 'package:street_bridge/features/game/analytics/game_analytics.dart';
import 'package:street_bridge/features/lobby/analytics/lobby_analytics.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';
import 'package:street_bridge/features/lobby/domain/usecases/create_table_use_case.dart';
import 'package:street_bridge/features/lobby/domain/usecases/get_current_session_use_case.dart';
import 'package:street_bridge/features/lobby/domain/usecases/leave_table_use_case.dart';
import 'package:street_bridge/features/lobby/domain/usecases/respond_invite_use_case.dart';
import 'package:street_bridge/features/menu/domain/entities/menu_connection_status.dart';
import 'package:street_bridge/features/menu/domain/entities/menu_realtime_event.dart';
import 'package:street_bridge/features/menu/domain/usecases/get_app_version_use_case.dart';
import 'package:street_bridge/features/menu/domain/usecases/open_project_link_use_case.dart';
import 'package:street_bridge/features/menu/domain/usecases/resume_paused_match_use_case.dart';
import 'package:street_bridge/features/menu/domain/usecases/watch_incoming_user_events_use_case.dart';
import 'package:street_bridge/features/menu/domain/usecases/watch_menu_connection_status_use_case.dart';
import 'package:street_bridge/features/menu/presentation/bloc/menu_bloc.dart';
import 'package:street_bridge/features/menu/presentation/bloc/menu_event.dart';
import 'package:street_bridge/features/menu/presentation/flame/main_menu_backdrop_game.dart';
import 'package:street_bridge/features/menu/presentation/screens/main_menu_screen.dart';
import 'package:street_bridge/features/menu/presentation/widgets/incoming_invite_modal.dart';

import '../../../../helpers/file_translations_loader.dart';
import '../../../../helpers/recording_analytics_service.dart';

class _MockAuthRepository extends Mock implements AuthRepository;

class _MockGetAppVersion extends Mock implements GetAppVersionUseCase;

class _MockGetCurrentSession extends Mock implements GetCurrentSessionUseCase;

class _MockWatchConnection extends Mock
    implements WatchMenuConnectionStatusUseCase;

class _MockWatchUserEvents extends Mock
    implements WatchIncomingUserEventsUseCase;

class _MockCreateTable extends Mock implements CreateTableUseCase;

class _MockResumeMatch extends Mock implements ResumePausedMatchUseCase;

class _MockLeaveTable extends Mock implements LeaveTableUseCase;

class _MockRespondInvite extends Mock implements RespondInviteUseCase;

class _MockDisconnect extends Mock implements DisconnectGuestSessionUseCase;

class _MockOpenProjectLink extends Mock implements OpenProjectLinkUseCase;

class _MockAudioService extends Mock implements AudioService;

void main() {
  final rulesButton = find.byKey(const ValueKey<String>('menu_rules_button'));

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await EasyLocalization.ensureInitialized();
    registerFallbackValue(const NoParams());
    registerFallbackValue(GameSfx.invitePing);
  });

  // Created inside the test body so its streams run in the fake-async zone.
  MenuBloc buildBloc({
    Stream<Either<Failure, MenuRealtimeEvent>> userEvents =
        const Stream.empty(),
  }) {
    final analytics = RecordingAnalyticsService();
    final getAppVersion = _MockGetAppVersion();
    final getCurrentSession = _MockGetCurrentSession();
    final watchConnection = _MockWatchConnection();
    final watchUserEvents = _MockWatchUserEvents();
    final audio = _MockAudioService();
    when(() => getAppVersion(any()))
        .thenAnswer((_) async => const Right('v1.0.10 (21)'));
    when(() => getCurrentSession(any()))
        .thenAnswer((_) async => const Left(NetworkFailure()));
    when(
      () => watchConnection(any()),
    ).thenAnswer((_) => Stream.value(const Right(MenuConnectionStatus.online)));
    when(() => audio.play(any())).thenAnswer((_) async {});
    when(() => watchUserEvents(any())).thenAnswer((_) => userEvents);
    final bloc = MenuBloc(
      _MockAuthRepository(),
      getAppVersion,
      getCurrentSession,
      watchConnection,
      watchUserEvents,
      _MockCreateTable(),
      _MockResumeMatch(),
      _MockLeaveTable(),
      _MockRespondInvite(),
      _MockDisconnect(),
      _MockOpenProjectLink(),
      audio,
      LobbyAnalytics(analytics),
      GameAnalytics(analytics),
    )..add(const MenuStarted());
    addTearDown(() => unawaited(bloc.close()));
    return bloc;
  }

  // The Flame backdrop never settles, so frames are pumped by hand.
  Future<void> pumpFrames(WidgetTester tester) async {
    for (var i = 0; i < 12; i += 1) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> pumpMenu(
    WidgetTester tester,
    MenuBloc bloc, {
    Size size = const Size(390, 844),
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: AppRoutes.menu,
      routes: [
        GoRoute(
          path: AppRoutes.menu,
          builder: (_, _) => BlocProvider<MenuBloc>.value(
            value: bloc,
            child: const MainMenuScreen(),
          ),
          routes: [
            GoRoute(
              path: AppRoutes.rulesSegment,
              builder: (_, _) => const Scaffold(body: Text('rules page')),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      EasyLocalization(
        supportedLocales: const [Locale('en'), Locale('uk')],
        path: 'assets/translations',
        fallbackLocale: const Locale('en'),
        startLocale: const Locale('uk'),
        saveLocale: false,
        ignorePluralRules: false,
        assetLoader: const FileTranslationsLoader(),
        child: Builder(
          builder: (context) => MaterialApp.router(
            localizationsDelegates: context.localizationDelegates,
            supportedLocales: context.supportedLocales,
            locale: context.locale,
            routerConfig: router,
          ),
        ),
      ),
    );
    await pumpFrames(tester);
  }

  bool backdropPaused(WidgetTester tester) => tester
      .widget<GameWidget<MainMenuBackdropGame>>(
        find.byType(GameWidget<MainMenuBackdropGame>, skipOffstage: false),
      )
      .game!
      .paused;

  testWidgets('should open the rules and rest the backdrop below them', (
    tester,
  ) async {
    final bloc = buildBloc();
    await pumpMenu(tester, bloc);
    expect(find.text('Правила гри'), findsOneWidget);
    expect(backdropPaused(tester), isFalse);

    await tester.tap(rulesButton);
    await pumpFrames(tester);
    expect(find.text('rules page'), findsOneWidget);
    expect(backdropPaused(tester), isTrue);

    await tester.binding.handlePopRoute();
    await pumpFrames(tester);
    expect(find.text('rules page'), findsNothing);
    expect(rulesButton, findsOneWidget);
    expect(backdropPaused(tester), isFalse);
  });

  testWidgets('should reach every menu button on a small phone', (
    tester,
  ) async {
    final bloc = buildBloc();
    await pumpMenu(tester, bloc, size: const Size(320, 568));
    expect(tester.takeException(), isNull);

    final options = find.byKey(const ValueKey<String>('menu_options_button'));
    await tester.ensureVisible(options);
    await pumpFrames(tester);
    expect(options.hitTestable(), findsOneWidget);
  });

  testWidgets('should return from the rules when an invite arrives', (
    tester,
  ) async {
    final events = StreamController<Either<Failure, MenuRealtimeEvent>>();
    addTearDown(() => unawaited(events.close()));
    await pumpMenu(tester, buildBloc(userEvents: events.stream));
    await tester.tap(rulesButton);
    await pumpFrames(tester);
    expect(find.text('rules page'), findsOneWidget);

    final now = DateTime.now();
    events.add(
      Right(
        InviteReceivedMenuEvent(
          TableInvite(
            inviteId: 'invite',
            tableId: 'table',
            inviterUserId: 'host',
            inviterDisplayName: 'Guest_1111',
            inviteeUserId: 'me',
            inviteeDisplayName: 'Guest_2222',
            status: TableInviteStatus.pending,
            createdAt: now,
            expiresAt: now.add(const Duration(minutes: 5)),
          ),
        ),
      ),
    );
    await pumpFrames(tester);

    expect(find.text('rules page'), findsNothing);
    expect(find.byType(IncomingInviteModal).hitTestable(), findsOneWidget);
  });
}
