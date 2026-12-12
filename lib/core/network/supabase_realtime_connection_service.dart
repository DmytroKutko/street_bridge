import 'dart:async';

import 'package:street_bridge/core/network/realtime_auth_refresher.dart';
import 'package:street_bridge/core/network/realtime_connection_service.dart';
import 'package:street_bridge/core/network/realtime_token_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:talker_flutter/talker_flutter.dart';

/// Supabase Realtime implementation of [RealtimeConnectionService] using
/// private channels authorized by `realtime.messages` RLS.
final class SupabaseRealtimeConnectionService
    implements RealtimeConnectionService {
  /// The client must be created with `accessToken: tokenProvider.getToken`.
  SupabaseRealtimeConnectionService(
    this._client,
    this._talker, [
    this._tokenProvider,
  ]) : _authRefresher = RealtimeAuthRefresher(
         // `setAuth(null)` re-reads the client's custom `accessToken` callback
         // (the cached Realtime token, renewed before it expires).
         () => _client?.realtime.setAuth(null) ?? Future<void>.value(),
         _talker,
       );

  final SupabaseClient? _client;
  final Talker _talker;
  final RealtimeTokenProvider? _tokenProvider;
  final RealtimeAuthRefresher _authRefresher;

  static const List<String> _userEvents = [
    'invite_received',
    'invite_cancelled',
    'player_kicked',
  ];

  static const List<String> _tableEvents = [
    'table_updated',
    'player_joined',
    'player_left',
    'player_kicked',
    'invite_declined',
    'table_closed',
    'match_started',
    'turn_resolved',
    'match_paused',
    'match_resumed',
    'match_ended',
    'match_aborted',
  ];

  RealtimeChannel? _presenceChannel;
  RealtimeChannel? _userChannel;
  RealtimeChannel? _tableChannel;
  RealtimeChannel? _handChannel;

  String? _activeTableId;
  String? _activeHandTopic;
  String? _userId;
  String? _guestCode;
  String? _displayName;
  String _availability = 'online';

  Map<String, GlobalPresenceEntry> _globalPresence = const {};
  bool _isConnected = false;

  final _presenceCtrl =
      StreamController<Map<String, GlobalPresenceEntry>>.broadcast();
  final _connectedCtrl = StreamController<bool>.broadcast();
  final _userEventsCtrl = StreamController<RealtimeEventMessage>.broadcast();
  final _tableEventsCtrl = StreamController<RealtimeEventMessage>.broadcast();
  final _tablePresenceCtrl =
      StreamController<TablePresenceSnapshot>.broadcast();
  final _handEventsCtrl = StreamController<RealtimeEventMessage>.broadcast();

  @override
  Map<String, GlobalPresenceEntry> get latestGlobalPresence => _globalPresence;

  @override
  Stream<Map<String, GlobalPresenceEntry>> watchGlobalPresence() async* {
    yield _globalPresence;
    yield* _presenceCtrl.stream;
  }

  @override
  Stream<bool> watchRealtimeConnected() async* {
    yield _isConnected;
    yield* _connectedCtrl.stream.distinct();
  }

  @override
  Stream<RealtimeEventMessage> watchUserEvents() => _userEventsCtrl.stream;

  @override
  Stream<RealtimeEventMessage> watchTableEvents(String tableId) =>
      _tableEventsCtrl.stream;

  @override
  Stream<TablePresenceSnapshot> watchTablePresence(String tableId) =>
      _tablePresenceCtrl.stream;

  @override
  Stream<RealtimeEventMessage> watchHandEvents() => _handEventsCtrl.stream;

  @override
  Future<void> connectGlobalSession({
    required String userId,
    required String guestCode,
    required String displayName,
    String availability = 'online',
  }) async {
    final client = _client;
    if (client == null) return;

    await disconnectGlobalSession();
    await _authRefresher.refreshNow();
    _authRefresher.start();
    _userId = userId;
    _guestCode = guestCode;
    _displayName = displayName;
    _availability = availability;

    final presenceChannel = client.channel(
      'presence:players',
      opts: RealtimeChannelConfig(key: userId, private: true),
    );
    _presenceChannel = presenceChannel;

    presenceChannel
      ..onPresenceSync((_) => _syncGlobalPresence(presenceChannel))
      ..onPresenceJoin((_) => _syncGlobalPresence(presenceChannel))
      ..onPresenceLeave((_) => _syncGlobalPresence(presenceChannel))
      ..subscribe((status, [error]) {
        _logChannelStatus('presence:players', status, error);
        final connected = status == RealtimeSubscribeStatus.subscribed;
        _isConnected = connected;
        if (!_connectedCtrl.isClosed) _connectedCtrl.add(connected);
        if (connected) unawaited(_trackGlobalPresence());
      });

    final userChannel = client.channel(
      'user:$userId',
      opts: const RealtimeChannelConfig(private: true),
    );
    _userChannel = userChannel;
    _bindBroadcastEvents(userChannel, _userEvents, _userEventsCtrl);
    userChannel.subscribe(
      (status, [error]) => _logChannelStatus('user', status, error),
    );
  }

  @override
  Future<void> updateGlobalAvailability(String availability) async {
    _availability = availability;
    await _trackGlobalPresence();
  }

  Future<void> _trackGlobalPresence() async {
    final channel = _presenceChannel;
    final userId = _userId;
    if (channel == null || userId == null) return;
    try {
      await channel.track(<String, dynamic>{
        'user_id': userId,
        'guest_code': _guestCode ?? '',
        'display_name': _displayName ?? '',
        'availability': _availability,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
    } on Object catch (error) {
      _talker.debug('[Realtime] track presence skipped: $error');
    }
  }

  void _syncGlobalPresence(RealtimeChannel channel) {
    _globalPresence = parseGlobalPresenceStates(channel.presenceState());
    if (!_presenceCtrl.isClosed) _presenceCtrl.add(_globalPresence);
  }

  @override
  Future<void> disconnectGlobalSession() async {
    _authRefresher.stop();
    // The next session may belong to a different Firebase user.
    _tokenProvider?.invalidate();
    await leaveHandChannel();
    await leaveTableChannel();
    await _removeChannel(_presenceChannel, untrack: true);
    await _removeChannel(_userChannel);
    _presenceChannel = null;
    _userChannel = null;
    _isConnected = false;
    _globalPresence = const {};
  }

  @override
  Future<void> joinTableChannel({
    required String tableId,
    required String userId,
    required String displayName,
    required int seatIndex,
  }) async {
    final client = _client;
    if (client == null) return;
    if (_activeTableId == tableId && _tableChannel != null) return;
    await leaveTableChannel();
    _activeTableId = tableId;
    await _authRefresher.refreshNow();

    final channel = client.channel(
      'table:$tableId',
      opts: RealtimeChannelConfig(key: userId, private: true),
    );
    _tableChannel = channel;
    _bindBroadcastEvents(channel, _tableEvents, _tableEventsCtrl);

    channel
      ..onPresenceSync((_) => _emitTablePresence(channel))
      ..onPresenceJoin(
        (p) =>
            _emitTablePresence(channel, joined: _uids(p.newPresences, p.key)),
      )
      ..onPresenceLeave(
        (p) => _emitTablePresence(channel, left: _uids(p.leftPresences, p.key)),
      )
      ..subscribe((status, [error]) {
        _logChannelStatus('table', status, error);
        if (status == RealtimeSubscribeStatus.subscribed) {
          unawaited(
            channel.track(<String, dynamic>{
              'user_id': userId,
              'display_name': displayName,
              'seat_index': seatIndex,
              'joined_at': DateTime.now().toUtc().toIso8601String(),
            }),
          );
        }
      });
  }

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

  @override
  Future<void> leaveTableChannel() async {
    final channel = _tableChannel;
    _tableChannel = null;
    _activeTableId = null;
    await _removeChannel(channel, untrack: true);
  }

  @override
  Future<void> joinHandChannel(String topic) async {
    final client = _client;
    if (client == null || topic.isEmpty) return;
    if (_activeHandTopic == topic && _handChannel != null) return;
    await leaveHandChannel();
    _activeHandTopic = topic;
    await _authRefresher.refreshNow();

    final channel = client.channel(
      topic,
      opts: const RealtimeChannelConfig(private: true),
    );
    _handChannel = channel;
    _bindBroadcastEvents(channel, const [
      'player_state_synced',
    ], _handEventsCtrl);
    channel.subscribe(
      (status, [error]) => _logChannelStatus('hand', status, error),
    );
  }

  @override
  Future<void> leaveHandChannel() async {
    final channel = _handChannel;
    _handChannel = null;
    _activeHandTopic = null;
    await _removeChannel(channel);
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

  @override
  Future<void> dispose() async {
    await disconnectGlobalSession();
    await _presenceCtrl.close();
    await _connectedCtrl.close();
    await _userEventsCtrl.close();
    await _tableEventsCtrl.close();
    await _tablePresenceCtrl.close();
    await _handEventsCtrl.close();
  }
}
