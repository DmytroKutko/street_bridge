part of 'supabase_realtime_connection_service.dart';

/// Token-gated channel subscriptions and their `Unauthorized` recovery.
///
/// Every subscribe here runs only after [RealtimeAuthGate.authorize] applied
/// a real Realtime token. An `Unauthorized` reply removes the channel at once
/// (otherwise `realtime_client` rejoins it with the same rejected token every
/// few seconds), refreshes the token and resubscribes a bounded number of
/// times.
extension _RealtimeSubscriptions on SupabaseRealtimeConnectionService {
  Future<void> _joinGlobalChannels() async {
    if (!await _authGate.authorize()) return;
    _subscribePresence();
    _subscribeUser();
  }

  void _subscribePresence() {
    final client = _client;
    final userId = _userId;
    if (client == null || userId == null) return;
    final channel = client.channel(
      'presence:players',
      opts: RealtimeChannelConfig(key: userId, private: true),
    );
    _presenceChannel = channel;
    channel
      ..onPresenceSync((_) => _syncGlobalPresence(channel))
      ..onPresenceJoin((_) => _syncGlobalPresence(channel))
      ..onPresenceLeave((_) => _syncGlobalPresence(channel))
      ..subscribe((status, [error]) {
        _logChannelStatus(
          SupabaseRealtimeConnectionService._presenceScope,
          status,
          error,
        );
        if (!identical(channel, _presenceChannel)) return;
        final connected = status == RealtimeSubscribeStatus.subscribed;
        _setConnected(connected);
        if (connected) {
          _authGate.resetUnauthorizedRetries(
            SupabaseRealtimeConnectionService._presenceScope,
          );
          unawaited(_trackGlobalPresence());
        } else if (_isAccessDenied(error)) {
          unawaited(
            _recoverGlobalChannel(
              SupabaseRealtimeConnectionService._presenceScope,
              channel,
            ),
          );
        }
      });
  }

  void _subscribeUser() {
    final client = _client;
    final userId = _userId;
    if (client == null || userId == null) return;
    final channel = client.channel(
      'user:$userId',
      opts: const RealtimeChannelConfig(private: true),
    );
    _userChannel = channel;
    _bindBroadcastEvents(
      channel,
      SupabaseRealtimeConnectionService._userEvents,
      _userEventsCtrl,
    );
    channel.subscribe((status, [error]) {
      _logChannelStatus(
        SupabaseRealtimeConnectionService._userScope,
        status,
        error,
      );
      if (!identical(channel, _userChannel)) return;
      if (status == RealtimeSubscribeStatus.subscribed) {
        _authGate.resetUnauthorizedRetries(
          SupabaseRealtimeConnectionService._userScope,
        );
      } else if (_isAccessDenied(error)) {
        unawaited(
          _recoverGlobalChannel(
            SupabaseRealtimeConnectionService._userScope,
            channel,
          ),
        );
      }
    });
  }

  /// `Unauthorized` on `presence:players` / `user:`: these topics are always
  /// readable by a signed-in player, so a denial means a missing, expired or
  /// wrong token. Refresh it and resubscribe, at most
  /// [RealtimeAuthGate.maxUnauthorizedRetries] times per session.
  Future<void> _recoverGlobalChannel(
    String scope,
    RealtimeChannel failed,
  ) async {
    final isPresence =
        scope == SupabaseRealtimeConnectionService._presenceScope;
    if (isPresence) {
      _presenceChannel = null;
      _setConnected(false);
    } else {
      _userChannel = null;
    }
    await _removeChannel(failed);
    final attempt = _authGate.takeUnauthorizedRetry(scope);
    if (attempt == null) {
      _talker.error(
        '[Realtime] $scope still Unauthorized after '
        '${_authGate.maxUnauthorizedRetries} token refreshes; '
        'giving up until the next session',
      );
      return;
    }
    _logRefresh(scope, attempt);
    if (!await _authGate.authorize(forceRefresh: true)) return;
    if (isPresence) {
      _subscribePresence();
    } else {
      _subscribeUser();
    }
  }

  Future<void> _subscribeTableWhenAuthorized(int generation) async {
    if (!await _authGate.authorize()) return;
    if (generation != _tableGeneration) return;
    _subscribeTable();
  }

  void _subscribeTable() {
    final client = _client;
    final join = _tableJoin;
    if (client == null || join == null) return;
    final channel = client.channel(
      'table:${join.tableId}',
      opts: RealtimeChannelConfig(key: join.userId, private: true),
    );
    _tableChannel = channel;
    _bindBroadcastEvents(
      channel,
      SupabaseRealtimeConnectionService._tableEvents,
      _tableEventsCtrl,
    );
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
        _logChannelStatus(
          SupabaseRealtimeConnectionService._tableScope,
          status,
          error,
        );
        // Callbacks of a channel we already replaced or left are stale.
        if (!identical(channel, _tableChannel)) return;
        if (status == RealtimeSubscribeStatus.subscribed) {
          _onTableSubscribed(channel, join);
        } else if (_isAccessDenied(error)) {
          unawaited(_recoverTableChannel(channel));
        } else {
          _tableNeedsResync = true;
        }
      });
  }

  void _onTableSubscribed(RealtimeChannel channel, _TableJoin join) {
    _authGate.resetUnauthorizedRetries(
      SupabaseRealtimeConnectionService._tableScope,
    );
    _tableSlowRetries = 0;
    unawaited(
      channel.track(<String, dynamic>{
        'user_id': join.userId,
        'display_name': join.displayName,
        'seat_index': join.seatIndex,
        'joined_at': DateTime.now().toUtc().toIso8601String(),
      }),
    );
    if (_tableNeedsResync) {
      _tableNeedsResync = false;
      _emitSyntheticTableEvent(kTableChannelRejoinedEvent);
    }
  }

  /// `Unauthorized` on `table:` means either a bad token or that the server
  /// vacated our seat. Refresh the token first; only once a full round of
  /// refreshes is still denied ask the game to resync, which treats the
  /// player as removed solely on `FORBIDDEN` (and then drops the channel).
  /// Until then the channel keeps retrying in slow, bounded rounds.
  Future<void> _recoverTableChannel(RealtimeChannel failed) async {
    const scope = SupabaseRealtimeConnectionService._tableScope;
    final generation = _tableGeneration;
    _tableChannel = null;
    // Broadcasts may be missed until the channel is back.
    _tableNeedsResync = true;
    await _removeChannel(failed, untrack: true);
    var attempt = _authGate.takeUnauthorizedRetry(scope);
    if (attempt == null) {
      _emitSyntheticTableEvent(kTableChannelAccessDeniedEvent);
      if (_tableSlowRetries >= maxTableSlowRetries) {
        _talker.error(
          '[Realtime] table still Unauthorized after $_tableSlowRetries slow '
          'retry rounds; giving up until the next join',
        );
        return;
      }
      _tableSlowRetries++;
      _talker.warning(
        '[Realtime] table still Unauthorized; game resyncs, next retry round '
        '$_tableSlowRetries/$maxTableSlowRetries in '
        '${tableSlowRetryDelay.inSeconds} s',
      );
      await _delay(tableSlowRetryDelay);
      if (generation != _tableGeneration) return;
      _authGate.resetUnauthorizedRetries(scope);
      attempt = _authGate.takeUnauthorizedRetry(scope) ?? 1;
    }
    _logRefresh(scope, attempt);
    if (!await _authGate.authorize(forceRefresh: true)) return;
    if (generation != _tableGeneration) return;
    _subscribeTable();
  }

  Future<void> _subscribeHandWhenAuthorized(int generation) async {
    if (!await _authGate.authorize()) return;
    if (generation != _handGeneration) return;
    _subscribeHand();
  }

  void _subscribeHand() {
    final client = _client;
    final topic = _activeHandTopic;
    if (client == null || topic == null) return;
    final channel = client.channel(
      topic,
      opts: const RealtimeChannelConfig(private: true),
    );
    _handChannel = channel;
    _bindBroadcastEvents(channel, const [
      'player_state_synced',
    ], _handEventsCtrl);
    channel.subscribe((status, [error]) {
      _logChannelStatus(
        SupabaseRealtimeConnectionService._handScope,
        status,
        error,
      );
      if (!identical(channel, _handChannel)) return;
      if (status == RealtimeSubscribeStatus.subscribed) {
        _authGate.resetUnauthorizedRetries(
          SupabaseRealtimeConnectionService._handScope,
        );
      } else if (_isAccessDenied(error)) {
        unawaited(_recoverHandChannel(channel));
      }
    });
  }

  /// A hand topic of a finished match is legitimately denied, so after the
  /// bounded token refreshes the hand channel is simply left.
  Future<void> _recoverHandChannel(RealtimeChannel failed) async {
    const scope = SupabaseRealtimeConnectionService._handScope;
    final generation = _handGeneration;
    _handChannel = null;
    await _removeChannel(failed);
    final attempt = _authGate.takeUnauthorizedRetry(scope);
    if (attempt == null) {
      if (generation == _handGeneration) await leaveHandChannel();
      return;
    }
    _logRefresh(scope, attempt);
    if (!await _authGate.authorize(forceRefresh: true)) return;
    if (generation != _handGeneration) return;
    _subscribeHand();
  }

  void _setConnected(bool connected) {
    _isConnected = connected;
    if (!_connectedCtrl.isClosed) _connectedCtrl.add(connected);
  }

  void _logRefresh(String scope, int attempt) => _talker.warning(
    '[Realtime] $scope Unauthorized: refreshing realtime token, '
    'resubscribe $attempt/${_authGate.maxUnauthorizedRetries}',
  );
}
