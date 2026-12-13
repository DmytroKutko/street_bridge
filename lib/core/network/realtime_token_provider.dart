import 'dart:async';

import 'package:street_bridge/core/network/supabase_edge_client.dart';
import 'package:talker_flutter/talker_flutter.dart';

/// Supplies the JWT the Supabase Realtime socket uses for private channels.
///
/// Firebase ID tokens cannot authorize Realtime RLS (no `role` claim, and a
/// local Realtime container cannot verify them), so the client exchanges its
/// Firebase identity for a short-lived Supabase-signed token via
/// `POST /profiles/realtime-token`. Tokens are cached and renewed once they
/// are within `renewBefore` of expiry; concurrent callers share one request.
abstract interface class RealtimeTokenProvider {
  /// Returns a valid Realtime token, or `null` when none can be obtained.
  ///
  /// `null` must never reach a private channel join: `realtime_client` would
  /// fall back to the anon apikey and RLS would answer `Unauthorized`. Joins
  /// therefore go through `RealtimeAuthGate`, which retries with backoff.
  Future<String?> getToken();

  /// Drops the cached token (e.g. after sign-out).
  void invalidate();
}

final class EdgeRealtimeTokenProvider implements RealtimeTokenProvider {
  EdgeRealtimeTokenProvider(
    this._edgeClient,
    this._talker, {
    this.renewBefore = const Duration(minutes: 10),
    DateTime Function()? now,
  }) : _now = now ?? (() => _edgeClient.estimatedServerNow);

  final SupabaseEdgeClient _edgeClient;
  final Talker _talker;
  final DateTime Function() _now;

  /// Safety margin before `expires_at` at which a new token is fetched.
  final Duration renewBefore;

  String? _token;
  DateTime? _expiresAt;
  Future<String?>? _inFlight;

  /// Bumped on [invalidate] so a request started for a previous identity
  /// can never repopulate the cache afterwards.
  int _generation = 0;

  @override
  Future<String?> getToken() {
    final token = _token;
    final expiresAt = _expiresAt;
    if (token != null &&
        expiresAt != null &&
        _now().toUtc().isBefore(expiresAt.subtract(renewBefore))) {
      return Future.value(token);
    }
    return _inFlight ??= _fetch().whenComplete(() => _inFlight = null);
  }

  @override
  void invalidate() {
    _generation++;
    _token = null;
    _expiresAt = null;
    _inFlight = null;
  }

  Future<String?> _fetch() async {
    final generation = _generation;
    try {
      final response = await _edgeClient.post('/profiles/realtime-token');
      final token = response.data['token'];
      final expiresAt = DateTime.tryParse(
        response.data['expires_at'] as String? ?? '',
      );
      if (token is! String || token.isEmpty || expiresAt == null) {
        _talker.warning('[Realtime] malformed realtime-token response');
        return null;
      }
      if (generation != _generation) return null;
      _token = token;
      _expiresAt = expiresAt.toUtc();
      return token;
    } on Object catch (error) {
      _talker.warning('[Realtime] realtime-token request failed: $error');
      // A still-valid cached token beats none; an expired one is useless.
      final expiresAt = _expiresAt;
      final cachedIsValid =
          expiresAt != null && _now().toUtc().isBefore(expiresAt);
      return generation == _generation && cachedIsValid ? _token : null;
    }
  }
}
