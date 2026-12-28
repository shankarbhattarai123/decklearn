import 'package:audioplayers/audioplayers.dart';

/// Plays short, offline UI feedback sounds for right and wrong answers.
abstract class SoundEffectsService {
  Future<void> playCorrect();
  Future<void> playWrong();
  Future<void> dispose();
}

/// Production [SoundEffectsService] backed by bundled WAV assets via `audioplayers`.
class AudioPlayersSoundEffectsService implements SoundEffectsService {
  AudioPlayersSoundEffectsService()
      : _correctPlayer = AudioPlayer(playerId: 'decklearn_sfx_correct'),
        _wrongPlayer = AudioPlayer(playerId: 'decklearn_sfx_wrong') {
    _configure(_correctPlayer);
    _configure(_wrongPlayer);
  }

  final AudioPlayer _correctPlayer;
  final AudioPlayer _wrongPlayer;

  static void _configure(AudioPlayer player) {
    try {
      player.setPlayerMode(PlayerMode.lowLatency);
      player.setReleaseMode(ReleaseMode.stop);
    } catch (_) {
      // Ignore on unsupported/test platforms.
    }
  }

  @override
  Future<void> playCorrect() async {
    try {
      await _correctPlayer.stop();
      await _correctPlayer.play(AssetSource('audio/correct.wav'));
    } catch (_) {
      // Ignore audio errors so quiz flow is never interrupted.
    }
  }

  @override
  Future<void> playWrong() async {
    try {
      await _wrongPlayer.stop();
      await _wrongPlayer.play(AssetSource('audio/wrong.wav'));
    } catch (_) {
      // Ignore audio errors so quiz flow is never interrupted.
    }
  }

  @override
  Future<void> dispose() async {
    try {
      await _correctPlayer.dispose();
      await _wrongPlayer.dispose();
    } catch (_) {}
  }
}

/// No-op implementation for widget and unit tests.
class NoopSoundEffectsService implements SoundEffectsService {
  const NoopSoundEffectsService();

  @override
  Future<void> playCorrect() async {}

  @override
  Future<void> playWrong() async {}

  @override
  Future<void> dispose() async {}
}
