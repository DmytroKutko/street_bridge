import 'package:flutter_test/flutter_test.dart';
import 'package:street_bridge/core/audio/audio_service.dart';
import 'package:street_bridge/core/storage/preference_keys.dart';
import 'package:street_bridge/core/storage/reactive_preferences.dart';
import 'package:talker_flutter/talker_flutter.dart';

final class _FakePreferences implements ReactivePreferences {
  bool sfxEnabled = true;

  @override
  T get<T>(PreferenceKey<T> key) {
    if (identical(key, PreferenceKeys.sfxEnabled)) return sfxEnabled as T;
    return key.defaultValue;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _FakeVoice implements SfxVoice {
  _FakeVoice(this.file);

  final String file;
  int plays = 0;

  @override
  Future<void> play(double volume) async => plays++;

  @override
  Future<void> dispose() async {}
}

void main() {
  late _FakePreferences preferences;
  late List<_FakeVoice> created;
  late FlameAudioService service;

  setUp(() {
    preferences = _FakePreferences();
    created = [];
    service = FlameAudioService(
      preferences,
      Talker(settings: TalkerSettings(enabled: false)),
      voiceFactory: (file) async {
        final voice = _FakeVoice(file);
        created.add(voice);
        return voice;
      },
    );
  });

  test('reuses a bounded set of voices no matter how many plays', () async {
    for (var i = 0; i < 100; i++) {
      await service.play(GameSfx.cardPlay);
    }

    expect(created, hasLength(FlameAudioService.voicesPerSfx));
    expect(
      created.every((v) => v.file == GameSfx.cardPlay.flameAudioFile),
      isTrue,
    );
    // Round-robin spreads plays so overlapping clips are not cut off.
    expect(created.map((v) => v.plays), everyElement(greaterThanOrEqualTo(33)));
  });

  test('concurrent first plays share one voice set', () async {
    await Future.wait(List.generate(10, (_) => service.play(GameSfx.cardDeal)));

    expect(created, hasLength(FlameAudioService.voicesPerSfx));
  });

  test('does nothing when SFX are disabled', () async {
    preferences.sfxEnabled = false;

    await service.play(GameSfx.turnBell);

    expect(created, isEmpty);
  });

  test(
    'voice setup failure is swallowed and retried on the next play',
    () async {
      var fail = true;
      service = FlameAudioService(
        preferences,
        Talker(settings: TalkerSettings(enabled: false)),
        voiceFactory: (file) async {
          if (fail) throw StateError('no audio device');
          final voice = _FakeVoice(file);
          created.add(voice);
          return voice;
        },
      );

      await expectLater(service.play(GameSfx.invitePing), completes);
      fail = false;
      await service.play(GameSfx.invitePing);

      expect(created, hasLength(FlameAudioService.voicesPerSfx));
      expect(created.first.plays, 1);
    },
  );
}
