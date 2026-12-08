import 'package:flame_audio/flame_audio.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/storage/preference_keys.dart';
import 'package:street_bridge/core/storage/reactive_preferences.dart';
import 'package:street_bridge/gen/assets.gen.dart';
import 'package:talker_flutter/talker_flutter.dart';

/// Canonical SFX clips preloaded by [AudioService] (`assets/audio/*.wav`).
enum GameSfx {
  cardDeal,
  cardPlay,
  cardDraw,
  turnBell,
  bridgeFanfare,
  invalidMove,
  invitePing,
  matchWin,
  matchLose;

  String get assetPath => switch (this) {
    GameSfx.cardDeal => Assets.audio.cardDeal,
    GameSfx.cardPlay => Assets.audio.cardPlay,
    GameSfx.cardDraw => Assets.audio.cardDraw,
    GameSfx.turnBell => Assets.audio.turnBell,
    GameSfx.bridgeFanfare => Assets.audio.bridgeFanfare,
    GameSfx.invalidMove => Assets.audio.invalidMove,
    GameSfx.invitePing => Assets.audio.invitePing,
    GameSfx.matchWin => Assets.audio.matchWin,
    GameSfx.matchLose => Assets.audio.matchLose,
  };

  /// Relative filename expected by [FlameAudio] (which prepends `assets/audio/`).
  String get flameAudioFile => assetPath.replaceFirst('assets/audio/', '');
}

/// Plays short UI & gameplay SFX gated reactively by `PreferenceKeys.sfxEnabled`.
abstract interface class AudioService {
  Future<void> preloadAll();
  Future<void> play(GameSfx sfx, {double volume = 0.7});
}

/// Production [AudioService] wrapping [FlameAudio].
@LazySingleton(as: AudioService)
final class FlameAudioService implements AudioService {
  FlameAudioService(this._preferences, this._talker);

  final ReactivePreferences _preferences;
  final Talker _talker;
  bool _preloaded = false;

  @override
  Future<void> preloadAll() async {
    if (_preloaded) {
      return;
    }
    try {
      await FlameAudio.audioCache.loadAll(
        GameSfx.values.map((sfx) => sfx.flameAudioFile).toList(),
      );
      _preloaded = true;
    } on Object catch (error) {
      _talker.debug('[AudioService] Preload skipped: $error');
    }
  }

  @override
  Future<void> play(GameSfx sfx, {double volume = 0.7}) async {
    if (!_preferences.get(PreferenceKeys.sfxEnabled)) {
      return;
    }
    try {
      await FlameAudio.play(sfx.flameAudioFile, volume: volume);
    } on Object catch (error) {
      _talker.debug(
        '[AudioService] Play ${sfx.flameAudioFile} skipped: $error',
      );
    }
  }
}
