// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:connectivity_plus/connectivity_plus.dart' as _i895;
import 'package:flutter_secure_storage/flutter_secure_storage.dart' as _i558;
import 'package:get_it/get_it.dart' as _i174;
import 'package:injectable/injectable.dart' as _i526;
import 'package:street_bridge/core/audio/audio_service.dart' as _i42;
import 'package:street_bridge/core/auth/anonymous_auth_service.dart' as _i543;
import 'package:street_bridge/core/concurrency/compute_runner.dart' as _i618;
import 'package:street_bridge/core/network/connectivity_service.dart' as _i808;
import 'package:street_bridge/core/network/realtime_connection_service.dart'
    as _i225;
import 'package:street_bridge/core/network/supabase_edge_client.dart' as _i486;
import 'package:street_bridge/core/storage/reactive_preferences.dart' as _i698;
import 'package:street_bridge/core/storage/secure_storage_service.dart'
    as _i583;
import 'package:street_bridge/features/auth/data/datasources/auth_local_data_source.dart'
    as _i921;
import 'package:street_bridge/features/auth/data/datasources/auth_remote_data_source.dart'
    as _i339;
import 'package:street_bridge/features/auth/data/repositories/auth_repository_impl.dart'
    as _i52;
import 'package:street_bridge/features/auth/domain/repositories/auth_repository.dart'
    as _i431;
import 'package:street_bridge/features/auth/domain/usecases/disconnect_guest_session_use_case.dart'
    as _i395;
import 'package:street_bridge/features/auth/domain/usecases/ensure_guest_session_use_case.dart'
    as _i147;
import 'package:street_bridge/features/auth/domain/usecases/get_cached_guest_profile_use_case.dart'
    as _i50;
import 'package:street_bridge/features/auth/presentation/bloc/auth_bloc.dart'
    as _i194;
import 'package:street_bridge/features/game/data/datasources/game_remote_data_source.dart'
    as _i528;
import 'package:street_bridge/features/game/data/repositories/game_repository_impl.dart'
    as _i575;
import 'package:street_bridge/features/game/domain/repositories/game_repository.dart'
    as _i955;
import 'package:street_bridge/features/game/domain/usecases/abort_match_use_case.dart'
    as _i423;
import 'package:street_bridge/features/game/domain/usecases/compute_draft_turn_use_case.dart'
    as _i458;
import 'package:street_bridge/features/game/domain/usecases/draw_card_use_case.dart'
    as _i584;
import 'package:street_bridge/features/game/domain/usecases/get_match_state_use_case.dart'
    as _i289;
import 'package:street_bridge/features/game/domain/usecases/get_server_now_use_case.dart'
    as _i760;
import 'package:street_bridge/features/game/domain/usecases/pass_turn_use_case.dart'
    as _i815;
import 'package:street_bridge/features/game/domain/usecases/pause_match_use_case.dart'
    as _i331;
import 'package:street_bridge/features/game/domain/usecases/play_turn_use_case.dart'
    as _i668;
import 'package:street_bridge/features/game/domain/usecases/resume_match_use_case.dart'
    as _i564;
import 'package:street_bridge/features/game/domain/usecases/watch_game_realtime_use_case.dart'
    as _i559;
import 'package:street_bridge/features/game/domain/usecases/watch_table_presence_use_case.dart'
    as _i91;
import 'package:street_bridge/features/game/presentation/bloc/game_bloc.dart'
    as _i139;
import 'package:street_bridge/features/history/data/datasources/history_local_data_source.dart'
    as _i879;
import 'package:street_bridge/features/history/data/datasources/history_remote_data_source.dart'
    as _i217;
import 'package:street_bridge/features/history/data/repositories/history_repository_impl.dart'
    as _i603;
import 'package:street_bridge/features/history/domain/repositories/history_repository.dart'
    as _i482;
import 'package:street_bridge/features/history/domain/usecases/get_match_history_use_case.dart'
    as _i589;
import 'package:street_bridge/features/history/presentation/bloc/history_bloc.dart'
    as _i208;
import 'package:street_bridge/features/lobby/data/datasources/lobby_remote_data_source.dart'
    as _i467;
import 'package:street_bridge/features/lobby/data/repositories/lobby_repository_impl.dart'
    as _i579;
import 'package:street_bridge/features/lobby/domain/repositories/lobby_repository.dart'
    as _i549;
import 'package:street_bridge/features/lobby/domain/usecases/cancel_invite_use_case.dart'
    as _i218;
import 'package:street_bridge/features/lobby/domain/usecases/close_table_use_case.dart'
    as _i242;
import 'package:street_bridge/features/lobby/domain/usecases/create_table_use_case.dart'
    as _i54;
import 'package:street_bridge/features/lobby/domain/usecases/get_current_session_use_case.dart'
    as _i97;
import 'package:street_bridge/features/lobby/domain/usecases/invite_player_use_case.dart'
    as _i361;
import 'package:street_bridge/features/lobby/domain/usecases/kick_player_use_case.dart'
    as _i661;
import 'package:street_bridge/features/lobby/domain/usecases/leave_table_use_case.dart'
    as _i480;
import 'package:street_bridge/features/lobby/domain/usecases/play_again_use_case.dart'
    as _i678;
import 'package:street_bridge/features/lobby/domain/usecases/respond_invite_use_case.dart'
    as _i516;
import 'package:street_bridge/features/lobby/domain/usecases/search_players_use_case.dart'
    as _i203;
import 'package:street_bridge/features/lobby/domain/usecases/start_match_use_case.dart'
    as _i802;
import 'package:street_bridge/features/lobby/domain/usecases/watch_table_lobby_use_case.dart'
    as _i438;
import 'package:street_bridge/features/lobby/presentation/bloc/lobby_bloc.dart'
    as _i374;
import 'package:street_bridge/features/menu/data/repositories/menu_repository_impl.dart'
    as _i165;
import 'package:street_bridge/features/menu/domain/repositories/menu_repository.dart'
    as _i27;
import 'package:street_bridge/features/menu/domain/usecases/get_app_version_use_case.dart'
    as _i255;
import 'package:street_bridge/features/menu/domain/usecases/resume_paused_match_use_case.dart'
    as _i959;
import 'package:street_bridge/features/menu/domain/usecases/watch_incoming_user_events_use_case.dart'
    as _i227;
import 'package:street_bridge/features/menu/domain/usecases/watch_menu_connection_status_use_case.dart'
    as _i617;
import 'package:street_bridge/features/menu/presentation/bloc/menu_bloc.dart'
    as _i396;
import 'package:street_bridge/features/settings/data/repositories/settings_repository_impl.dart'
    as _i407;
import 'package:street_bridge/features/settings/domain/repositories/settings_repository.dart'
    as _i261;
import 'package:street_bridge/features/settings/domain/usecases/set_sfx_enabled_use_case.dart'
    as _i705;
import 'package:street_bridge/features/settings/domain/usecases/watch_settings_use_case.dart'
    as _i631;
import 'package:street_bridge/features/settings/presentation/bloc/settings_bloc.dart'
    as _i192;
import 'package:talker_flutter/talker_flutter.dart' as _i207;

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  _i174.GetIt init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    gh.lazySingleton<_i583.SecureStorageService>(
      () => _i583.FlutterSecureStorageService(gh<_i558.FlutterSecureStorage>()),
    );
    gh.lazySingleton<_i808.ConnectivityService>(
      () => _i808.ConnectivityPlusService(gh<_i895.Connectivity>()),
    );
    gh.lazySingleton<_i618.ComputeRunner>(
      () => const _i618.FlutterComputeRunner(),
    );
    gh.lazySingleton<_i42.AudioService>(
      () => _i42.FlameAudioService(
        gh<_i698.ReactivePreferences>(),
        gh<_i207.Talker>(),
      ),
    );
    gh.lazySingleton<_i27.MenuRepository>(
      () => _i165.MenuRepositoryImpl(
        gh<_i808.ConnectivityService>(),
        gh<_i225.RealtimeConnectionService>(),
        gh<_i486.SupabaseEdgeClient>(),
        gh<_i207.Talker>(),
      ),
    );
    gh.lazySingleton<_i528.GameRemoteDataSource>(
      () => _i528.GameRemoteDataSourceImpl(
        gh<_i486.SupabaseEdgeClient>(),
        gh<_i225.RealtimeConnectionService>(),
      ),
    );
    gh.lazySingleton<_i467.LobbyRemoteDataSource>(
      () => _i467.SupabaseLobbyRemoteDataSource(
        gh<_i486.SupabaseEdgeClient>(),
        gh<_i225.RealtimeConnectionService>(),
      ),
    );
    gh.lazySingleton<_i261.SettingsRepository>(
      () => _i407.SettingsRepositoryImpl(
        gh<_i698.ReactivePreferences>(),
        gh<_i207.Talker>(),
      ),
    );
    gh.lazySingleton<_i458.ComputeDraftTurnUseCase>(
      () => const _i458.ComputeDraftTurnUseCaseImpl(),
    );
    gh.lazySingleton<_i921.AuthLocalDataSource>(
      () => _i921.AuthLocalDataSourceImpl(gh<_i698.ReactivePreferences>()),
    );
    gh.lazySingleton<_i339.AuthRemoteDataSource>(
      () => _i339.AuthRemoteDataSourceImpl(
        gh<_i543.AnonymousAuthService>(),
        gh<_i486.SupabaseEdgeClient>(),
        gh<_i225.RealtimeConnectionService>(),
        gh<_i42.AudioService>(),
      ),
    );
    gh.lazySingleton<_i227.WatchIncomingUserEventsUseCase>(
      () => _i227.WatchIncomingUserEventsUseCaseImpl(gh<_i27.MenuRepository>()),
    );
    gh.lazySingleton<_i617.WatchMenuConnectionStatusUseCase>(
      () =>
          _i617.WatchMenuConnectionStatusUseCaseImpl(gh<_i27.MenuRepository>()),
    );
    gh.lazySingleton<_i959.ResumePausedMatchUseCase>(
      () => _i959.ResumePausedMatchUseCaseImpl(gh<_i27.MenuRepository>()),
    );
    gh.lazySingleton<_i955.GameRepository>(
      () => _i575.GameRepositoryImpl(
        gh<_i528.GameRemoteDataSource>(),
        gh<_i207.Talker>(),
      ),
    );
    gh.lazySingleton<_i423.AbortMatchUseCase>(
      () => _i423.AbortMatchUseCaseImpl(gh<_i955.GameRepository>()),
    );
    gh.lazySingleton<_i431.AuthRepository>(
      () => _i52.AuthRepositoryImpl(
        gh<_i339.AuthRemoteDataSource>(),
        gh<_i921.AuthLocalDataSource>(),
        gh<_i207.Talker>(),
      ),
    );
    gh.lazySingleton<_i289.GetMatchStateUseCase>(
      () => _i289.GetMatchStateUseCaseImpl(gh<_i955.GameRepository>()),
    );
    gh.lazySingleton<_i584.DrawCardUseCase>(
      () => _i584.DrawCardUseCaseImpl(gh<_i955.GameRepository>()),
    );
    gh.lazySingleton<_i564.ResumeMatchUseCase>(
      () => _i564.ResumeMatchUseCaseImpl(gh<_i955.GameRepository>()),
    );
    gh.lazySingleton<_i482.HistoryRepository>(
      () => _i603.HistoryRepositoryImpl(
        gh<_i217.HistoryRemoteDataSource>(),
        gh<_i879.HistoryLocalDataSource>(),
        gh<_i207.Talker>(),
      ),
    );
    gh.lazySingleton<_i255.GetAppVersionUseCase>(
      () => _i255.GetAppVersionUseCaseImpl(gh<_i27.MenuRepository>()),
    );
    gh.lazySingleton<_i668.PlayTurnUseCase>(
      () => _i668.PlayTurnUseCaseImpl(gh<_i955.GameRepository>()),
    );
    gh.lazySingleton<_i50.GetCachedGuestProfileUseCase>(
      () => _i50.GetCachedGuestProfileUseCaseImpl(gh<_i431.AuthRepository>()),
    );
    gh.lazySingleton<_i705.SetSfxEnabledUseCase>(
      () => _i705.SetSfxEnabledUseCaseImpl(gh<_i261.SettingsRepository>()),
    );
    gh.lazySingleton<_i549.LobbyRepository>(
      () => _i579.LobbyRepositoryImpl(
        gh<_i467.LobbyRemoteDataSource>(),
        gh<_i207.Talker>(),
      ),
    );
    gh.lazySingleton<_i631.WatchSettingsUseCase>(
      () => _i631.WatchSettingsUseCaseImpl(gh<_i261.SettingsRepository>()),
    );
    gh.lazySingleton<_i395.DisconnectGuestSessionUseCase>(
      () => _i395.DisconnectGuestSessionUseCaseImpl(gh<_i431.AuthRepository>()),
    );
    gh.lazySingleton<_i242.CloseTableUseCase>(
      () => _i242.CloseTableUseCaseImpl(gh<_i549.LobbyRepository>()),
    );
    gh.lazySingleton<_i147.EnsureGuestSessionUseCase>(
      () => _i147.EnsureGuestSessionUseCaseImpl(gh<_i431.AuthRepository>()),
    );
    gh.lazySingleton<_i589.GetMatchHistoryUseCase>(
      () => _i589.GetMatchHistoryUseCaseImpl(gh<_i482.HistoryRepository>()),
    );
    gh.lazySingleton<_i559.WatchGameRealtimeUseCase>(
      () => _i559.WatchGameRealtimeUseCaseImpl(gh<_i955.GameRepository>()),
    );
    gh.lazySingleton<_i91.WatchTablePresenceUseCase>(
      () => _i91.WatchTablePresenceUseCaseImpl(gh<_i955.GameRepository>()),
    );
    gh.lazySingleton<_i760.GetServerNowUseCase>(
      () => _i760.GetServerNowUseCaseImpl(gh<_i955.GameRepository>()),
    );
    gh.lazySingleton<_i815.PassTurnUseCase>(
      () => _i815.PassTurnUseCaseImpl(gh<_i955.GameRepository>()),
    );
    gh.lazySingleton<_i331.PauseMatchUseCase>(
      () => _i331.PauseMatchUseCaseImpl(gh<_i955.GameRepository>()),
    );
    gh.factory<_i139.GameBloc>(
      () => _i139.GameBloc(
        gh<_i289.GetMatchStateUseCase>(),
        gh<_i668.PlayTurnUseCase>(),
        gh<_i584.DrawCardUseCase>(),
        gh<_i815.PassTurnUseCase>(),
        gh<_i331.PauseMatchUseCase>(),
        gh<_i564.ResumeMatchUseCase>(),
        gh<_i423.AbortMatchUseCase>(),
        gh<_i559.WatchGameRealtimeUseCase>(),
        gh<_i91.WatchTablePresenceUseCase>(),
        gh<_i458.ComputeDraftTurnUseCase>(),
        gh<_i760.GetServerNowUseCase>(),
        gh<_i808.ConnectivityService>(),
        gh<_i42.AudioService>(),
      ),
    );
    gh.factory<_i194.AuthBloc>(
      () => _i194.AuthBloc(
        gh<_i147.EnsureGuestSessionUseCase>(),
        gh<_i50.GetCachedGuestProfileUseCase>(),
      ),
    );
    gh.lazySingleton<_i480.LeaveTableUseCase>(
      () => _i480.LeaveTableUseCaseImpl(gh<_i549.LobbyRepository>()),
    );
    gh.lazySingleton<_i661.KickPlayerUseCase>(
      () => _i661.KickPlayerUseCaseImpl(gh<_i549.LobbyRepository>()),
    );
    gh.lazySingleton<_i438.WatchTableLobbyUseCase>(
      () => _i438.WatchTableLobbyUseCaseImpl(gh<_i549.LobbyRepository>()),
    );
    gh.lazySingleton<_i802.StartMatchUseCase>(
      () => _i802.StartMatchUseCaseImpl(gh<_i549.LobbyRepository>()),
    );
    gh.lazySingleton<_i54.CreateTableUseCase>(
      () => _i54.CreateTableUseCaseImpl(gh<_i549.LobbyRepository>()),
    );
    gh.lazySingleton<_i203.SearchPlayersUseCase>(
      () => _i203.SearchPlayersUseCaseImpl(gh<_i549.LobbyRepository>()),
    );
    gh.lazySingleton<_i97.GetCurrentSessionUseCase>(
      () => _i97.GetCurrentSessionUseCaseImpl(gh<_i549.LobbyRepository>()),
    );
    gh.lazySingleton<_i516.RespondInviteUseCase>(
      () => _i516.RespondInviteUseCaseImpl(gh<_i549.LobbyRepository>()),
    );
    gh.lazySingleton<_i361.InvitePlayerUseCase>(
      () => _i361.InvitePlayerUseCaseImpl(gh<_i549.LobbyRepository>()),
    );
    gh.lazySingleton<_i678.PlayAgainUseCase>(
      () => _i678.PlayAgainUseCaseImpl(gh<_i549.LobbyRepository>()),
    );
    gh.lazySingleton<_i218.CancelInviteUseCase>(
      () => _i218.CancelInviteUseCaseImpl(gh<_i549.LobbyRepository>()),
    );
    gh.factory<_i192.SettingsBloc>(
      () => _i192.SettingsBloc(
        gh<_i631.WatchSettingsUseCase>(),
        gh<_i705.SetSfxEnabledUseCase>(),
      ),
    );
    gh.factory<_i208.HistoryBloc>(
      () => _i208.HistoryBloc(gh<_i589.GetMatchHistoryUseCase>()),
    );
    gh.factory<_i396.MenuBloc>(
      () => _i396.MenuBloc(
        gh<_i431.AuthRepository>(),
        gh<_i255.GetAppVersionUseCase>(),
        gh<_i97.GetCurrentSessionUseCase>(),
        gh<_i617.WatchMenuConnectionStatusUseCase>(),
        gh<_i227.WatchIncomingUserEventsUseCase>(),
        gh<_i54.CreateTableUseCase>(),
        gh<_i959.ResumePausedMatchUseCase>(),
        gh<_i480.LeaveTableUseCase>(),
        gh<_i516.RespondInviteUseCase>(),
        gh<_i395.DisconnectGuestSessionUseCase>(),
        gh<_i42.AudioService>(),
      ),
    );
    gh.factory<_i374.LobbyBloc>(
      () => _i374.LobbyBloc(
        gh<_i97.GetCurrentSessionUseCase>(),
        gh<_i438.WatchTableLobbyUseCase>(),
        gh<_i203.SearchPlayersUseCase>(),
        gh<_i361.InvitePlayerUseCase>(),
        gh<_i218.CancelInviteUseCase>(),
        gh<_i661.KickPlayerUseCase>(),
        gh<_i802.StartMatchUseCase>(),
        gh<_i678.PlayAgainUseCase>(),
        gh<_i480.LeaveTableUseCase>(),
        gh<_i242.CloseTableUseCase>(),
        gh<_i42.AudioService>(),
      ),
    );
    return this;
  }
}
