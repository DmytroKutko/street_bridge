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

/// One reusable native player bound to a single preloaded SFX clip.
abstract interface class SfxVoice {
  /// Restarts the clip from the beginning at [volume].
  Future<void> play(double volume);

  Future<void> dispose();
}

/// Creates a [SfxVoice] for a clip filename relative to `assets/audio/`.
typedef SfxVoiceFactory = Future<SfxVoice> Function(String file);

/// [SfxVoice] backed by a single long-lived `audioplayers` [AudioPlayer].
final class AudioPlayerSfxVoice implements SfxVoice {
  AudioPlayerSfxVoice._(this._player);

  final AudioPlayer _player;

  static Future<SfxVoice> create(String file) async {
    final player = AudioPlayer()..audioCache = FlameAudio.audioCache;
    await player.setPlayerMode(PlayerMode.lowLatency);
    await player.setAudioContext(
      AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build(),
    );
    // `stop` keeps the native player and its loaded source for reuse.
    await player.setReleaseMode(ReleaseMode.stop);
    await player.setSource(AssetSource(file));
    return AudioPlayerSfxVoice._(player);
  }

  @override
  Future<void> play(double volume) async {
    await _player.stop();
    await _player.setVolume(volume);
    await _player.resume();
  }

  @override
  Future<void> dispose() => _player.dispose();
}

/// Production [AudioService] playing SFX through a fixed pool of voices.
///
/// `FlameAudio.play()` creates a new native player per call and never
/// disposes it, which leaked Java heap on Android until an OOM crash after a
/// match. Each clip instead gets [voicesPerSfx] long-lived voices used
/// round-robin, so the number of native players is bounded for the app's
/// lifetime and overlapping plays of the same clip still work.
@LazySingleton(as: AudioService)
final class FlameAudioService implements AudioService {
  FlameAudioService(
    this._preferences,
    this._talker, {
    @ignoreParam SfxVoiceFactory? voiceFactory,
  }) : _voiceFactory = voiceFactory ?? AudioPlayerSfxVoice.create;

  /// Voices kept per clip; enough for the fastest overlap (card dealing).
  static const int voicesPerSfx = 3;

  final ReactivePreferences _preferences;
  final Talker _talker;
  final SfxVoiceFactory _voiceFactory;
  final Map<GameSfx, Future<List<SfxVoice>>> _voices = {};
  final Map<GameSfx, int> _nextVoice = {};

  @override
  Future<void> preloadAll() async {
    try {
      await FlameAudio.audioCache.loadAll(
        GameSfx.values.map((sfx) => sfx.flameAudioFile).toList(),
      );
    } on Object catch (error) {
      _talker.debug('[AudioService] Preload skipped: $error');
    }
    await Future.wait(GameSfx.values.map(_safeVoicesFor));
  }

  @override
  Future<void> play(GameSfx sfx, {double volume = 0.7}) async {
    if (!_preferences.get(PreferenceKeys.sfxEnabled)) {
      return;
    }
    try {
      final voices = await _voicesFor(sfx);
      final index = _nextVoice[sfx] ?? 0;
      _nextVoice[sfx] = (index + 1) % voices.length;
      await voices[index].play(volume);
    } on Object catch (error) {
      _talker.debug(
        '[AudioService] Play ${sfx.flameAudioFile} skipped: $error',
      );
    }
  }

  // Memoized so concurrent first plays of a clip share one set of voices.
  Future<List<SfxVoice>> _voicesFor(GameSfx sfx) =>
      _voices[sfx] ??= _createVoices(sfx);

  Future<List<SfxVoice>> _createVoices(GameSfx sfx) async {
    try {
      return await Future.wait(
        List.generate(voicesPerSfx, (_) => _voiceFactory(sfx.flameAudioFile)),
      );
    } on Object {
      _voices.remove(sfx)?.ignore(); // Let a later play retry the setup.
      rethrow;
    }
  }

  Future<void> _safeVoicesFor(GameSfx sfx) async {
    try {
      await _voicesFor(sfx);
    } on Object catch (error) {
      _talker.debug('[AudioService] Voice setup ${sfx.name} skipped: $error');
    }
  }
}
