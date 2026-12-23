import 'package:fpdart/fpdart.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/features/menu/domain/entities/menu_connection_status.dart';
import 'package:street_bridge/features/menu/domain/entities/menu_realtime_event.dart';
import 'package:street_bridge/features/menu/domain/entities/project_link.dart';

/// Main Menu data contract for user channel events, live connection health,
/// paused-match resumption, app version metadata, and project links.
abstract interface class MenuRepository {
  /// Streams incoming `user:<uid>` Realtime Broadcast events.
  Stream<MenuRealtimeEvent> watchIncomingUserEvents();

  /// Streams combined OS connectivity + Supabase Realtime connection status.
  Stream<MenuConnectionStatus> watchConnectionStatus();

  /// Calls `POST /game/$matchId/resume`, updates global Presence availability
  /// to `'in_table'`, and returns the resumed match's `tableId`.
  Future<Either<Failure, String>> resumePausedMatch(String matchId);

  /// Reads the app version label with build number (e.g., `v1.0.1 (15)`),
  /// falling back to `v1.0.0` when platform info is unavailable.
  Future<String> getAppVersion();

  /// Opens a public project page in a new browser tab.
  Future<Either<Failure, Unit>> openProjectLink(ProjectLink link);
}
