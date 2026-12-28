import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/theme.dart';
import '../../data/repositories/deck_repository.dart';
import '../../domain/gamification/gamification_engine.dart';
import '../common/shimmer_loading.dart';

class CourseScreen extends ConsumerWidget {
  const CourseScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final seedInit = ref.watch(seedInitProvider);
    final activeDeckAsync = ref.watch(activeDeckProvider);
    final brand = Theme.of(context).extension<DeckBrandColors>() ??
        DeckBrandColors.light;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Course'),
      ),
      body: seedInit.when(
        loading: () => const CardListShimmer(),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Could not initialize deck: $err'),
          ),
        ),
        data: (_) => activeDeckAsync.when(
          loading: () => const CardListShimmer(),
          error: (err, _) => Center(child: Text('Error loading decks: $err')),
          data: (deck) {
            if (deck == null) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.menu_book_outlined, size: 48),
                      const SizedBox(height: 12),
                      Text(
                        'No deck yet',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Your offline German course is initializing.',
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              );
            }

            final topicsAsync = ref.watch(topicSummariesProvider(deck.id));
            return topicsAsync.when(
              loading: () => const CardListShimmer(),
              error: (err, _) =>
                  Center(child: Text('Error loading topics: $err')),
              data: (topics) => ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 108),
                itemCount: topics.length + 1,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return _DeckHeader(
                      deckName: deck.name,
                      topicCount: topics.length,
                      totalItems: topics.fold<int>(
                        0,
                        (sum, t) => sum + t.totalItems,
                      ),
                    );
                  }
                  final summary = topics[index - 1];
                  final crown = ref.watch(gamificationEngineProvider).crownForTopic(
                        totalItems: summary.totalItems,
                        learnedCount: summary.learnedCount,
                        matureCount: summary.matureCount,
                      );
                  return _TopicCard(
                    summary: summary,
                    tileColor: brand.tileColorAt(index - 1),
                    crown: crown,
                    onTap: () =>
                        context.push(AppRoutes.topicDetail(summary.topic.id)),
                    onQuizTap: () =>
                        context.push(AppRoutes.topicQuiz(summary.topic.id)),
                    onGamesTap: () =>
                        context.push(AppRoutes.topicGames(summary.topic.id)),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

class _DeckHeader extends StatelessWidget {
  const _DeckHeader({
    required this.deckName,
    required this.topicCount,
    required this.totalItems,
  });

  final String deckName;
  final int topicCount;
  final int totalItems;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(deckName, style: textTheme.headlineSmall),
          const SizedBox(height: 4),
          Text(
            '$topicCount topics · $totalItems items',
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _TopicCard extends StatelessWidget {
  const _TopicCard({
    required this.summary,
    required this.tileColor,
    required this.crown,
    required this.onTap,
    required this.onQuizTap,
    required this.onGamesTap,
  });

  final TopicSummary summary;
  final Color tileColor;
  final TopicCrown crown;
  final VoidCallback onTap;
  final VoidCallback onQuizTap;
  final VoidCallback onGamesTap;

  @override
  Widget build(BuildContext context) {
    final topic = summary.topic;
    final textTheme = Theme.of(context).textTheme;
    final progress = summary.totalItems == 0
        ? 0.0
        : summary.learnedCount / summary.totalItems;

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
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (topic.sourceLabel != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        topic.sourceLabel!,
                        style: textTheme.labelSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  if (crown != TopicCrown.none) _CrownBadge(crown: crown),
                  Text(
                    '${summary.learnedCount} / ${summary.totalItems}',
                    style: textTheme.labelMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                topic.title,
                style: textTheme.titleLarge?.copyWith(color: Colors.white),
              ),
              if (topic.subtitle != null && topic.subtitle!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  topic.subtitle!,
                  style: textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.88),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 7,
                  backgroundColor: Colors.white.withValues(alpha: 0.25),
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 8,
                children: [
                  _CardActionPill(
                    icon: Icons.sports_esports_rounded,
                    label: 'Play',
                    onTap: onGamesTap,
                  ),
                  _CardActionPill(
                    icon: Icons.quiz_outlined,
                    label: 'Topic Quiz',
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

class _CardActionPill extends StatelessWidget {
  const _CardActionPill({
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
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: Colors.white),
              const SizedBox(width: 6),
              Text(
                label,
                style: textTheme.labelMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CrownBadge extends StatelessWidget {
  const _CrownBadge({required this.crown});

  final TopicCrown crown;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (crown) {
      TopicCrown.gold => ('Gold', const Color(0xFFFFD54F)),
      TopicCrown.silver => ('Silver', const Color(0xFFE0E0E0)),
      TopicCrown.bronze => ('Bronze', const Color(0xFFFFB74D)),
      TopicCrown.none => ('', Colors.transparent),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.workspace_premium_rounded, size: 15, color: color),
          const SizedBox(width: 3),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}
