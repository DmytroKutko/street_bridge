import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:street_bridge/core/network/realtime_connection_service.dart';
import 'package:street_bridge/core/network/realtime_token_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:talker_flutter/talker_flutter.dart';

class _MockSupabaseClient extends Mock implements SupabaseClient;

class _MockRealtimeClient extends Mock implements RealtimeClient;

class _MockChannel extends Mock implements RealtimeChannel;

typedef _SubscribeCallback = void Function(
  RealtimeSubscribeStatus status,
  Object? error,
);

/// Token provider answering from a queue; `null` simulates an endpoint
/// failure, an empty queue keeps failing.
final class _ScriptedTokenProvider implements RealtimeTokenProvider {
  _ScriptedTokenProvider(this.answers);

  final List<String?> answers;
  int invalidations = 0;

  @override
  Future<String?> getToken() async =>
      answers.isEmpty ? null : answers.removeAt(0);

  @override
  void invalidate() => invalidations++;
}

/// One channel the service created: its topic and subscribe callback.
final class _Joined {
  _Joined(this.topic, this.channel);

  final String topic;
  final _MockChannel channel;
  _SubscribeCallback? callback;

  void deny() => callback!(
    RealtimeSubscribeStatus.channelError,
    Exception(
      '"Unauthorized: You do not have permissions to read from this '
      'Channel topic: $topic"',
    ),
  );

  void subscribed() => callback!(RealtimeSubscribeStatus.subscribed, null);
}

Future<void> _flush() async {
  for (var i = 0; i < 20; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  late _MockSupabaseClient client;
  late _MockRealtimeClient realtime;
  late List<_Joined> joined;
  late List<String> calls;
  late _ScriptedTokenProvider tokens;
  late SupabaseRealtimeConnectionService service;

  setUpAll(() {
    registerFallbackValue(const RealtimeChannelConfig());
    registerFallbackValue(_MockChannel());
  });

  _MockChannel newChannel(String topic) {
    final channel = _MockChannel();
    final record = _Joined(topic, channel);
    joined.add(record);
    when(() => channel.onPresenceSync(any())).thenReturn(channel);
    when(() => channel.onPresenceJoin(any())).thenReturn(channel);
    when(() => channel.onPresenceLeave(any())).thenReturn(channel);
    when(
      () => channel.onBroadcast(
        event: any(named: 'event'),
        callback: any(named: 'callback'),
      ),
    ).thenReturn(channel);
    when(() => channel.subscribe(any())).thenAnswer((invocation) {
      calls.add('subscribe $topic');
      record.callback =
          invocation.positionalArguments.first as _SubscribeCallback;
      return channel;
    });
    when(() => channel.track(any()))
        .thenAnswer((_) async => ChannelResponse.ok);
    when(channel.untrack).thenAnswer((_) async => ChannelResponse.ok);
    when(channel.presenceState).thenReturn(const []);
    return channel;
  }

  SupabaseRealtimeConnectionService build(List<String?> answers) {
    tokens = _ScriptedTokenProvider(answers);
    return SupabaseRealtimeConnectionService(
      client,
      Talker(settings: TalkerSettings(enabled: false)),
      tokens,
      delay: (_) async {},
    );
  }

  List<_Joined> topics(String topic) =>
      joined.where((j) => j.topic == topic).toList();

  setUp(() {
    client = _MockSupabaseClient();
    realtime = _MockRealtimeClient();
    joined = <_Joined>[];
    calls = <String>[];
    when(() => client.realtime).thenReturn(realtime);
    when(() => realtime.setAuth(any())).thenAnswer((invocation) async {
      calls.add('setAuth ${invocation.positionalArguments.first}');
    });
    when(() => client.channel(any(), opts: any(named: 'opts'))).thenAnswer(
      (invocation) =>
          newChannel(invocation.positionalArguments.first as String),
    );
    when(() => client.removeChannel(any())).thenAnswer((invocation) async {
      final channel = invocation.positionalArguments.first;
      calls.add(
        'remove ${joined.firstWhere((j) => identical(j.channel, channel)).topic}',
      );
      return 'ok';
    });
  });

  Future<void> connect() async {
    await service.connectGlobalSession(
      userId: 'uid-1',
      guestCode: '1234',
      displayName: 'Guest_1234',
    );
    await _flush();
  }

  group('without a realtime token', () {
    test('never joins private channels (no anon-key fallback)', () async {
      final blocked = Completer<void>();
      tokens = _ScriptedTokenProvider(const []);
      service = SupabaseRealtimeConnectionService(
        client,
        Talker(settings: TalkerSettings(enabled: false)),
        tokens,
        delay: (_) => blocked.future,
      );

      await connect();

      verifyNever(() => client.channel(any(), opts: any(named: 'opts')));
      verifyNever(() => realtime.setAuth(any()));
    });

    test('joins only after the retried token arrives and is applied', () async {
      service = build([null, null, 'rt-1']);

      await connect();

      expect(calls, [
        'setAuth rt-1',
        'subscribe presence:players',
        'subscribe user:uid-1',
      ]);
    });
  });

  group('Unauthorized on presence:players / user:', () {
    test('refreshes the token, setAuth, then resubscribes', () async {
      service = build(['rt-1', 'rt-2']);
      await connect();
      calls.clear();
      final invalidationsBefore = tokens.invalidations;

      topics('presence:players').single.deny();
      await _flush();

      expect(tokens.invalidations - invalidationsBefore, 1);
      expect(calls, [
        'remove presence:players',
        'setAuth rt-2',
        'subscribe presence:players',
      ]);
    });

    test('gives up after a bounded number of resubscribes', () async {
      service = build(['rt-1', 'rt-2', 'rt-3', 'rt-4', 'rt-5']);
      await connect();
      final invalidationsBefore = tokens.invalidations;

      for (var i = 0; i < 4; i++) {
        topics('user:uid-1').last.deny();
        await _flush();
      }

      // Initial join + 3 token refreshes; the 4th denial is final.
      expect(topics('user:uid-1'), hasLength(4));
      expect(tokens.invalidations - invalidationsBefore, 3);
    });

    test('a successful resubscribe restores the retry budget', () async {
      service = build(['rt-1', 'rt-2', 'rt-3', 'rt-4', 'rt-5', 'rt-6']);
      await connect();

      for (var i = 0; i < 3; i++) {
        topics('presence:players').last.deny();
        await _flush();
      }
      topics('presence:players').last.subscribed();
      topics('presence:players').last.deny();
      await _flush();

      expect(topics('presence:players'), hasLength(5));
    });
  });

  group('Unauthorized on table:', () {
    late List<String> tableEvents;

    Future<void> joinTable() async {
      tableEvents = <String>[];
      service.watchTableEvents('t-1').listen((e) => tableEvents.add(e.event));
      await service.joinTableChannel(
        tableId: 't-1',
        userId: 'uid-1',
        displayName: 'Guest_1234',
        seatIndex: 1,
      );
      await _flush();
      topics('table:t-1').last.subscribed();
    }

    test('refreshes the token and rejoins before suspecting removal', () async {
      service = build(['rt-1', 'rt-2', 'rt-3']);
      await connect();
      await joinTable();

      topics('table:t-1').last.deny();
      await _flush();
      topics('table:t-1').last.subscribed();
      await _flush();

      expect(topics('table:t-1'), hasLength(2));
      expect(tableEvents, [kTableChannelRejoinedEvent]);
      expect(tableEvents, isNot(contains(kTableChannelAccessDeniedEvent)));
    });

    test(
      'asks the game to resync only once token refreshes are spent',
      () async {
        service = build(List<String?>.generate(12, (i) => 'rt-$i'));
        await connect();
        await joinTable();

        for (var i = 0; i < 3; i++) {
          topics('table:t-1').last.deny();
          await _flush();
          expect(tableEvents, isEmpty);
        }
        topics('table:t-1').last.deny();
        await _flush();

        expect(tableEvents, [kTableChannelAccessDeniedEvent]);
        // Still seated as far as the client knows: a slow retry round follows.
        expect(topics('table:t-1'), hasLength(5));
      },
    );

    test('leaving the table stops the recovery', () async {
      final slowRound = Completer<void>();
      tokens = _ScriptedTokenProvider(List<String?>.generate(8, (i) => 'r$i'));
      service = SupabaseRealtimeConnectionService(
        client,
        Talker(settings: TalkerSettings(enabled: false)),
        tokens,
        delay: (_) => slowRound.future,
      );
      await connect();
      await joinTable();
      for (var i = 0; i < 4; i++) {
        topics('table:t-1').last.deny();
        await _flush();
      }
      final before = topics('table:t-1').length;

      await service.leaveTableChannel();
      slowRound.complete();
      await _flush();

      expect(topics('table:t-1'), hasLength(before));
    });
  });
}
