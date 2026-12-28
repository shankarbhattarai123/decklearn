import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../domain/models/models.dart';
import '../common/shimmer_loading.dart';

class PlanScreen extends ConsumerWidget {
  const PlanScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final seedInit = ref.watch(seedInitProvider);
    final activeDeckAsync = ref.watch(activeDeckProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Study Plan'),
        actions: [
          if (activeDeckAsync.value != null)
            IconButton(
              tooltip: 'Plan settings',
              icon: const Icon(Icons.tune),
              onPressed: () =>
                  _showPlanSettingsDialog(context, ref, activeDeckAsync.value!),
            ),
        ],
      ),
      body: seedInit.when(
        loading: () => const CardListShimmer(cardHeight: 96),
        error: (err, _) => Center(child: Text('Error: $err')),
        data: (_) => activeDeckAsync.when(
          loading: () => const CardListShimmer(cardHeight: 96),
          error: (err, _) => Center(child: Text('Error: $err')),
          data: (deck) {
            if (deck == null) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Import a PDF deck to generate your daily study plan.',
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }

            final daysAsync = ref.watch(studyPlanDaysProvider(deck.id));
            return daysAsync.when(
              loading: () => const CardListShimmer(cardHeight: 96),
              error: (err, _) => Center(child: Text('Error loading plan: $err')),
              data: (days) {
                final completedCount =
                    days.where((d) => d.completedAt != null).length;
                final progress =
                    days.isEmpty ? 0.0 : completedCount / days.length;

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 108),
                  itemCount: days.length + 1,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      deck.name,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium,
                                    ),
                                  ),
                                  TextButton.icon(
                                    onPressed: () => _showPlanSettingsDialog(
                                      context,
                                      ref,
                                      deck,
                                    ),
                                    icon: const Icon(Icons.tune, size: 18),
                                    label: const Text('Settings'),
                                  ),
                                ],
                              ),
                              Text(
                                '$completedCount / ${days.length} days completed · '
                                '${deck.dailyNewLimit} new/day',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                              ),
                              const SizedBox(height: 10),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: progress,
                                  minHeight: 6,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    final day = days[index - 1];
                    return _PlanDayCard(
                      day: day,
                      onToggleDone: (done) async {
                        await ref.read(planRepositoryProvider).setDayCompleted(
                              dayId: day.id,
                              completed: done,
                            );
                        ref.invalidate(studyPlanDaysProvider(deck.id));
                        ref.invalidate(todayPlanDayProvider(deck.id));
                      },
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }

  Future<void> _showPlanSettingsDialog(
    BuildContext context,
    WidgetRef ref,
    Deck deck,
  ) async {
    final picked = await showModalBottomSheet<(int, int)>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _PlanSettingsSheet(
        initialTargetDays: deck.targetDays,
        initialDailyNewLimit: deck.dailyNewLimit,
      ),
    );

    if (picked == null) return;
    final (targetDays, dailyLimit) = picked;
    if (targetDays < 1 || dailyLimit < 1) return;

    final result = await ref.read(planRepositoryProvider).regeneratePlan(
          deckId: deck.id,
          targetDays: targetDays,
          dailyNewLimit: dailyLimit,
        );
    final currentSettings =
        await ref.read(settingsRepositoryProvider).getSettings();
    await ref.read(settingsRepositoryProvider).saveSettings(
          currentSettings.copyWith(dailyNewLimit: dailyLimit),
        );

    ref.invalidate(studyPlanDaysProvider(deck.id));
    ref.invalidate(todayPlanDayProvider(deck.id));
    ref.invalidate(todayQueueSummaryProvider(deck.id));

    if (result.hasWarning && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.warning!)),
      );
    }
  }
}

class _PlanSettingsSheet extends StatefulWidget {
  const _PlanSettingsSheet({
    required this.initialTargetDays,
    required this.initialDailyNewLimit,
  });

  final int initialTargetDays;
  final int initialDailyNewLimit;

  @override
  State<_PlanSettingsSheet> createState() => _PlanSettingsSheetState();
}

class _PlanSettingsSheetState extends State<_PlanSettingsSheet> {
  late final TextEditingController _daysController;
  late final TextEditingController _limitController;

  @override
  void initState() {
    super.initState();
    _daysController = TextEditingController(text: '${widget.initialTargetDays}');
    _limitController =
        TextEditingController(text: '${widget.initialDailyNewLimit}');
  }

  @override
  void dispose() {
    _daysController.dispose();
    _limitController.dispose();
    super.dispose();
  }

  void _submit() {
    final targetDays = int.tryParse(_daysController.text.trim());
    final dailyLimit = int.tryParse(_limitController.text.trim());
    if (targetDays == null ||
        targetDays < 1 ||
        dailyLimit == null ||
        dailyLimit < 1) {
      Navigator.of(context).pop();
      return;
    }
    Navigator.of(context).pop((targetDays, dailyLimit));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final viewInsets = MediaQuery.viewInsetsOf(context);
    final currentDays = int.tryParse(_daysController.text.trim());
    final currentLimit = int.tryParse(_limitController.text.trim());

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Plan Settings', style: textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text(
              'Unlearned items will be rescheduled across your updated plan.',
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            Text('Target duration', style: textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final d in const [15, 30, 45, 60])
                  ChoiceChip(
                    label: Text('$d days'),
                    selected: currentDays == d,
                    onSelected: (_) => setState(() {
                      _daysController.text = '$d';
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _daysController,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: 'e.g. 30',
                suffixText: 'days',
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text('Daily new-card limit', style: textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final n in const [10, 20, 30, 50])
                  ChoiceChip(
                    label: Text('$n / day'),
                    selected: currentLimit == n,
                    onSelected: (_) => setState(() {
                      _limitController.text = '$n';
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _limitController,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: 'e.g. 20',
                suffixText: 'cards / day',
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: _submit,
                    child: const Text('Save Plan'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PlanDayCard extends StatelessWidget {
  const _PlanDayCard({
    required this.day,
    required this.onToggleDone,
  });

  final StudyPlanDay day;
  final ValueChanged<bool> onToggleDone;

  @override
  Widget build(BuildContext context) {
    final isDone = day.completedAt != null;
    final colorScheme = Theme.of(context).colorScheme;
    final (kindLabel, kindBg, kindFg) = switch (day.kind) {
      StudyPlanDayKind.learn => (
          'Learn',
          colorScheme.primaryContainer,
          colorScheme.onPrimaryContainer,
        ),
      StudyPlanDayKind.review => (
          'Review',
          colorScheme.tertiaryContainer,
          colorScheme.onTertiaryContainer,
        ),
      StudyPlanDayKind.finalReview => (
          'Final Review',
          colorScheme.secondaryContainer,
          colorScheme.onSecondaryContainer,
        ),
      StudyPlanDayKind.test => (
          'Self-Test',
          colorScheme.errorContainer,
          colorScheme.onErrorContainer,
        ),
    };

    return Card(
      child: CheckboxListTile(
        value: isDone,
        onChanged: (v) => onToggleDone(v ?? false),
        title: Text(
          day.title,
          style: isDone
              ? const TextStyle(decoration: TextDecoration.lineThrough)
              : null,
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: kindBg,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  kindLabel,
                  style: Theme.of(context)
                      .textTheme
                      .labelSmall
                      ?.copyWith(color: kindFg),
                ),
              ),
              if (day.itemIds.isNotEmpty)
                Text('${day.itemIds.length} new items'),
              if (day.recallPercent != null)
                Text('Recall ${day.recallPercent!.round()}%'),
            ],
          ),
        ),
      ),
    );
  }
}
