import 'dart:async';

import 'package:meta/meta.dart';
import 'package:street_bridge/core/network/realtime_auth_gate.dart';
import 'package:street_bridge/core/network/realtime_auth_refresher.dart';
import 'package:street_bridge/core/network/realtime_connection_service.dart';
import 'package:street_bridge/core/network/realtime_token_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:talker_flutter/talker_flutter.dart';

part 'supabase_realtime_channel_helpers.dart';
part 'supabase_realtime_subscriptions.dart';

/// Supabase Realtime implementation of [RealtimeConnectionService] using
/// private channels authorized by `realtime.messages` RLS.
final class SupabaseRealtimeConnectionService
    implements RealtimeConnectionService {
  /// The client must be created with `accessToken: tokenProvider.getToken`.
  SupabaseRealtimeConnectionService(
    this._client,
    this._talker,
    this._tokenProvider, {
    this.tableSlowRetryDelay = const Duration(seconds: 30),
    this.maxTableSlowRetries = 10,
    @visibleForTesting RealtimeDelay? delay,
  }) : _delay = delay ?? Future<void>.delayed,
       _authRefresher = RealtimeAuthRefresher(
         // `setAuth(null)` re-reads the client's custom `accessToken` callback
         // (the cached Realtime token, renewed before it expires).
         () => _client?.realtime.setAuth(null) ?? Future<void>.value(),
         _talker,
       ),
       _authGate = RealtimeAuthGate(
         _tokenProvider,
         (token) => _client?.realtime.setAuth(token) ?? Future<void>.value(),
         _talker,
         delay: delay,
       );

  final SupabaseClient? _client;
  final Talker _talker;
  final RealtimeTokenProvider _tokenProvider;
  final RealtimeDelay _delay;
  final RealtimeAuthRefresher _authRefresher;
  final RealtimeAuthGate _authGate;

  /// Pause between rounds of `table:` token refreshes once a round of
  /// [RealtimeAuthGate.maxUnauthorizedRetries] attempts was still denied.
  final Duration tableSlowRetryDelay;

  /// Slow `table:` retry rounds before the channel is given up until the next
  /// join or resume; the game's resync decides about removal meanwhile.
  final int maxTableSlowRetries;

  static const String _presenceScope = 'presence:players';
  static const String _userScope = 'user';
  static const String _tableScope = 'table';
  static const String _handScope = 'hand';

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

  /// Parameters of the current table join, kept to rejoin after [suspend].
  _TableJoin? _tableJoin;

  /// Set when the table channel dropped (or we suspended) so the next
  /// successful subscribe tells the game to resync.
  bool _tableNeedsResync = false;

  /// Bumped on every table/hand leave so stale joins and recoveries stop.
  int _tableGeneration = 0;
  int _handGeneration = 0;
  int _tableSlowRetries = 0;

  /// What to restore in [resumeAfterSuspend]; `null` when not suspended.
  _SuspendedSession? _suspended;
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
    if (_client == null) return;

    await disconnectGlobalSession();
    _authRefresher.start();
    _userId = userId;
    _guestCode = guestCode;
    _displayName = displayName;
    _availability = availability;
    // Joins wait for a Realtime token in the background: callers (and the
    // lifecycle queue) must not block on a slow or failing token endpoint.
    unawaited(_joinGlobalChannels());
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
    // Pending token waits and Unauthorized recoveries belong to this session.
    _authGate.cancel();
    _authRefresher.stop();
    // The next session may belong to a different Firebase user.
    _tokenProvider.invalidate();
    await leaveHandChannel();
    await leaveTableChannel();
    final presenceChannel = _presenceChannel;
    final userChannel = _userChannel;
    _presenceChannel = null;
    _userChannel = null;
    await _removeChannel(presenceChannel, untrack: true);
    await _removeChannel(userChannel);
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
    if (_client == null) return;
    // Already joined or still waiting for a token / recovering this table.
    if (_activeTableId == tableId && _tableJoin != null) return;
    await leaveTableChannel();
    _activeTableId = tableId;
    _tableJoin = (
      tableId: tableId,
      userId: userId,
      displayName: displayName,
      seatIndex: seatIndex,
    );
    // Subscribe once a token is applied, without blocking the caller: the
    // lobby starts listening to table events right after this returns.
    unawaited(_subscribeTableWhenAuthorized(_tableGeneration));
  }

  @override
  Future<void> leaveTableChannel() async {
    final channel = _tableChannel;
    _tableGeneration++;
    _tableChannel = null;
    _activeTableId = null;
    _tableJoin = null;
    _tableNeedsResync = false;
    _tableSlowRetries = 0;
    _authGate.resetUnauthorizedRetries(_tableScope);
    // A hand channel only exists for a match at this table.
    await leaveHandChannel();
    await _removeChannel(channel, untrack: true);
  }

  @override
  Future<void> joinHandChannel(String topic) async {
    if (_client == null || topic.isEmpty) return;
    if (_activeHandTopic == topic) return;
    await leaveHandChannel();
    _activeHandTopic = topic;
    unawaited(_subscribeHandWhenAuthorized(_handGeneration));
  }

  @override
  Future<void> leaveHandChannel() async {
    final channel = _handChannel;
    _handGeneration++;
    _handChannel = null;
    _activeHandTopic = null;
    _authGate.resetUnauthorizedRetries(_handScope);
    await _removeChannel(channel);
  }

  @override
  Future<void> suspend() async {
    final userId = _userId;
    if (_suspended != null || userId == null) return;
    _suspended = (
      userId: userId,
      guestCode: _guestCode ?? '',
      displayName: _displayName ?? '',
      availability: _availability,
      table: _tableJoin,
      handTopic: _activeHandTopic,
    );
    await disconnectGlobalSession();
    if (!_connectedCtrl.isClosed) _connectedCtrl.add(false);
  }

  @override
  Future<void> resumeAfterSuspend() async {
    final session = _suspended;
    if (session == null) return;
    _suspended = null;
    await connectGlobalSession(
      userId: session.userId,
      guestCode: session.guestCode,
      displayName: session.displayName,
      availability: session.availability,
    );
    final table = session.table;
    if (table == null) return;
    await joinTableChannel(
      tableId: table.tableId,
      userId: table.userId,
      displayName: table.displayName,
      seatIndex: table.seatIndex,
    );
    // We may have missed moves, pauses or even removal while away.
    _tableNeedsResync = true;
    final handTopic = session.handTopic;
    if (handTopic != null) await joinHandChannel(handTopic);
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
