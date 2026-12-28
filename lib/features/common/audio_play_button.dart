import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/services/tts_service.dart';

/// Audio pronunciation button with live Play / Pause / Resume state.
class AudioPlayButton extends ConsumerWidget {
  const AudioPlayButton({
    super.key,
    required this.text,
    this.locale = 'de-DE',
    this.rate,
    this.color,
    this.filledTonal = false,
    this.outlined = false,
  });

  final String text;
  final String? locale;
  final double? rate;
  final Color? color;
  final bool filledTonal;
  final bool outlined;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tts = ref.watch(ttsServiceProvider);
    final effectiveRate =
        rate ?? ref.watch(appSettingsProvider).value?.ttsRate ?? 1.0;

    return ValueListenableBuilder<AudioPlaybackState>(
      valueListenable: tts.playbackState,
      builder: (context, playback, _) {
        final isPlaying = playback.isPlayingText(text);
        final isPaused = playback.isPausedText(text);
        final icon = isPlaying
            ? Icons.pause_circle_filled_rounded
            : isPaused
                ? Icons.play_circle_filled_rounded
                : Icons.volume_up_rounded;
        final tooltip = isPlaying
            ? 'Pause'
            : isPaused
                ? 'Resume'
                : 'Listen';

        void onPressed() {
          tts.toggleSpeak(text, locale: locale, rate: effectiveRate);
        }

        if (filledTonal) {
          return IconButton.filledTonal(
            tooltip: tooltip,
            onPressed: onPressed,
            icon: Icon(icon, color: color),
          );
        }
        if (outlined) {
          return IconButton.outlined(
            tooltip: tooltip,
            onPressed: onPressed,
            icon: Icon(icon, color: color),
          );
        }
        return IconButton(
          tooltip: tooltip,
          onPressed: onPressed,
          icon: Icon(icon, color: color ?? Theme.of(context).colorScheme.primary),
        );
      },
    );
  }
}
