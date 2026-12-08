import 'package:flutter_test/flutter_test.dart';
import 'package:street_bridge/core/network/realtime_models.dart';

void main() {
  group('unwrapBroadcastPayload', () {
    test(
      'unwraps nested payload from Supabase Realtime broadcast envelope',
      () {
        const wrapped = <String, dynamic>{
          'type': 'broadcast',
          'event': 'invite_received',
          'payload': <String, dynamic>{
            'invite': <String, dynamic>{'invite_id': 'inv-1'},
            'sent_at': '2026-12-08T20:00:00.000Z',
          },
        };

        final unwrapped = unwrapBroadcastPayload(wrapped);

        expect(unwrapped['invite'], <String, dynamic>{'invite_id': 'inv-1'});
        expect(unwrapped['sent_at'], '2026-12-08T20:00:00.000Z');
      },
    );

    test('returns map unchanged when payload is already unwrapped', () {
      const direct = <String, dynamic>{
        'table_id': 'tbl-1',
        'sent_at': '2026-12-08T20:00:00.000Z',
      };

      expect(unwrapBroadcastPayload(direct), direct);
    });
  });
}
