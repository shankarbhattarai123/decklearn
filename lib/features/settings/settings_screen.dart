import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/services/audio_pack_manager.dart';
import '../../domain/models/models.dart';
import '../common/level_switcher.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(appSettingsProvider);
    final settings = settingsAsync.value ?? const AppSettings();
    final activeDeck = ref.watch(activeDeckProvider).value;

    Future<void> save(AppSettings updated) async {
      await ref.read(settingsRepositoryProvider).saveSettings(updated);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 108),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'German Level',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Applies across Home, Course, Grammar, Plan, Quizzes & Games.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 12),
                  const LevelSwitcher(),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Appearance',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'system', label: Text('System')),
                        ButtonSegment(value: 'light', label: Text('Light')),
                        ButtonSegment(value: 'dark', label: Text('Dark')),
                      ],
                      selected: {settings.darkMode},
                      onSelectionChanged: (selection) async {
                        final mode = selection.first;
                        await save(settings.copyWith(darkMode: mode));
                        ref.read(themeModeProvider.notifier).setThemeMode(
                              switch (mode) {
                                'light' => ThemeMode.light,
                                'dark' => ThemeMode.dark,
                                _ => ThemeMode.system,
                              },
                            );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Auto-play audio'),
                  subtitle: const Text('Speak word automatically when studying'),
                  value: settings.autoPlayAudio,
                  onChanged: (v) => save(settings.copyWith(autoPlayAudio: v)),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Voice Speed · ${settings.ttsRate.clamp(0.5, 1.25).toStringAsFixed(2)}x',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ),
                          ValueListenableBuilder(
                            valueListenable:
                                ref.watch(ttsServiceProvider).playbackState,
                            builder: (context, playback, _) {
                              const sampleText =
                                  'Guten Tag! Wie geht es Ihnen heute?';
                              final isPlaying =
                                  playback.isPlayingText(sampleText);
                              final isPaused =
                                  playback.isPausedText(sampleText);
                              return TextButton.icon(
                                onPressed: () {
                                  final locale =
                                      activeDeck?.schema.ttsLocale ?? 'de-DE';
                                  ref.read(ttsServiceProvider).toggleSpeak(
                                        sampleText,
                                        locale: locale,
                                        rate: settings.ttsRate.clamp(0.5, 1.25),
                                      );
                                },
                                icon: Icon(
                                  isPlaying
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded,
                                  size: 18,
                                ),
                                label: Text(
                                  isPlaying
                                      ? 'Pause'
                                      : isPaused
                                          ? 'Resume'
                                          : 'Test',
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          for (final (label, val) in const [
                            ('0.75x Slow', 0.75),
                            ('1.0x Normal', 1.0),
                            ('1.15x Fast', 1.15),
                          ])
                            ChoiceChip(
                              label: Text(label),
                              selected:
                                  (settings.ttsRate - val).abs() < 0.03,
                              onSelected: (_) =>
                                  save(settings.copyWith(ttsRate: val)),
                            ),
                        ],
                      ),
                      Slider(
                        value: settings.ttsRate.clamp(0.5, 1.25),
                        min: 0.5,
                        max: 1.25,
                        divisions: 15,
                        label: '${settings.ttsRate.clamp(0.5, 1.25).toStringAsFixed(2)}x',
                        onChanged: (v) => save(settings.copyWith(ttsRate: v)),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                const _OfflineVoicePackTile(),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Daily study reminder'),
                  subtitle: Text(
                    settings.reminderEnabled
                        ? 'Scheduled daily at ${settings.reminderTime}'
                        : 'Off',
                  ),
                  value: settings.reminderEnabled,
                  onChanged: (enabled) async {
                    final reminder = ref.read(reminderServiceProvider);
                    if (enabled) {
                      final granted = await reminder.requestPermission();
                      if (!granted) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Notification permission is required for reminders.',
                              ),
                            ),
                          );
                        }
                        return;
                      }
                      final (h, m) = _parseTime(settings.reminderTime);
                      await reminder.scheduleDaily(hour: h, minute: m);
                    } else {
                      await reminder.cancel();
                    }
                    await save(settings.copyWith(reminderEnabled: enabled));
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.access_time),
                  title: const Text('Reminder time'),
                  trailing: Text(settings.reminderTime),
                  onTap: () async {
                    final (h, m) = _parseTime(settings.reminderTime);
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay(hour: h, minute: m),
                    );
                    if (picked == null) return;
                    final formatted =
                        '${picked.hour.toString().padLeft(2, '0')}:'
                        '${picked.minute.toString().padLeft(2, '0')}';
                    await save(settings.copyWith(reminderTime: formatted));
                    if (settings.reminderEnabled) {
                      await ref.read(reminderServiceProvider).scheduleDaily(
                            hour: picked.hour,
                            minute: picked.minute,
                          );
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Credits & Open Licenses',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '• Offline German neural voice packs powered by Piper TTS (de_DE-thorsten-medium, CC0 1.0 Public Domain).\n'
                    '• Vocabulary frequency & morphological verification informed by OpenSubtitles FrequencyWords (CC BY-SA 4.0) and Wiktionary lexical metadata.\n'
                    '• Typography: Lexend (SIL Open Font License 1.1).',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          height: 1.45,
                        ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  (int, int) _parseTime(String hhmm) {
    final parts = hhmm.split(':');
    final h = parts.isNotEmpty ? int.tryParse(parts[0]) ?? 9 : 9;
    final m = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    return (h.clamp(0, 23), m.clamp(0, 59));
  }
}

class _OfflineVoicePackTile extends ConsumerWidget {
  const _OfflineVoicePackTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final manager = ref.watch(audioPackManagerProvider);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return ValueListenableBuilder<Map<String, AudioPackState>>(
      valueListenable: manager.states,
      builder: (context, stateMap, _) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Offline Neural German Voices',
                style: textTheme.titleSmall,
              ),
              const SizedBox(height: 2),
              Text(
                'Download only the levels you study for crystal-clear offline pronunciation.',
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              for (final spec in AudioPackSpec.allPacks) ...[
                _SinglePackRow(
                  spec: spec,
                  pack: stateMap[spec.id] ?? AudioPackState.notDownloaded,
                  onDownload: () => manager.downloadPack(spec.id),
                  onCancel: () => manager.cancelDownload(spec.id),
                  onDelete: () => manager.deletePack(spec.id),
                ),
                if (spec != AudioPackSpec.allPacks.last)
                  const Divider(height: 16),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _SinglePackRow extends StatelessWidget {
  const _SinglePackRow({
    required this.spec,
    required this.pack,
    required this.onDownload,
    required this.onCancel,
    required this.onDelete,
  });

  final AudioPackSpec spec;
  final AudioPackState pack;
  final VoidCallback onDownload;
  final VoidCallback onCancel;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final sizeLabel = pack.formattedSize(spec.approxSizeMb);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(
              pack.status == AudioPackStatus.installed
                  ? Icons.offline_pin_rounded
                  : Icons.download_for_offline_outlined,
              size: 20,
              color: pack.status == AudioPackStatus.installed
                  ? colorScheme.secondary
                  : colorScheme.primary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(spec.title, style: textTheme.bodyMedium),
                  Text(
                    switch (pack.status) {
                      AudioPackStatus.installed => '$sizeLabel · Offline ready',
                      AudioPackStatus.downloading =>
                        'Downloading ${(pack.progress * 100).round()}% ($sizeLabel)',
                      AudioPackStatus.error =>
                        pack.errorMessage ?? 'Download failed',
                      AudioPackStatus.notDownloaded =>
                        '$sizeLabel · Tap to download',
                    },
                    style: textTheme.labelSmall?.copyWith(
                      color: pack.status == AudioPackStatus.error
                          ? colorScheme.error
                          : colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (pack.status == AudioPackStatus.downloading)
              TextButton(
                onPressed: onCancel,
                child: const Text('Cancel'),
              )
            else if (pack.status == AudioPackStatus.installed)
              IconButton(
                tooltip: 'Remove ${spec.title}',
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline, size: 20),
              )
            else
              TextButton(
                onPressed: onDownload,
                child: Text(
                  pack.status == AudioPackStatus.error ? 'Retry' : 'Download',
                ),
              ),
          ],
        ),
        if (pack.status == AudioPackStatus.downloading) ...[
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: pack.progress > 0 ? pack.progress : null,
              minHeight: 5,
            ),
          ),
        ],
      ],
    );
  }
}
