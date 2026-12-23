import 'dart:async';

import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:meta/meta.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:street_bridge/core/error/error_mapper.dart';
import 'package:street_bridge/core/error/exceptions.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/links/external_link_launcher.dart';
import 'package:street_bridge/core/network/connectivity_service.dart';
import 'package:street_bridge/core/network/realtime_connection_service.dart';
import 'package:street_bridge/core/network/supabase_edge_client.dart';
import 'package:street_bridge/features/lobby/data/dtos/lobby_dtos.dart';
import 'package:street_bridge/features/menu/domain/entities/menu_connection_status.dart';
import 'package:street_bridge/features/menu/domain/entities/menu_realtime_event.dart';
import 'package:street_bridge/features/menu/domain/entities/project_link.dart';
import 'package:street_bridge/features/menu/domain/repositories/menu_repository.dart';
import 'package:talker_flutter/talker_flutter.dart';

/// Raw `pubspec.yaml` version parts reported by `package_info_plus`.
typedef AppVersionInfo = ({String version, String buildNumber});

/// Formats the user-facing version label `v<semver> (<build>)`, e.g.
/// `v1.0.1 (15)`, or `null` when the semantic version is unavailable.
@visibleForTesting
String? formatAppVersionLabel(String version, String buildNumber) {
  final semver = version.trim();
  if (semver.isEmpty) {
    return null;
  }
  final prefixed = semver.startsWith('v') ? semver : 'v$semver';
  final build = buildNumber.trim();
  return build.isEmpty ? prefixed : '$prefixed ($build)';
}

/// Parses raw `user:<uid>` Realtime Broadcast messages into typed [MenuRealtimeEvent]s.
@visibleForTesting
MenuRealtimeEvent? parseMenuUserEvent(RealtimeEventMessage message) {
  final payload = message.payload;
  try {
    return switch (message.event) {
      'invite_received' => _parseInviteReceived(payload),
      'invite_cancelled' => _parseInviteCancelled(payload),
      'player_kicked' => _parsePlayerKicked(payload),
      _ => null,
    };
  } on Object {
    return null;
  }
}

MenuRealtimeEvent? _parseInviteReceived(Map<String, dynamic> payload) {
  final inviteMap = payload['invite'];
  if (inviteMap is! Map<String, dynamic>) {
    return null;
  }
  return InviteReceivedMenuEvent(TableInviteDto.fromJson(inviteMap).toEntity());
}

MenuRealtimeEvent? _parseInviteCancelled(Map<String, dynamic> payload) {
  final inviteId = payload['invite_id'] as String?;
  if (inviteId == null || inviteId.isEmpty) {
    return null;
  }
  return InviteCancelledMenuEvent(inviteId);
}

MenuRealtimeEvent? _parsePlayerKicked(Map<String, dynamic> payload) {
  final tableId = payload['table_id'] as String?;
  if (tableId == null || tableId.isEmpty) {
    return null;
  }
  return PlayerKickedMenuEvent(tableId);
}

/// Coordinates Main Menu connectivity status, `user:<uid>` broadcasts,
/// paused-match resumption, app version lookup, and project links.
@LazySingleton(as: MenuRepository)
final class MenuRepositoryImpl implements MenuRepository {
  MenuRepositoryImpl(
    this._connectivityService,
    this._realtimeService,
    this._edgeClient,
    this._linkLauncher,
    this._talker,
  ) : _versionLoader = _defaultVersionLoader;

  @visibleForTesting
  MenuRepositoryImpl.withVersionLoader(
    this._connectivityService,
    this._realtimeService,
    this._edgeClient,
    this._linkLauncher,
    this._talker,
    this._versionLoader,
  );

  static const String _fallbackVersion = 'v1.0.0';

  final ConnectivityService _connectivityService;
  final RealtimeConnectionService _realtimeService;
  final SupabaseEdgeClient _edgeClient;
  final ExternalLinkLauncher _linkLauncher;
  final Talker _talker;
  final Future<AppVersionInfo> Function() _versionLoader;

  static Future<AppVersionInfo> _defaultVersionLoader() async {
    final info = await PackageInfo.fromPlatform();
    return (version: info.version, buildNumber: info.buildNumber);
  }

  @override
  Stream<MenuRealtimeEvent> watchIncomingUserEvents() {
    return _realtimeService
        .watchUserEvents()
        .map(parseMenuUserEvent)
        .where((event) => event != null)
        .cast<MenuRealtimeEvent>();
  }

  @override
  Stream<MenuConnectionStatus> watchConnectionStatus() {
    StreamSubscription<bool>? connectivitySub;
    StreamSubscription<bool>? realtimeSub;
    bool? isOsOnline;
    bool? isRealtimeConnected;
    MenuConnectionStatus? lastEmitted;
    late final StreamController<MenuConnectionStatus> controller;

    void emitCombined() {
      if (controller.isClosed) {
        return;
      }
      final osOnline = isOsOnline;
      if (osOnline == null) {
        return;
      }
      final next = !osOnline
          ? MenuConnectionStatus.offline
          : (isRealtimeConnected ?? false)
          ? MenuConnectionStatus.online
          : MenuConnectionStatus.reconnecting;
      if (next != lastEmitted) {
        lastEmitted = next;
        controller.add(next);
      }
    }

    controller = StreamController<MenuConnectionStatus>(
      onListen: () {
        connectivitySub = _connectivityService.watchOnline().listen(
          (online) {
            isOsOnline = online;
            emitCombined();
          },
          onError: (Object error, StackTrace stackTrace) {
            _talker.handle(
              error,
              stackTrace,
              '[MenuRepository] watchOnline error',
            );
            isOsOnline = false;
            emitCombined();
          },
        );
        realtimeSub = _realtimeService.watchRealtimeConnected().listen(
          (connected) {
            isRealtimeConnected = connected;
            emitCombined();
          },
          onError: (Object error, StackTrace stackTrace) {
            _talker.handle(
              error,
              stackTrace,
              '[MenuRepository] watchRealtimeConnected error',
            );
            isRealtimeConnected = false;
            emitCombined();
          },
        );
      },
      onCancel: () async {
        await connectivitySub?.cancel();
        await realtimeSub?.cancel();
        unawaited(controller.close());
      },
    );

    return controller.stream;
  }

  @override
  Future<Either<Failure, String>> resumePausedMatch(String matchId) async {
    try {
      final response = await _edgeClient.post('/game/$matchId/resume');
      final playerView = response.data['player_view'];
      final tableId = playerView is Map<String, dynamic>
          ? playerView['table_id'] as String?
          : null;
      if (tableId == null || tableId.isEmpty) {
        throw const ServerException(
          'Missing table_id in resume match response.',
          statusCode: 500,
          code: 'INTERNAL_ERROR',
        );
      }
      await _safeUpdateAvailability('in_table');
      return Right<Failure, String>(tableId);
    } on Object catch (error, stackTrace) {
      _talker.handle(
        error,
        stackTrace,
        '[MenuRepository] resumePausedMatch failed',
      );
      return Left<Failure, String>(mapExceptionToFailure(error));
    }
  }

  @override
  Future<String> getAppVersion() async {
    try {
      final info = await _versionLoader();
      return formatAppVersionLabel(info.version, info.buildNumber) ??
          _fallbackVersion;
    } on Object catch (error) {
      _talker.debug('[MenuRepository] PackageInfo fallback used: $error');
      return _fallbackVersion;
    }
  }

  @override
  Future<Either<Failure, Unit>> openProjectLink(ProjectLink link) async {
    try {
      if (await _linkLauncher.open(link.uri)) {
        return const Right<Failure, Unit>(unit);
      }
      _talker.warning('[MenuRepository] No handler for ${link.uri}');
    } on Object catch (error, stackTrace) {
      _talker.handle(
        error,
        stackTrace,
        '[MenuRepository] openProjectLink failed',
      );
    }
    return const Left<Failure, Unit>(
      UnsupportedPlatformFailure('The link could not be opened.'),
    );
  }

  Future<void> _safeUpdateAvailability(String availability) async {
    try {
      await _realtimeService.updateGlobalAvailability(availability);
    } on Object catch (error) {
      _talker.debug(
        '[MenuRepository] Presence availability update skipped: $error',
      );
    }
  }
}
