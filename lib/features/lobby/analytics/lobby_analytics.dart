import 'dart:async';

import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/analytics/analytics_service.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';

/// Table, invitation and bot seat events, logged by the client that acted.
@lazySingleton
final class LobbyAnalytics {
  LobbyAnalytics(this._analytics);

  final AnalyticsService _analytics;

  void tableCreated() => unawaited(_analytics.logEvent('table_created'));

  void tableJoined() => unawaited(_analytics.logEvent('table_joined'));

  void inviteSent() => unawaited(_analytics.logEvent('invite_sent'));

  void inviteAnswered(InviteResponseAction action) => unawaited(
    _analytics.logEvent(
      'invite_answered',
      parameters: {
        'answer': switch (action) {
          InviteResponseAction.accept => 'accepted',
          InviteResponseAction.decline => 'declined',
        },
      },
    ),
  );

  void botAdded({required int botCount}) => unawaited(
    _analytics.logEvent('bot_added', parameters: {'bot_count': botCount}),
  );
}
