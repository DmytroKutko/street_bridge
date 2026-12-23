import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:street_bridge/core/audio/audio_service.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/responsive/responsive_layout.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/auth/domain/repositories/auth_repository.dart';
import 'package:street_bridge/features/auth/domain/usecases/disconnect_guest_session_use_case.dart';
import 'package:street_bridge/features/game/analytics/game_analytics.dart';
import 'package:street_bridge/features/lobby/analytics/lobby_analytics.dart';
import 'package:street_bridge/features/lobby/domain/usecases/create_table_use_case.dart';
import 'package:street_bridge/features/lobby/domain/usecases/get_current_session_use_case.dart';
import 'package:street_bridge/features/lobby/domain/usecases/leave_table_use_case.dart';
import 'package:street_bridge/features/lobby/domain/usecases/respond_invite_use_case.dart';
import 'package:street_bridge/features/menu/domain/entities/menu_connection_status.dart';
import 'package:street_bridge/features/menu/domain/entities/project_link.dart';
import 'package:street_bridge/features/menu/domain/usecases/get_app_version_use_case.dart';
import 'package:street_bridge/features/menu/domain/usecases/open_project_link_use_case.dart';
import 'package:street_bridge/features/menu/domain/usecases/resume_paused_match_use_case.dart';
import 'package:street_bridge/features/menu/domain/usecases/watch_incoming_user_events_use_case.dart';
import 'package:street_bridge/features/menu/domain/usecases/watch_menu_connection_status_use_case.dart';
import 'package:street_bridge/features/menu/presentation/bloc/menu_bloc.dart';
import 'package:street_bridge/features/menu/presentation/bloc/menu_event.dart';
import 'package:street_bridge/features/menu/presentation/widgets/menu_bottom_status_bar.dart';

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
  late _MockOpenProjectLink openProjectLink;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await EasyLocalization.ensureInitialized();
    registerFallbackValue(const NoParams());
    registerFallbackValue(
      const OpenProjectLinkParams(link: ProjectLink.github),
    );
  });

  setUp(() {
    openProjectLink = _MockOpenProjectLink();
    when(() => openProjectLink(any()))
        .thenAnswer((_) async => const Right(unit));
  });

  // Short status text: the test font is far wider than the real one.
  // Created inside the test body so its streams run in the fake-async zone.
  MenuBloc buildBloc() {
    final analytics = RecordingAnalyticsService();
    final getAppVersion = _MockGetAppVersion();
    final getCurrentSession = _MockGetCurrentSession();
    final watchConnection = _MockWatchConnection();
    final watchUserEvents = _MockWatchUserEvents();
    when(() => getAppVersion(any()))
        .thenAnswer((_) async => const Right('v1.0.6 (14)'));
    when(() => getCurrentSession(any()))
        .thenAnswer((_) async => const Left(NetworkFailure()));
    when(
      () => watchConnection(any()),
    ).thenAnswer((_) => Stream.value(const Right(MenuConnectionStatus.online)));
    when(() => watchUserEvents(any())).thenAnswer((_) => const Stream.empty());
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
      openProjectLink,
      _MockAudioService(),
      LobbyAnalytics(analytics),
      GameAnalytics(analytics),
    )..add(const MenuStarted());
    // Not awaited: teardown runs outside the fake-async zone of the streams,
    // so waiting for them there would never complete.
    addTearDown(() => unawaited(bloc.close()));
    return bloc;
  }

  Finder byId(String id) => find.byKey(ValueKey<String>(id));
  final github = byId('menu_github_button');
  final youtube = byId('menu_youtube_button');
  final status = byId('menu_online_status');
  final version = byId('menu_app_version');

  Future<void> pumpBar(
    WidgetTester tester, {
    double width = 1440,
    bool? showSocialLinks,
    Locale locale = const Locale('en'),
  }) async {
    tester.view
      ..physicalSize = Size(width, 600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final formFactor = formFactorForWidth(width);
    await tester.pumpWidget(
      localizedTestApp(
        locale: locale,
        child: Scaffold(
          body: BlocProvider<MenuBloc>.value(
            value: buildBloc(),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: showSocialLinks == null
                  ? MenuBottomStatusBar(formFactor: formFactor)
                  : MenuBottomStatusBar(
                      formFactor: formFactor,
                      showSocialLinks: showSocialLinks,
                    ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  // Tests run on the Dart VM, where `kIsWeb` is false.
  testWidgets('should hide the social buttons by default outside Web', (
    tester,
  ) async {
    await pumpBar(tester);

    expect(github, findsNothing);
    expect(youtube, findsNothing);
    expect(status, findsOneWidget);
    expect(version, findsOneWidget);
  });

  testWidgets('should open the matching link when a button is tapped', (
    tester,
  ) async {
    await pumpBar(tester, showSocialLinks: true);

    await tester.tap(github);
    await tester.tap(youtube);
    await tester.pumpAndSettle();

    verifyInOrder([
      () => openProjectLink(
        const OpenProjectLinkParams(link: ProjectLink.github),
      ),
      () => openProjectLink(
        const OpenProjectLinkParams(link: ProjectLink.youtube),
      ),
    ]);
  });

  testWidgets('should expose localized labels and identifiers', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpBar(tester, showSocialLinks: true, locale: const Locale('uk'));

    final githubData = tester.getSemantics(github).getSemanticsData();
    expect(githubData.identifier, 'menu_github_button');
    expect(githubData.label, 'Відкрити проєкт на GitHub');
    final youtubeData = tester.getSemantics(youtube).getSemanticsData();
    expect(youtubeData.identifier, 'menu_youtube_button');
    expect(youtubeData.label, 'Відкрити YouTube');
    handle.dispose();
  });

  for (final width in <double>[320, 390, 600, 834, 1194, 1440, 2560]) {
    testWidgets('should center the buttons without overlap at $width px', (
      tester,
    ) async {
      await pumpBar(tester, width: width, showSocialLinks: true);

      expect(tester.takeException(), isNull);
      final buttons = tester
          .getRect(github)
          .expandToInclude(tester.getRect(youtube));
      expect(buttons.center.dx, moreOrLessEquals(width / 2, epsilon: 0.5));
      expect(buttons.overlaps(tester.getRect(status)), isFalse);
      expect(buttons.overlaps(tester.getRect(version)), isFalse);
    });
  }
}
