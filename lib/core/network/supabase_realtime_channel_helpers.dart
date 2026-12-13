part of 'supabase_realtime_connection_service.dart';

/// Parameters needed to rejoin `table:<id>` after a suspension.
typedef _TableJoin = ({
  String tableId,
  String userId,
  String displayName,
  int seatIndex,
});

/// Everything [SupabaseRealtimeConnectionService.suspend] tore down.
typedef _SuspendedSession = ({
  String userId,
  String guestCode,
  String displayName,
  String availability,
  _TableJoin? table,
  String? handTopic,
});

/// Channel plumbing shared by the service's join/leave methods.
extension _RealtimeChannelHelpers on SupabaseRealtimeConnectionService {
  Set<String> _uids(List<Presence> presences, String fallbackKey) => presences
      .map((p) => p.payload['user_id'] as String? ?? fallbackKey)
      .where((id) => id.isNotEmpty)
      .toSet();

  void _emitTablePresence(
    RealtimeChannel channel, {
    Set<String> joined = const <String>{},
    Set<String> left = const <String>{},
  }) {
    if (_tablePresenceCtrl.isClosed) return;
    _tablePresenceCtrl.add(
      TablePresenceSnapshot(
        presentUserIds: parseTablePresentUserIds(channel.presenceState()),
        joinedUserIds: joined,
        leftUserIds: left,
      ),
    );
  }

  /// Logs channel lifecycle changes; topics with secrets are never logged.
  void _logChannelStatus(
    String scope,
    RealtimeSubscribeStatus status,
    Object? error,
  ) {
    // Server errors echo the topic, which for `hand:` contains the secret.
    final detail = error == null
        ? ''
        : scope == 'hand'
        ? ' err=<redacted>'
        : ' err=$error';
    final message = '[Realtime] $scope status=${status.name}$detail';
    if (status == RealtimeSubscribeStatus.subscribed) {
      _talker.debug(message);
    } else {
      _talker.warning(message);
    }
  }

  void _bindBroadcastEvents(
    RealtimeChannel channel,
    List<String> events,
    StreamController<RealtimeEventMessage> controller,
  ) {
    for (final eventName in events) {
      channel.onBroadcast(
        event: eventName,
        callback: (rawPayload) {
          final unwrapped = unwrapBroadcastPayload(rawPayload);
          _talker.debug('[Realtime] broadcast event=$eventName');
          if (!controller.isClosed) {
            controller.add(
              RealtimeEventMessage(event: eventName, payload: unwrapped),
            );
          }
        },
      );
    }
  }

  Future<void> _removeChannel(
    RealtimeChannel? channel, {
    bool untrack = false,
  }) async {
    final client = _client;
    if (client == null || channel == null) return;
    try {
      if (untrack) await channel.untrack();
      await client.removeChannel(channel);
    } on Object {
      // Ignore cleanup errors on already closed sockets.
    }
  }

  void _emitSyntheticTableEvent(String event) {
    if (_tableEventsCtrl.isClosed) return;
    _tableEventsCtrl.add(
      RealtimeEventMessage(event: event, payload: const <String, dynamic>{}),
    );
  }

  /// Realtime answers an RLS refusal with an `Unauthorized` channel error;
  /// a rejected socket JWT surfaces as `InvalidJWTToken` / `Token has expired`.
  /// All of them are cured by a fresh token, or mean we lost access.
  bool _isAccessDenied(Object? error) {
    if (error == null) return false;
    final text = error.toString();
    return text.contains('Unauthorized') ||
        text.contains('InvalidJWTToken') ||
        text.contains('Token has expired');
  }
}
