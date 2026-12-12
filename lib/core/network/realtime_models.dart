import 'package:equatable/equatable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Raw presence entry tracked on `presence:players`.
final class GlobalPresenceEntry extends Equatable {
  const GlobalPresenceEntry({
    required this.userId,
    required this.guestCode,
    required this.displayName,
    required this.availability,
  });

  final String userId;
  final String guestCode;
  final String displayName;
  final String availability;

  @override
  List<Object?> get props => [userId, guestCode, displayName, availability];
}

/// Generic Realtime Broadcast message emitted on `user:*`, `table:*`, or `hand:*`.
final class RealtimeEventMessage extends Equatable {
  const RealtimeEventMessage({required this.event, required this.payload});

  final String event;
  final Map<String, dynamic> payload;

  @override
  List<Object?> get props => [event, payload];
}

/// Presence join/leave delta on `table:<tableId>` used for 15s disconnect grace.
final class TablePresenceSnapshot extends Equatable {
  const TablePresenceSnapshot({
    required this.presentUserIds,
    this.joinedUserIds = const <String>{},
    this.leftUserIds = const <String>{},
  });

  final Set<String> presentUserIds;
  final Set<String> joinedUserIds;
  final Set<String> leftUserIds;

  @override
  List<Object?> get props => [presentUserIds, joinedUserIds, leftUserIds];
}

/// Extracts typed global player presence entries from a Supabase Presence channel.
Map<String, GlobalPresenceEntry> parseGlobalPresenceStates(
  List<SinglePresenceState> rawStates,
) {
  final mapped = <String, GlobalPresenceEntry>{};
  for (final state in rawStates) {
    for (final presence in state.presences) {
      final payload = presence.payload;
      final uid = payload['user_id'] as String? ?? state.key;
      if (uid.isEmpty) continue;
      mapped[uid] = GlobalPresenceEntry(
        userId: uid,
        guestCode: payload['guest_code'] as String? ?? '',
        displayName: payload['display_name'] as String? ?? uid,
        availability: payload['availability'] as String? ?? 'online',
      );
    }
  }
  return Map.unmodifiable(mapped);
}

/// Unwraps Supabase Realtime's `{ type: 'broadcast', event, payload }` wrapper
/// returned by `RealtimeChannel.onBroadcast`, returning the inner event map.
Map<String, dynamic> unwrapBroadcastPayload(Map<String, dynamic> raw) {
  final inner = raw['payload'];
  if (inner is Map<String, dynamic>) {
    return inner;
  }
  if (inner is Map) {
    return Map<String, dynamic>.from(inner);
  }
  return raw;
}

/// Extracts currently connected user IDs from a `table:<tableId>` Presence channel.
Set<String> parseTablePresentUserIds(List<SinglePresenceState> rawStates) {
  final present = <String>{};
  for (final state in rawStates) {
    for (final presence in state.presences) {
      final uid = presence.payload['user_id'] as String? ?? state.key;
      if (uid.isNotEmpty) {
        present.add(uid);
      }
    }
  }
  return present;
}

/// Synthetic `table:<id>` event emitted locally (never by the server) when the
/// table channel is subscribed again after a drop or app suspension, so the
/// game can resync state it may have missed while disconnected.
const String kTableChannelRejoinedEvent = 'realtime_channel_rejoined';

/// Synthetic `table:<id>` event emitted locally when Realtime RLS refuses the
/// table channel, i.e. the server no longer considers us seated.
const String kTableChannelAccessDeniedEvent = 'realtime_channel_access_denied';
