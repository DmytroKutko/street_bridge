import 'package:flutter_test/flutter_test.dart';
import 'package:street_bridge/features/lobby/data/dtos/lobby_dtos.dart';

Map<String, dynamic> _seatJson({
  required int seatIndex,
  required String userId,
  bool? isBot,
}) => <String, dynamic>{
  'seat_index': seatIndex,
  'user_id': userId,
  'display_name': userId.startsWith('bot:') ? 'Bot_1234' : 'Guest_8401',
  'is_host': seatIndex == 0,
  'table_losses': 0,
  'is_connected': true,
  'joined_at': '2026-12-08T18:00:00.000Z',
  'is_bot': ?isBot,
};

void main() {
  group('SeatedPlayerDto is_bot', () {
    test('should default isBot to false when the server omits is_bot', () {
      final seat = SeatedPlayerDto.fromJson(
        _seatJson(seatIndex: 0, userId: 'host-uid'),
      ).toEntity();

      expect(seat.isBot, isFalse);
    });

    test('should parse a bot seat with its synthetic bot: id', () {
      final lobby = TableLobbyDto.fromJson(<String, dynamic>{
        'table_id': 'table-1',
        'host_user_id': 'host-uid',
        'status': 'waiting',
        'max_players': 4,
        'players': [
          _seatJson(seatIndex: 0, userId: 'host-uid', isBot: false),
          _seatJson(seatIndex: 1, userId: 'bot:1234', isBot: true),
        ],
        'pending_invites': const <Map<String, dynamic>>[],
        'active_match_id': null,
        'updated_at': '2026-12-08T18:02:00.000Z',
      }).toEntity();

      final bot = lobby.players[1];
      expect(bot.isBot, isTrue);
      expect(bot.userId, 'bot:1234');
      expect(bot.displayName, 'Bot_1234');
      expect(lobby.players.first.isBot, isFalse);
      expect(lobby.openInviteSlotCount, 2);
    });

    test('should round-trip is_bot through fromEntity/toJson', () {
      final entity = SeatedPlayerDto.fromJson(
        _seatJson(seatIndex: 1, userId: 'bot:1234', isBot: true),
      ).toEntity();

      final json = SeatedPlayerDto.fromEntity(entity).toJson();

      expect(json['is_bot'], isTrue);
      expect(SeatedPlayerDto.fromJson(json).toEntity(), entity);
    });
  });
}
