import 'package:flutter_test/flutter_test.dart';
import 'package:street_bridge/features/game/data/dtos/game_dtos.dart';

Map<String, dynamic> _playerViewJson({required int version}) =>
    <String, dynamic>{
      'match_id': 'match-1',
      'table_id': 'table-1',
      'state_version': version,
      'match_status': 'in_progress',
      'hand_channel_topic': 'hand:match-1:secret',
      'pause_state': null,
      'view': <String, dynamic>{
        'table_id': 'table-1',
        'host_user_id': 'uid-host',
        'status': 'playing',
        'viewer_seat_index': 0,
        'match_number': 1,
        'match_status': 'in_progress',
        'round_number': 1,
        'hand': const <Map<String, dynamic>>[],
        'players': [
          <String, dynamic>{
            'seat_index': 0,
            'user_id': 'uid-host',
            'display_name': 'Guest_8401',
            'card_count': 5,
          },
          <String, dynamic>{
            'seat_index': 1,
            'user_id': 'bot:1234',
            'display_name': 'Bot_1234',
            'card_count': 4,
            'is_bot': true,
          },
        ],
        'draw_deck_count': 10,
        'top_discard_card': null,
        'active_suit': null,
        'top_rank': null,
        'consecutive_same_rank_count': 0,
        'match_scores': <String, dynamic>{'0': 0, '1': 0},
        'table_losses': <String, dynamic>{'0': 0, '1': 0},
        'active_seat_index': 1,
        'has_drawn_this_turn': false,
        'uncovered_six_pending': false,
        'winner_seat_index': null,
        'loser_seat_indices': const <int>[],
      },
    };

void main() {
  group('bot wire fields', () {
    test('should parse is_bot on seats and default it to false', () {
      final view = parseMultiplayerPlayerView(_playerViewJson(version: 4));

      expect(view.view.players[0].isBot, isFalse);
      expect(view.view.players[1].isBot, isTrue);
      expect(view.seatByIndex(1)?.userId, 'bot:1234');
    });

    test('should parse an advanced bot-move reply', () {
      final reply = parseBotMoveResult(<String, dynamic>{
        'match_id': 'match-1',
        'state_version': 5,
        'advanced': true,
        'events': const <Map<String, dynamic>>[],
        'player_view': _playerViewJson(version: 5),
      });

      expect(reply.matchId, 'match-1');
      expect(reply.stateVersion, 5);
      expect(reply.advanced, isTrue);
      expect(reply.events, isEmpty);
      expect(reply.playerView.stateVersion, 5);
    });

    test('should treat a missing advanced flag as not advanced', () {
      final reply = parseBotMoveResult(<String, dynamic>{
        'match_id': 'match-1',
        'state_version': 4,
        'player_view': _playerViewJson(version: 4),
      });

      expect(reply.advanced, isFalse);
      expect(reply.events, isEmpty);
    });
  });
}
