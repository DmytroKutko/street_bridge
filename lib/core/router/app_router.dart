import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:street_bridge/core/audio/audio_service.dart';
import 'package:street_bridge/core/di/injection.dart';
import 'package:street_bridge/core/router/app_routes.dart';
import 'package:street_bridge/features/auth/domain/repositories/auth_repository.dart';
import 'package:street_bridge/features/auth/presentation/bloc/account_bloc.dart';
import 'package:street_bridge/features/auth/presentation/bloc/account_event.dart';
import 'package:street_bridge/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:street_bridge/features/auth/presentation/bloc/nickname_bloc.dart';
import 'package:street_bridge/features/auth/presentation/screens/account_screen.dart';
import 'package:street_bridge/features/auth/presentation/screens/nickname_screen.dart';
import 'package:street_bridge/features/auth/presentation/screens/splash_screen.dart';
import 'package:street_bridge/features/game/presentation/bloc/game_bloc.dart';
import 'package:street_bridge/features/game/presentation/screens/game_table_screen.dart';
import 'package:street_bridge/features/guide/presentation/screens/game_guide_screen.dart';
import 'package:street_bridge/features/guide/presentation/widgets/guide_page.dart';
import 'package:street_bridge/features/history/presentation/bloc/history_bloc.dart';
import 'package:street_bridge/features/history/presentation/bloc/history_event.dart';
import 'package:street_bridge/features/history/presentation/screens/match_history_screen.dart';
import 'package:street_bridge/features/lobby/presentation/bloc/lobby_bloc.dart';
import 'package:street_bridge/features/lobby/presentation/bloc/lobby_event.dart';
import 'package:street_bridge/features/menu/presentation/bloc/menu_bloc.dart';
import 'package:street_bridge/features/menu/presentation/bloc/menu_event.dart';
import 'package:street_bridge/features/menu/presentation/screens/main_menu_screen.dart';
import 'package:street_bridge/features/settings/presentation/bloc/account_settings_bloc.dart';
import 'package:street_bridge/features/settings/presentation/bloc/account_settings_event.dart';

/// Creates the application [GoRouter] wiring the MVP + account routes with scoped
/// `@injectable` BLoCs provided strictly at route boundaries.
///
/// Every route except Splash requires a bootstrapped guest session
/// ([isSessionReady]). Without this guard a browser reload on `/#/menu`
/// restores the deep link but skips anonymous sign-in, leaving the app with no
/// Firebase token and a permanently "Reconnecting…" Realtime session.
GoRouter createAppRouter({
  String initialLocation = AppRoutes.splash,
  bool Function()? isSessionReady,
}) {
  final sessionReady =
      isSessionReady ?? () => getIt<AuthRepository>().currentProfile != null;
  return GoRouter(
    initialLocation: initialLocation,
    redirect: (context, state) => redirectWithoutSession(
      state.matchedLocation,
      sessionReady: sessionReady(),
    ),
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) {
          // The bootstrap event is dispatched by SplashScreen, which owns
          // the localized biometric prompt text.
          return BlocProvider<AuthBloc>(
            create: (_) => getIt<AuthBloc>(),
            child: SplashScreen(
              initialToast: state.extra is String
                  ? state.extra! as String
                  : null,
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.menu,
        builder: (context, state) {
          final initialToast = state.extra is String
              ? state.extra! as String
              : null;
          return MultiBlocProvider(
            providers: [
              BlocProvider<MenuBloc>(
                create: (_) => getIt<MenuBloc>()..add(const MenuStarted()),
              ),
              BlocProvider<AccountSettingsBloc>(
                create: (_) =>
                    getIt<AccountSettingsBloc>()
                      ..add(const AccountSettingsStarted()),
              ),
            ],
            child: MainMenuScreen(initialToast: initialToast),
          );
        },
        routes: [
          GoRoute(
            path: AppRoutes.rulesSegment,
            pageBuilder: (context, state) =>
                GuidePage(key: state.pageKey, child: const GameGuideScreen()),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.tablePattern,
        builder: (context, state) {
          final tableId = state.pathParameters['tableId'] ?? '';
          return MultiBlocProvider(
            providers: [
              BlocProvider<LobbyBloc>(
                create: (_) =>
                    getIt<LobbyBloc>()..add(LobbySubscribed(tableId: tableId)),
              ),
              BlocProvider<GameBloc>(create: (_) => getIt<GameBloc>()),
            ],
            child: GameTableScreen(
              tableId: tableId,
              audioService: getIt<AudioService>(),
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.account,
        builder: (context, state) {
          return BlocProvider<AccountBloc>(
            create: (_) => getIt<AccountBloc>()..add(const AccountStarted()),
            child: const AccountScreen(),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.nickname,
        builder: (context, state) {
          return BlocProvider<NicknameBloc>(
            create: (_) => getIt<NicknameBloc>(),
            child: const NicknameScreen(),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.history,
        builder: (context, state) {
          return BlocProvider<HistoryBloc>(
            create: (_) => getIt<HistoryBloc>()..add(const HistoryLoaded()),
            child: const MatchHistoryScreen(),
          );
        },
      ),
    ],
  );
}

/// Sends any non-Splash location to Splash until a session exists. The
/// nickname step is reachable before a registered profile exists.
String? redirectWithoutSession(String location, {required bool sessionReady}) {
  if (sessionReady ||
      location == AppRoutes.splash ||
      location == AppRoutes.nickname) {
    return null;
  }
  return AppRoutes.splash;
}
