import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/router.dart';
import '../../domain/stats/stats_calculator.dart';
import 'stats_controller.dart';

class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final seedInit = ref.watch(seedInitProvider);
    final filter = ref.watch(statsFilterProvider);
    final snapshotAsync = ref.watch(statsSnapshotProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Statistics'),
        actions: [
          IconButton(
            tooltip: 'Refresh statistics',
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(statsSnapshotProvider),
          ),
        ],
      ),
      body: seedInit.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error: $err')),
        data: (_) => snapshotAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(child: Text('Error loading stats: $err')),
          data: (snapshot) {
            if (snapshot == null) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Import a deck and start studying to see your statistics.',
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 108),
              children: [
                _FilterBar(
                  filter: filter,
                  onScopeChanged: (s) =>
                      ref.read(statsFilterProvider.notifier).setScope(s),
                  onRangeChanged: (r) =>
                      ref.read(statsFilterProvider.notifier).setRange(r),
                ),
                const SizedBox(height: 16),
                const _SectionTitle('Overview'),
                const SizedBox(height: 8),
                _OverviewGrid(snapshot: snapshot),
                const SizedBox(height: 20),
                const _SectionTitle('Today'),
                const SizedBox(height: 8),
                _TodayCard(snapshot: snapshot),
                const SizedBox(height: 20),
                const _SectionTitle('Per Topic'),
                const SizedBox(height: 8),
                for (final t in snapshot.topicStats) _TopicStatsCard(stats: t),
                const SizedBox(height: 20),
                const _SectionTitle('Reviews per Day (Last 30 Days)'),
                const SizedBox(height: 8),
                _BarChartCard(
                  values: snapshot.reviewsPerDay.map((d) => d.count).toList(),
                  labels: List.generate(
                    snapshot.reviewsPerDay.length,
                    (i) => i == 0
                        ? '30d'
                        : (i == 14 ? '15d' : (i == 29 ? 'Today' : '')),
                  ),
                ),
                const SizedBox(height: 20),
                const _SectionTitle('7-Day Review Forecast'),
                const SizedBox(height: 8),
                _BarChartCard(
                  values: snapshot.forecast7Days.map((d) => d.count).toList(),
                  labels: const ['Today', '+1d', '+2d', '+3d', '+4d', '+5d', '+6d'],
                ),
                const SizedBox(height: 20),
                const _SectionTitle('Interval Distribution'),
                const SizedBox(height: 8),
                _BarChartCard(
                  values:
                      snapshot.intervalDistribution.map((b) => b.count).toList(),
                  labels:
                      snapshot.intervalDistribution.map((b) => b.label).toList(),
                ),
                const SizedBox(height: 20),
                const _SectionTitle('Weak Words'),
                const SizedBox(height: 8),
                _WeakWordsSection(
                  weakWords: snapshot.weakWords,
                  onPractice: () {
                    final items = snapshot.weakWords.map((w) => w.item).toList();
                    ref
                        .read(practiceItemsOverrideProvider.notifier)
                        .setItems(items);
                    context.push(AppRoutes.quiz);
                  },
                ),
                const SizedBox(height: 24),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text, style: Theme.of(context).textTheme.titleMedium);
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.filter,
    required this.onScopeChanged,
    required this.onRangeChanged,
  });

  final StatsFilter filter;
  final ValueChanged<StatsDeckScope> onScopeChanged;
  final ValueChanged<StatsRange> onRangeChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<StatsDeckScope>(
          segments: const [
            ButtonSegment(
              value: StatsDeckScope.thisDeck,
              label: Text('This deck'),
            ),
            ButtonSegment(
              value: StatsDeckScope.allDecks,
              label: Text('All decks'),
            ),
          ],
          selected: {filter.scope},
          onSelectionChanged: (s) => onScopeChanged(s.first),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final r in StatsRange.values)
              ChoiceChip(
                label: Text(r.label),
                selected: filter.range == r,
                onSelected: (_) => onRangeChanged(r),
              ),
          ],
        ),
      ],
    );
  }
}

class _OverviewGrid extends StatelessWidget {
  const _OverviewGrid({required this.snapshot});

  final StatsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final accPct = '${(snapshot.overallAccuracy * 100).round()}%';
    final studyTime = _formatDurationMs(snapshot.totalStudyTimeMs);
    final metrics = [
      ('Words Learned', '${snapshot.wordsLearned} / ${snapshot.totalItems}'),
      ('Mature Words', '${snapshot.matureWords}'),
      ('Repetitions', '${snapshot.totalRepetitions}'),
      ('Accuracy', accPct),
      ('Quizzes Taken', '${snapshot.quizzesTaken}'),
      ('MCQs Answered', '${snapshot.mcqAnswered}'),
      ('Streak', '${snapshot.currentStreak}d (best ${snapshot.bestStreak}d)'),
      ('Study Time', studyTime),
    ];

    final tileHeight =
        MediaQuery.textScalerOf(context).scale(86).clamp(86.0, 132.0);

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: metrics.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        mainAxisExtent: tileHeight,
      ),
      itemBuilder: (context, index) {
        final (label, value) = metrics[index];
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  value,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TodayCard extends StatelessWidget {
  const _TodayCard({required this.snapshot});

  final StatsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            _MiniStat(label: 'New', value: '${snapshot.todayNewLearned}'),
            _MiniStat(label: 'Reviews', value: '${snapshot.todayReviewsDone}'),
            _MiniStat(label: 'Due Now', value: '${snapshot.dueNow}'),
            _MiniStat(
              label: 'Time',
              value: _formatDurationMs(snapshot.todayStudyTimeMs),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ],
      ),
    );
  }
}

class _TopicStatsCard extends StatelessWidget {
  const _TopicStatsCard({required this.stats});

  final TopicStats stats;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final total = max(1, stats.totalItems);
    final matureFlex = stats.matureCount;
    final learningFlex = stats.learningCount;
    final newFlex = max(0, total - matureFlex - learningFlex);
    final accPct = '${(stats.accuracy * 100).round()}%';
    final avgSec = (stats.avgAnswerTimeMs / 1000).toStringAsFixed(1);

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    stats.topic.title,
                    style: Theme.of(context).textTheme.titleSmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${stats.learnedCount}/${stats.totalItems} · $accPct · ${avgSec}s',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: SizedBox(
                height: 8,
                child: Row(
                  children: [
                    if (matureFlex > 0)
                      Expanded(
                        flex: matureFlex,
                        child: Container(color: colorScheme.primary),
                      ),
                    if (learningFlex > 0)
                      Expanded(
                        flex: learningFlex,
                        child: Container(color: colorScheme.tertiary),
                      ),
                    if (newFlex > 0)
                      Expanded(
                        flex: newFlex,
                        child: Container(
                          color: colorScheme.surfaceContainerHighest,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BarChartCard extends StatelessWidget {
  const _BarChartCard({required this.values, required this.labels});

  final List<int> values;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final maxVal = values.fold<int>(0, max);
    final maxY = max(4, maxVal + 1).toDouble();

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
        child: SizedBox(
          height: 150,
          child: BarChart(
            BarChartData(
              maxY: maxY,
              borderData: FlBorderData(show: false),
              gridData: const FlGridData(show: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 28,
                    getTitlesWidget: (value, meta) {
                      if (value == 0 || value == maxY) {
                        return Text(
                          value.toInt().toString(),
                          style: Theme.of(context).textTheme.labelSmall,
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 22,
                    getTitlesWidget: (value, meta) {
                      final idx = value.toInt();
                      if (idx < 0 || idx >= labels.length || labels[idx].isEmpty) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          labels[idx],
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      );
                    },
                  ),
                ),
              ),
              barGroups: [
                for (var i = 0; i < values.length; i++)
                  BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: values[i].toDouble(),
                        color: colorScheme.primary,
                        width: values.length > 12 ? 6 : 16,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(4),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WeakWordsSection extends StatelessWidget {
  const _WeakWordsSection({
    required this.weakWords,
    required this.onPractice,
  });

  final List<WeakWordEntry> weakWords;
  final VoidCallback onPractice;

  @override
  Widget build(BuildContext context) {
    if (weakWords.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text('No weak words yet — keep studying!'),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final entry in weakWords.take(10))
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              title: Text(entry.item.displayFront),
              subtitle: Text(entry.item.back),
              trailing: Text(
                '${entry.lapses} lapses · ${(entry.accuracy * 100).round()}%',
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ),
          ),
        const SizedBox(height: 4),
        FilledButton.icon(
          onPressed: onPractice,
          icon: const Icon(Icons.fitness_center),
          label: const Text('Practice weak words'),
        ),
      ],
    );
  }
}

String _formatDurationMs(int ms) {
  final totalSeconds = (ms / 1000).round();
  if (totalSeconds < 60) return '${totalSeconds}s';
  final minutes = totalSeconds ~/ 60;
  if (minutes < 60) return '${minutes}m';
  final hours = minutes ~/ 60;
  final remMin = minutes % 60;
  return '${hours}h ${remMin}m';
}
