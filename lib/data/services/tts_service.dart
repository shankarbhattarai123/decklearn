import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'audio_pack_manager.dart';

/// Deterministic 16-hex-char audio filename key matching our offline
/// Piper German neural audio generator (`generate_german_audio.py`).
abstract final class GermanAudioKey {
  static int _fnv1a32(List<int> bytes, int seed) {
    var h = seed;
    for (final b in bytes) {
      h ^= b;
      h = (h * 0x01000193) & 0xFFFFFFFF;
    }
    return h;
  }

  static String forText(String text) {
    final bytes = utf8.encode(text.trim());
    final h1 = _fnv1a32(bytes, 0x811C9DC5);
    final h2 = _fnv1a32(bytes, 0x9E3779B9);
    return '${h1.toRadixString(16).padLeft(8, '0')}'
        '${h2.toRadixString(16).padLeft(8, '0')}';
  }

  static final _grammarTagRe = RegExp(
    r'\s*\((?:Akk\.?|Dat\.?|Nom\.?|Gen\.?|pl\.?|sg\.?|informal|formal|m|f|n|m\.|f\.|n\.|inf\.?|lit\.?[^)]*)\)',
    caseSensitive: false,
  );
  static final _plusCaseRe = RegExp(
    r'\s*\+\s*(?:Akk\.?|Dat\.?|Gen\.?|Nom\.?)',
    caseSensitive: false,
  );

  /// Cleans grammar annotations and slashes for natural German TTS fallback.
  static String cleanForSpeech(String text) {
    var s = text.trim();
    s = s.replaceAll(_grammarTagRe, '');
    s = s.replaceAll(_plusCaseRe, '');
    s = s.replaceAll(RegExp(r'\s*/\s*'), ', ');
    s = s.replaceAll('...', ', ').replaceAll('…', ', ');
    return s.replaceAll(RegExp(r'\s+'), ' ').trim();
  }
}

/// Live playback state exposed by [TtsService] so audio buttons can show
/// Play / Pause / Resume indicators.
class AudioPlaybackState {
  const AudioPlaybackState({
    this.activeText,
    this.isPlaying = false,
    this.isPaused = false,
  });

  static const idle = AudioPlaybackState();

  final String? activeText;
  final bool isPlaying;
  final bool isPaused;

  bool isPlayingText(String text) => isPlaying && activeText == text.trim();
  bool isPausedText(String text) => isPaused && activeText == text.trim();
}

abstract class TtsService {
  ValueListenable<AudioPlaybackState> get playbackState;

  /// Plays [text] from the beginning at playback speed [rate] (`1.0` = normal,
  /// `0.75` = slow, `1.25` = fast).
  Future<void> speak(String text, {String? locale, double rate = 1.0});

  /// Toggles playback for [text]: pauses if currently playing [text], resumes
  /// if currently paused on [text], or starts playing [text] otherwise.
  Future<void> toggleSpeak(String text, {String? locale, double rate = 1.0});

  Future<void> pause();
  Future<void> resume();
  Future<void> stop();
  Future<void> reloadPack();
}

/// Offline-first German voice service:
/// 1. Plays bundled Piper Neural German (de_DE-thorsten-high) `.m4a` audio
///    via `audioplayers` with true 1.0x normal speed, 0.5x–1.5x speed control,
///    and instant Pause / Resume.
/// 2. Automatically falls back to upgraded device `FlutterTts` (explicitly
///    selecting a native `de-DE` voice + cleaning grammar tags) for any text
///    not in the bundled pack.
class HybridGermanAudioService implements TtsService {
  HybridGermanAudioService({
    AudioPlayer? player,
    FlutterTts? fallbackTts,
  })  : _player = player ?? AudioPlayer(playerId: 'decklearn_german_voice'),
        _tts = fallbackTts ?? FlutterTts() {
    _completeSub = _player.onPlayerComplete.listen((_) {
      _state.value = AudioPlaybackState.idle;
    });
    _tts.setCompletionHandler(() {
      if (!_usingBundledAudio) {
        _state.value = AudioPlaybackState.idle;
      }
    });
  }

  final AudioPlayer _player;
  final FlutterTts _tts;
  final ValueNotifier<AudioPlaybackState> _state =
      ValueNotifier<AudioPlaybackState>(AudioPlaybackState.idle);
  StreamSubscription<void>? _completeSub;
  final Map<String, RandomAccessFile> _openPackFiles = {};
  final Map<String, (String packId, int offset, int length)> _combinedIndex = {};
  bool _packsLoaded = false;
  bool _ttsVoiceConfigured = false;
  bool _usingBundledAudio = false;

  @override
  ValueListenable<AudioPlaybackState> get playbackState => _state;

  Future<void> _ensurePacksLoaded() async {
    if (_packsLoaded) return;
    _packsLoaded = true;
    try {
      final supportDir = await getApplicationSupportDirectory();
      for (final spec in AudioPackSpec.allPacks) {
        final localPack = File(p.join(supportDir.path, spec.localBinName));
        final localIdx = File(p.join(supportDir.path, spec.localIndexName));
        if (!localPack.existsSync() || !localIdx.existsSync()) continue;
        try {
          final rawIdx = await localIdx.readAsString();
          final decoded = jsonDecode(rawIdx) as Map<String, dynamic>;
          final raf = await localPack.open(mode: FileMode.read);
          _openPackFiles[spec.id] = raf;
          for (final entry in decoded.entries) {
            final pair = entry.value as List<dynamic>;
            _combinedIndex[entry.key] = (
              spec.id,
              pair[0] as int,
              pair[1] as int,
            );
          }
        } catch (_) {
          // Skip corrupt pack; fallback TTS will handle it cleanly.
        }
      }
    } catch (_) {}
  }

  @override
  Future<void> reloadPack() async {
    await stop();
    for (final raf in _openPackFiles.values) {
      try {
        await raf.close();
      } catch (_) {}
    }
    _openPackFiles.clear();
    _combinedIndex.clear();
    _packsLoaded = false;
  }

  Future<Uint8List?> _readClipBytes(String key) async {
    await _ensurePacksLoaded();
    final entry = _combinedIndex[key];
    if (entry == null) return null;
    final (packId, offset, length) = entry;
    final file = _openPackFiles[packId];
    if (file == null) return null;
    try {
      await file.setPosition(offset);
      return await file.read(length);
    } catch (_) {
      return null;
    }
  }

  Future<void> _configureFallbackVoice(String locale) async {
    if (_ttsVoiceConfigured) return;
    _ttsVoiceConfigured = true;
    try {
      await _tts.setLanguage(locale);
      final voices = await _tts.getVoices;
      if (voices is List) {
        Map<String, String>? best;
        for (final v in voices) {
          if (v is! Map) continue;
          final vLocale = (v['locale']?.toString() ?? '').toLowerCase();
          final vName = (v['name']?.toString() ?? '').toLowerCase();
          if (!vLocale.startsWith('de')) continue;
          final candidate = {
            'name': v['name'].toString(),
            'locale': v['locale'].toString(),
          };
          if (vLocale == 'de-de' &&
              (vName.contains('network') ||
                  vName.contains('neural') ||
                  vName.contains('enhanced') ||
                  vName.contains('siri') ||
                  vName.contains('anna') ||
                  vName.contains('helena'))) {
            best = candidate;
            break;
          }
          best ??= candidate;
        }
        if (best != null) {
          await _tts.setVoice(best);
        }
      }
    } catch (_) {
      // Fall back to default setLanguage.
    }
  }

  @override
  Future<void> toggleSpeak(
    String text, {
    String? locale,
    double rate = 1.0,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    if (_state.value.isPlayingText(trimmed)) {
      await pause();
      return;
    }
    if (_state.value.isPausedText(trimmed)) {
      await resume();
      return;
    }
    await speak(trimmed, locale: locale, rate: rate);
  }

  @override
  Future<void> speak(String text, {String? locale, double rate = 1.0}) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    await stop();
    final safeRate = rate.clamp(0.5, 1.5);

    // 1. Try bundled Piper Neural German audio clip first (100% accurate).
    final key = GermanAudioKey.forText(trimmed);
    final clipBytes = await _readClipBytes(key);
    if (clipBytes != null && clipBytes.isNotEmpty) {
      try {
        _usingBundledAudio = true;
        _state.value = AudioPlaybackState(
          activeText: trimmed,
          isPlaying: true,
          isPaused: false,
        );
        await _player.setReleaseMode(ReleaseMode.stop);
        await _player.setPlaybackRate(safeRate);
        await _player.play(BytesSource(clipBytes, mimeType: 'audio/mp4'));
        return;
      } catch (_) {
        _usingBundledAudio = false;
      }
    }

    // 2. Fallback to upgraded device TTS with cleaned text + native de-DE voice.
    _usingBundledAudio = false;
    final spoken = GermanAudioKey.cleanForSpeech(trimmed);
    if (spoken.isEmpty) return;

    final lang = (locale != null && locale.isNotEmpty) ? locale : 'de-DE';
    await _configureFallbackVoice(lang);
    try {
      await _tts.setLanguage(lang);
      await _tts.setPitch(1.0);
      // Map human speed (1.0x = normal) to flutter_tts scale (0.5 = normal).
      await _tts.setSpeechRate((safeRate * 0.5).clamp(0.25, 0.75));
      _state.value = AudioPlaybackState(
        activeText: trimmed,
        isPlaying: true,
        isPaused: false,
      );
      await _tts.speak(spoken);
    } catch (_) {
      _state.value = AudioPlaybackState.idle;
    }
  }

  @override
  Future<void> pause() async {
    if (!_state.value.isPlaying) return;
    if (_usingBundledAudio) {
      try {
        await _player.pause();
        _state.value = AudioPlaybackState(
          activeText: _state.value.activeText,
          isPlaying: false,
          isPaused: true,
        );
      } catch (_) {
        await stop();
      }
    } else {
      await stop();
    }
  }

  @override
  Future<void> resume() async {
    if (!_state.value.isPaused) return;
    if (_usingBundledAudio) {
      try {
        await _player.resume();
        _state.value = AudioPlaybackState(
          activeText: _state.value.activeText,
          isPlaying: true,
          isPaused: false,
        );
      } catch (_) {
        _state.value = AudioPlaybackState.idle;
      }
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _player.stop();
    } catch (_) {}
    try {
      await _tts.stop();
    } catch (_) {}
    _usingBundledAudio = false;
    _state.value = AudioPlaybackState.idle;
  }

  Future<void> dispose() async {
    await stop();
    await _completeSub?.cancel();
    for (final raf in _openPackFiles.values) {
      try {
        await raf.close();
      } catch (_) {}
    }
    _openPackFiles.clear();
    try {
      await _player.dispose();
    } catch (_) {}
    _state.dispose();
  }
}

/// No-op implementation for tests.
class NoopTtsService implements TtsService {
  NoopTtsService();

  final ValueNotifier<AudioPlaybackState> _state =
      ValueNotifier<AudioPlaybackState>(AudioPlaybackState.idle);

  @override
  ValueListenable<AudioPlaybackState> get playbackState => _state;

  @override
  Future<void> speak(String text, {String? locale, double rate = 1.0}) async {}

  @override
  Future<void> toggleSpeak(
    String text, {
    String? locale,
    double rate = 1.0,
  }) async {}

  @override
  Future<void> pause() async {}

  @override
  Future<void> resume() async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> reloadPack() async {}
}
