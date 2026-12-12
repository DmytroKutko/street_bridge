import 'package:fpdart/fpdart.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/features/menu/domain/entities/menu_connection_status.dart';
import 'package:street_bridge/features/menu/domain/entities/menu_realtime_event.dart';

/// Main Menu data contract for user channel events, live connection health,
/// paused-match resumption, and app version metadata.
abstract interface class MenuRepository {
  /// Streams incoming `user:<uid>` Realtime Broadcast events.
  Stream<MenuRealtimeEvent> watchIncomingUserEvents();

  /// Streams combined OS connectivity + Supabase Realtime connection status.
  Stream<MenuConnectionStatus> watchConnectionStatus();

  /// Calls `POST /game/$matchId/resume`, updates global Presence availability
  /// to `'in_table'`, and returns the resumed match's `tableId`.
  Future<Either<Failure, String>> resumePausedMatch(String matchId);

  /// Reads the semantic app version (e.g., `v1.0.0`) with a safe fallback.
  Future<String> getAppVersion();
}
