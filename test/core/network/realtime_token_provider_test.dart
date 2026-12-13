import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:street_bridge/core/error/exceptions.dart';
import 'package:street_bridge/core/network/realtime_token_provider.dart';
import 'package:street_bridge/core/network/supabase_edge_client.dart';
import 'package:talker_flutter/talker_flutter.dart';

class _MockSupabaseEdgeClient extends Mock implements SupabaseEdgeClient;

EdgeResponse _tokenResponse(String token, String expiresAt) => EdgeResponse(
  serverTime: DateTime.utc(2026, 12, 12, 10),
  data: <String, dynamic>{'token': token, 'expires_at': expiresAt},
);

void main() {
  late _MockSupabaseEdgeClient edgeClient;
  late DateTime now;
  late EdgeRealtimeTokenProvider provider;

  setUp(() {
    edgeClient = _MockSupabaseEdgeClient();
    now = DateTime.utc(2026, 12, 12, 10);
    provider = EdgeRealtimeTokenProvider(
      edgeClient,
      Talker(settings: TalkerSettings(enabled: false)),
      now: () => now,
    );
  });

  test('caches the token until it is within the renewal window', () async {
    when(() => edgeClient.post('/profiles/realtime-token')).thenAnswer(
      (_) async => _tokenResponse('token-1', '2026-12-12T11:00:00.000Z'),
    );

    expect(await provider.getToken(), 'token-1');
    now = DateTime.utc(2026, 12, 12, 10, 49);
    expect(await provider.getToken(), 'token-1');
    verify(() => edgeClient.post('/profiles/realtime-token')).called(1);

    when(() => edgeClient.post('/profiles/realtime-token')).thenAnswer(
      (_) async => _tokenResponse('token-2', '2026-12-12T12:00:00.000Z'),
    );
    now = DateTime.utc(2026, 12, 12, 10, 51);
    expect(await provider.getToken(), 'token-2');
  });

  test('concurrent callers share a single in-flight request', () async {
    final completer = Completer<EdgeResponse>();
    when(() => edgeClient.post('/profiles/realtime-token'))
        .thenAnswer((_) => completer.future);

    final first = provider.getToken();
    final second = provider.getToken();
    completer.complete(_tokenResponse('token-1', '2026-12-12T11:00:00.000Z'));

    expect(await first, 'token-1');
    expect(await second, 'token-1');
    verify(() => edgeClient.post('/profiles/realtime-token')).called(1);
  });

  test(
    'returns null on failure or malformed payload without throwing',
    () async {
      when(() => edgeClient.post('/profiles/realtime-token'))
          .thenThrow(const NetworkException('offline'));
      expect(await provider.getToken(), isNull);

      when(() => edgeClient.post('/profiles/realtime-token')).thenAnswer(
        (_) async => EdgeResponse(
          serverTime: DateTime.utc(2026, 12, 12, 10),
          data: const <String, dynamic>{'token': ''},
        ),
      );
      expect(await provider.getToken(), isNull);
    },
  );

  test(
    'invalidate drops the cache and discards an in-flight response',
    () async {
      final completer = Completer<EdgeResponse>();
      when(() => edgeClient.post('/profiles/realtime-token'))
          .thenAnswer((_) => completer.future);

      final stale = provider.getToken();
      provider.invalidate();
      completer.complete(
        _tokenResponse('old-user-token', '2026-12-12T11:00:00.000Z'),
      );
      expect(await stale, isNull);

      when(() => edgeClient.post('/profiles/realtime-token')).thenAnswer(
        (_) async =>
            _tokenResponse('new-user-token', '2026-12-12T11:00:00.000Z'),
      );
      expect(await provider.getToken(), 'new-user-token');
    },
  );

  test(
    'a failed renewal falls back to the cached token only while it is valid',
    () async {
      when(() => edgeClient.post('/profiles/realtime-token')).thenAnswer(
        (_) async => _tokenResponse('token-1', '2026-12-12T11:00:00.000Z'),
      );
      expect(await provider.getToken(), 'token-1');

      when(() => edgeClient.post('/profiles/realtime-token'))
          .thenThrow(const NetworkException('offline'));
      // Inside the renewal window but not expired: still usable.
      now = DateTime.utc(2026, 12, 12, 10, 55);
      expect(await provider.getToken(), 'token-1');

      // Expired: `null`, never a dead token that RLS would refuse.
      now = DateTime.utc(2026, 12, 12, 11, 1);
      expect(await provider.getToken(), isNull);
    },
  );
}
