import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/router.dart';
import '../../domain/models/grammar.dart';
import '../common/audio_play_button.dart';
import '../common/shimmer_loading.dart';

class GrammarChapterScreen extends ConsumerWidget {
  const GrammarChapterScreen({super.key, required this.chapterId});

  final String chapterId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chapterAsync = ref.watch(grammarChapterProvider(chapterId));
    final settings = ref.watch(appSettingsProvider).value;
    final ttsRate = settings?.ttsRate ?? 1.0;
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return chapterAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Grammar')),
        body: const TopicDetailShimmer(),
      ),
      error: (err, _) => Scaffold(
        appBar: AppBar(title: const Text('Grammar')),
        body: Center(child: Text('Error loading chapter: $err')),
      ),
      data: (chapter) {
        if (chapter == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Grammar')),
            body: const Center(child: Text('Chapter not found.')),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: Text(chapter.title),
            actions: [
              if (chapter.quiz.isNotEmpty)
                IconButton(
                  tooltip: 'Practice this chapter',
                  icon: const Icon(Icons.quiz_outlined),
                  onPressed: () =>
                      context.push(AppRoutes.grammarQuiz(chapter.id)),
                ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
            children: [
              Text(
                'Chapter ${chapter.number} · ${chapter.subtitle}',
                style: textTheme.labelMedium?.copyWith(
                  color: colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                chapter.summary,
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              if (chapter.quiz.isNotEmpty) ...[
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () =>
                        context.push(AppRoutes.grammarQuiz(chapter.id)),
                    icon: const Icon(Icons.quiz_outlined),
                    label: Text(
                      'Practice Chapter Quiz (${chapter.quiz.length} Qs)',
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              for (final section in chapter.sections) ...[
                _SectionBlock(
                  section: section,
                  ttsRate: ttsRate,
                ),
                const SizedBox(height: 20),
              ],
              if (chapter.quiz.isNotEmpty)
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () =>
                        context.push(AppRoutes.grammarQuiz(chapter.id)),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Test Yourself on This Chapter'),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _SectionBlock extends StatelessWidget {
  const _SectionBlock({
    required this.section,
    required this.ttsRate,
  });

  final GrammarSection section;
  final double ttsRate;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(section.heading, style: textTheme.titleLarge),
        if (section.explanation != null &&
            section.explanation!.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(section.explanation!, style: textTheme.bodyMedium),
        ],
        if (section.bullets.isNotEmpty) ...[
          const SizedBox(height: 8),
          for (final b in section.bullets)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('• ', style: textTheme.bodyMedium),
                  Expanded(child: Text(b, style: textTheme.bodyMedium)),
                ],
              ),
            ),
        ],
        for (final table in section.tables) ...[
          const SizedBox(height: 12),
          _GrammarTableCard(table: table),
        ],
        if (section.examples.isNotEmpty) ...[
          const SizedBox(height: 12),
          for (final ex in section.examples)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ex.german,
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            ex.english,
                            style: textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AudioPlayButton(
                      text: ex.german,
                      locale: 'de-DE',
                      rate: ttsRate,
                    ),
                  ],
                ),
              ),
            ),
        ],
        if (section.tip != null && section.tip!.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: colorScheme.primary.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.lightbulb_outline_rounded,
                  color: colorScheme.primary,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    section.tip!,
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _GrammarTableCard extends StatelessWidget {
  const _GrammarTableCard({required this.table});

  final GrammarTable table;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (table.caption != null && table.caption!.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              color: colorScheme.surfaceContainerHighest,
              child: Text(
                table.caption!,
                style: textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowColor: WidgetStatePropertyAll(
                colorScheme.primary.withValues(alpha: 0.14),
              ),
              columnSpacing: 18,
              horizontalMargin: 14,
              columns: [
                for (final h in table.headers)
                  DataColumn(
                    label: Text(
                      h,
                      style: textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
              ],
              rows: [
                for (final row in table.rows)
                  DataRow(
                    cells: [
                      for (var c = 0; c < table.headers.length; c++)
                        DataCell(
                          Text(
                            c < row.length ? row[c] : '',
                            style: c == 0
                                ? textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  )
                                : textTheme.bodyMedium,
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
