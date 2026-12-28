import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/theme.dart';
import '../../data/seed/seed_loader.dart';
import '../../domain/models/grammar.dart';
import '../common/shimmer_loading.dart';

class GrammarHubScreen extends ConsumerStatefulWidget {
  const GrammarHubScreen({super.key});

  @override
  ConsumerState<GrammarHubScreen> createState() => _GrammarHubScreenState();
}

class _GrammarHubScreenState extends ConsumerState<GrammarHubScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final chaptersAsync = ref.watch(grammarChaptersProvider);
    final activeDeck = ref.watch(activeDeckProvider).value;
    final activeLevel = SeedLoader.levelCodeForDeck(activeDeck);

    final brand = Theme.of(context).extension<DeckBrandColors>() ??
        DeckBrandColors.light;
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('German Grammar')),
      body: chaptersAsync.when(
        loading: () => const CardListShimmer(),
        error: (err, _) => Center(child: Text('Could not load grammar: $err')),
        data: (chapters) {
          final q = _query.trim().toLowerCase();
          final levelFiltered =
              chapters.where((c) => c.level == activeLevel).toList();
          final filtered = q.isEmpty
              ? levelFiltered
              : levelFiltered.where((c) {
                  return c.title.toLowerCase().contains(q) ||
                      c.subtitle.toLowerCase().contains(q) ||
                      c.summary.toLowerCase().contains(q) ||
                      c.sections.any(
                        (s) => s.heading.toLowerCase().contains(q),
                      );
                }).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 108),
            children: [
              Text('German $activeLevel Grammar', style: textTheme.headlineSmall),
              const SizedBox(height: 4),
              Text(
                '${filtered.length} chapters · rules, master tables, audio examples & quizzes',
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText:
                      'Search grammar (e.g. Perfekt, Konjunktiv II, Akkusativ)...',
                  border: OutlineInputBorder(),
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
              const SizedBox(height: 16),
              if (filtered.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Center(child: Text('No matching grammar chapters.')),
                )
              else
                for (var i = 0; i < filtered.length; i++) ...[
                  _GrammarChapterCard(
                    chapter: filtered[i],
                    tileColor: brand.tileColorAt(filtered[i].number - 1),
                    onTap: () => context.push(
                      AppRoutes.grammarChapter(filtered[i].id),
                    ),
                    onQuizTap: () => context.push(
                      AppRoutes.grammarQuiz(filtered[i].id),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
            ],
          );
        },
      ),
    );
  }
}

class _GrammarChapterCard extends StatelessWidget {
  const _GrammarChapterCard({
    required this.chapter,
    required this.tileColor,
    required this.onTap,
    required this.onQuizTap,
  });

  final GrammarChapter chapter;
  final Color tileColor;
  final VoidCallback onTap;
  final VoidCallback onQuizTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: tileColor,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      chapter.level,
                      style: textTheme.labelSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Chapter ${chapter.number}',
                      style: textTheme.labelSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                chapter.title,
                style: textTheme.titleLarge?.copyWith(color: Colors.white),
              ),
              const SizedBox(height: 2),
              Text(
                chapter.subtitle,
                style: textTheme.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.92),
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                chapter.summary,
                style: textTheme.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.88),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 8,
                children: [
                  _Pill(
                    icon: Icons.menu_book_rounded,
                    label: 'Read Lesson',
                    onTap: onTap,
                  ),
                  if (chapter.quiz.isNotEmpty)
                    _Pill(
                      icon: Icons.quiz_outlined,
                      label: 'Practice (${chapter.quiz.length} Qs)',
                      onTap: onQuizTap,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: Colors.white.withValues(alpha: 0.22),
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: Colors.white),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
