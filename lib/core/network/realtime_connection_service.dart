import 'dart:async';

import 'package:street_bridge/core/network/realtime_models.dart';

export 'package:street_bridge/core/network/realtime_models.dart';
export 'package:street_bridge/core/network/supabase_realtime_connection_service.dart';

/// Manages all 4 Street Bridge Supabase Realtime channel scopes cleanly:
/// `presence:players`, `user:<uid>`, `table:<tableId>`, `hand:<matchId>:<secret>`.
///
/// Every channel is private: the backend authorizes joins through
/// `realtime.messages` RLS against a short-lived Supabase-signed Realtime
/// token (see `RealtimeTokenProvider`), and only the server can publish
/// Broadcast events (clients may only track Presence).
abstract interface class RealtimeConnectionService {
  Map<String, GlobalPresenceEntry> get latestGlobalPresence;
  Stream<Map<String, GlobalPresenceEntry>> watchGlobalPresence();
  Stream<bool> watchRealtimeConnected();

  Future<void> connectGlobalSession({
    required String userId,
    required String guestCode,
    required String displayName,
    String availability = 'online',
  });

  Future<void> updateGlobalAvailability(String availability);
  Future<void> disconnectGlobalSession();

  Stream<RealtimeEventMessage> watchUserEvents();

  Future<void> joinTableChannel({
    required String tableId,
    required String userId,
    required String displayName,
    required int seatIndex,
  });
  Stream<RealtimeEventMessage> watchTableEvents(String tableId);
  Stream<TablePresenceSnapshot> watchTablePresence(String tableId);
  Future<void> leaveTableChannel();

  Future<void> joinHandChannel(String topic);
  Stream<RealtimeEventMessage> watchHandEvents();
  Future<void> leaveHandChannel();

  /// Drops every channel (presence included) while the app is backgrounded,
  /// remembering what was joined: a backgrounded player counts as disconnected.
  Future<void> suspend();

  /// Rejoins everything [suspend] dropped; the table channel then emits
  /// [kTableChannelRejoinedEvent] so the game resyncs.
  Future<void> resumeAfterSuspend();

  Future<void> dispose();
}
