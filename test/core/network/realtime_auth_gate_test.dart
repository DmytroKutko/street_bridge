import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:street_bridge/core/network/realtime_auth_gate.dart';
import 'package:street_bridge/core/network/realtime_token_provider.dart';
import 'package:talker_flutter/talker_flutter.dart';

/// Token provider answering from a scripted queue (`null` = endpoint failure).
final class _ScriptedTokenProvider implements RealtimeTokenProvider {
  _ScriptedTokenProvider(this.answers);

  final List<String?> answers;
  int calls = 0;
  int invalidations = 0;

  @override
  Future<String?> getToken() async {
    calls++;
    if (answers.isEmpty) return null;
    return answers.removeAt(0);
  }

  @override
  void invalidate() => invalidations++;
}

void main() {
  late List<Duration> waits;
  late List<String> applied;

  setUp(() {
    waits = <Duration>[];
    applied = <String>[];
  });

  RealtimeAuthGate buildGate(
    RealtimeTokenProvider provider, {
    Future<void> Function(Duration)? delay,
  }) => RealtimeAuthGate(
    provider,
    (token) async => applied.add(token),
    Talker(settings: TalkerSettings(enabled: false)),
    delay:
        delay ??
        (duration) async {
          waits.add(duration);
        },
  );

  test(
    'retries a failing token endpoint with backoff before applying',
    () async {
      final provider = _ScriptedTokenProvider([null, null, null, 'rt-1']);
      final gate = buildGate(provider);

      expect(await gate.authorize(), isTrue);

      expect(provider.calls, 4);
      expect(waits, const [
        Duration(milliseconds: 500),
        Duration(seconds: 1),
        Duration(seconds: 2),
      ]);
      expect(applied, ['rt-1']);
    },
  );

  test('the backoff caps at its last step', () async {
    final provider = _ScriptedTokenProvider([
      ...List<String?>.filled(9, null),
      'rt-1',
    ]);
    final gate = buildGate(provider);

    await gate.authorize();

    expect(waits.last, const Duration(seconds: 30));
    expect(waits.where((d) => d == const Duration(seconds: 30)), hasLength(3));
  });

  test(
    'never applies a token (so never lets a join happen) once cancelled',
    () async {
      final provider = _ScriptedTokenProvider([null, 'rt-late']);
      final release = Completer<void>();
      final gate = buildGate(provider, delay: (_) => release.future);

      final pending = gate.authorize();
      await Future<void>.delayed(Duration.zero);
      gate.cancel();
      release.complete();

      expect(await pending, isFalse);
      expect(applied, isEmpty);
    },
  );

  test('forceRefresh drops the cached token before fetching', () async {
    final provider = _ScriptedTokenProvider(['rt-2']);
    final gate = buildGate(provider);

    expect(await gate.authorize(forceRefresh: true), isTrue);

    expect(provider.invalidations, 1);
    expect(applied, ['rt-2']);
  });

  test('Unauthorized retry budget is bounded per scope and resettable', () {
    final gate = buildGate(_ScriptedTokenProvider(const []));

    expect(
      [for (var i = 0; i < 4; i++) gate.takeUnauthorizedRetry('presence')],
      [1, 2, 3, null],
    );
    expect(gate.takeUnauthorizedRetry('user'), 1);

    gate.resetUnauthorizedRetries('presence');
    expect(gate.takeUnauthorizedRetry('presence'), 1);

    gate.cancel();
    expect(gate.takeUnauthorizedRetry('user'), 1);
  });
}
