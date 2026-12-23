import 'package:flutter_test/flutter_test.dart';
import 'package:street_bridge/core/localization/app_language.dart';
import 'package:street_bridge/features/auth/analytics/auth_analytics.dart';
import 'package:street_bridge/features/auth/domain/entities/account_info.dart';
import 'package:street_bridge/features/game/analytics/game_analytics.dart';
import 'package:street_bridge/features/lobby/analytics/lobby_analytics.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';
import 'package:street_bridge/features/settings/analytics/settings_analytics.dart';

import '../helpers/recording_analytics_service.dart';

/// The complete event catalogue of `docs/analytics.md`.
void main() {
  late RecordingAnalyticsService analytics;

  setUp(() => analytics = RecordingAnalyticsService());

  test('auth events carry only the method', () {
    AuthAnalytics(analytics)
      ..guestSessionStarted(userId: 'uid-secret')
      ..signedUp(AccountSignInMethod.password)
      ..loggedIn(AccountSignInMethod.google);

    expect(analytics.events, [
      _event('guest_session_started'),
      _event('sign_up', {'method': 'password'}),
      _event('login', {'method': 'google'}),
    ]);
  });

  test('a guest session is logged once per guest', () {
    AuthAnalytics(analytics)
      ..guestSessionStarted(userId: 'uid-1')
      ..guestSessionStarted(userId: 'uid-1')
      ..guestSessionStarted(userId: 'uid-2');

    expect(analytics.names, List.filled(2, 'guest_session_started'));
  });

  test('lobby events', () {
    LobbyAnalytics(analytics)
      ..tableCreated()
      ..tableJoined()
      ..inviteSent()
      ..inviteAnswered(InviteResponseAction.accept)
      ..inviteAnswered(InviteResponseAction.decline)
      ..botAdded(botCount: 2);

    expect(analytics.events, [
      _event('table_created'),
      _event('table_joined'),
      _event('invite_sent'),
      _event('invite_answered', {'answer': 'accepted'}),
      _event('invite_answered', {'answer': 'declined'}),
      _event('bot_added', {'bot_count': 2}),
    ]);
  });

  test('language change', () {
    SettingsAnalytics(analytics).languageChanged(AppLanguage.uk);

    expect(analytics.events, [
      _event('language_changed', {'app_language': 'uk'}),
    ]);
  });

  test('match events are sent once per match and without its ID', () {
    final game = GameAnalytics(analytics);
    void start(String id) =>
        game.matchStarted(matchId: id, playerCount: 3, botCount: 1);
    void finish(String id) => game.matchFinished(
      matchId: id,
      playerCount: 3,
      botCount: 1,
      roundCount: 5,
      isLoser: true,
    );
    void abort(String id) =>
        game.matchAborted(matchId: id, reason: MatchAbortReason.playerLeft);

    start('match-1');
    start('match-1');
    finish('match-1');
    finish('match-1');
    abort('match-1');
    start('match-2');
    abort('match-2');
    abort('match-2');

    const started = {'player_count': 3, 'bot_count': 1};
    expect(analytics.events, [
      _event('match_started', started),
      _event('match_finished', {
        ...started,
        'round_count': 5,
        'result': 'lost',
      }),
      _event('match_started', started),
      _event('match_aborted', {'reason': 'player_left'}),
    ]);
  });

  test('unknown abort reasons are never passed through', () {
    expect(
      MatchAbortReason.fromWire('host_closed'),
      MatchAbortReason.hostClosed,
    );
    expect(MatchAbortReason.fromWire('Guest_1234'), MatchAbortReason.other);
    expect(MatchAbortReason.fromWire(null), MatchAbortReason.other);
  });
}

Matcher _event(String name, [Map<String, Object> parameters = const {}]) =>
    predicate<({String name, Map<String, Object> parameters})>(
      (event) =>
          event.name == name &&
          equals(parameters).matches(event.parameters, <Object?, Object?>{}),
      '$name $parameters',
    );
