import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/theme.dart';
import '../../core/constants.dart';
import '../../data/repositories/deck_repository.dart';
import '../../domain/gamification/gamification_engine.dart';
import '../common/shimmer_loading.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  static const _topicIcons = [
    Icons.waving_hand_outlined,
    Icons.restaurant_outlined,
    Icons.favorite_outline_rounded,
    Icons.home_outlined,
    Icons.directions_bus_outlined,
    Icons.school_outlined,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final brand = Theme.of(context).extension<DeckBrandColors>() ??
        DeckBrandColors.light;
    final activeDeck = ref.watch(activeDeckProvider).value;
    final queueSummaryAsync = activeDeck == null
        ? null
        : ref.watch(todayQueueSummaryProvider(activeDeck.id));
    final todayPlanAsync = activeDeck == null
        ? null
        : ref.watch(todayPlanDayProvider(activeDeck.id));
    final topicsAsync = activeDeck == null
        ? null
        : ref.watch(topicSummariesProvider(activeDeck.id));
    final gamificationAsync = activeDeck == null
        ? null
        : ref.watch(gamificationSummaryProvider(activeDeck.id));

    final gamification = gamificationAsync?.value;
    final xpText = gamification == null
        ? '${queueSummaryAsync?.value?.totalCount ?? 0}'
        : 'Lv ${gamification.level} · ${gamification.totalXp} XP';

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 108),
          children: [
            // Top greeting bar with gem/counter pill (like the reference UI).
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        kAppName,
                        style: textTheme.bodyMedium?.copyWith(
                          color: brand.mutedText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Ready to study?',
                        style: textTheme.headlineMedium,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: brand.cardSurface,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.bolt_rounded,
                        size: 18,
                        color: brand.heroPurple,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        xpText,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Purple Hero Card ("Today" / Daily Study)
            _HeroStudyCard(
              brand: brand,
              deckName: activeDeck?.name,
              planTitle: todayPlanAsync?.value?.title,
              queueSummaryAsync: queueSummaryAsync,
              onStartFlashcards: () => context.push(AppRoutes.study),
            ),
            const SizedBox(height: 22),

            // Categories / Topics horizontal carousel
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Categories',
                    style: textTheme.titleLarge,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                TextButton(
                  onPressed: () => context.go(AppRoutes.course),
                  child: Text(
                    'See All',
                    style: TextStyle(
                      color: brand.mutedText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (topicsAsync != null)
              topicsAsync.when(
                loading: () => const HorizontalTilesShimmer(),
                error: (_, _) => const SizedBox.shrink(),
                data: (topics) {
                  if (topics.isEmpty) return const SizedBox.shrink();
                  final carouselHeight = MediaQuery.textScalerOf(context)
                      .scale(148)
                      .clamp(144.0, 210.0);
                  final tileWidth =
                      MediaQuery.sizeOf(context).width < 360 ? 118.0 : 130.0;
                  return SizedBox(
                    height: carouselHeight,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: topics.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      itemBuilder: (context, index) {
                        final summary = topics[index];
                        return _CategoryTile(
                          color: brand.tileColorAt(index),
                          icon: _topicIcons[index % _topicIcons.length],
                          summary: summary,
                          width: tileWidth,
                          onTap: () => context.push(
                            AppRoutes.topicDetail(summary.topic.id),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            const SizedBox(height: 22),

            if (gamification != null) ...[
              _DailyQuestsCard(
                gamification: gamification,
                brand: brand,
              ),
              const SizedBox(height: 22),
            ],

            // Practice & Tools banner cards (like Trending Quizzers)
            Text('Practice & Tools', style: textTheme.titleLarge),
            const SizedBox(height: 12),
            _BannerActionCard(
              title: 'German A1–C2 Grammar',
              subtitle:
                  'Cases, tenses, Passiv, Konjunktiv I & II, C1/C2 style & quizzes',
              meta: '69 chapters · master tables & audio',
              color: brand.tileYellow,
              icon: Icons.auto_stories_rounded,
              onTap: () => context.go(AppRoutes.grammar),
            ),
            const SizedBox(height: 12),
            _BannerActionCard(
              title: 'Play Mini-Games',
              subtitle:
                  'Sentence Builder, Match Pairs, Article Rush & Listening',
              meta: '6 interactive modes · offline',
              color: brand.tileCoral,
              icon: Icons.sports_esports_rounded,
              onTap: () => context.push(AppRoutes.games),
            ),
            const SizedBox(height: 12),
            _BannerActionCard(
              title: 'Quiz',
              subtitle: 'MCQ, typing, article & plural drills',
              meta: activeDeck == null
                  ? 'Offline quizzes'
                  : activeDeck.name,
              color: brand.tilePurple,
              icon: Icons.play_arrow_rounded,
              onTap: () => context.push(AppRoutes.quiz),
            ),
            const SizedBox(height: 12),
            _BannerActionCard(
              title: '30-Day Study Plan',
              subtitle: 'Daily topics, weekly reviews & final test',
              meta: topicsAsync?.value != null
                  ? 'All ${topicsAsync!.value!.length} categories · ${activeDeck?.name ?? 'German'}'
                  : 'Structured daily schedule',
              color: brand.tileGreen,
              icon: Icons.calendar_month_rounded,
              onTap: () => context.go(AppRoutes.plan),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroStudyCard extends StatelessWidget {
  const _HeroStudyCard({
    required this.brand,
    required this.deckName,
    required this.planTitle,
    required this.queueSummaryAsync,
    required this.onStartFlashcards,
  });

  final DeckBrandColors brand;
  final String? deckName;
  final String? planTitle;
  final AsyncValue<TodayQueueSummary>? queueSummaryAsync;
  final VoidCallback onStartFlashcards;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final summary = queueSummaryAsync?.value;
    final due = summary?.dueCount ?? 0;
    final newCount = summary?.newCount ?? 0;
    final total = summary?.totalCount ?? 0;

    return Container(
      decoration: BoxDecoration(
        color: brand.heroPurple,
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: brand.heroPurple.withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Today',
                  style: textTheme.titleLarge?.copyWith(color: Colors.white),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$due due · $newCount new',
                  style: textTheme.labelSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            planTitle ?? deckName ?? 'Loading your German course...',
            style: textTheme.bodyMedium?.copyWith(
              color: Colors.white.withValues(alpha: 0.9),
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: total == 0 ? 1.0 : 0.25,
                    minHeight: 8,
                    backgroundColor: brand.heroPurpleLight,
                    valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '$total cards',
                style: textTheme.labelMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF0E0E10),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              minimumSize: const Size(0, 46),
            ),
            onPressed: onStartFlashcards,
            child: const Text('Start Flashcards'),
          ),
        ],
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.color,
    required this.icon,
    required this.summary,
    required this.width,
    required this.onTap,
  });

  final Color color;
  final IconData icon;
  final TopicSummary summary;
  final double width;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: width,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: Colors.white, size: 26),
                const Spacer(),
                Text(
                  summary.topic.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${summary.totalItems} words',
                  style: textTheme.labelSmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.88),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BannerActionCard extends StatelessWidget {
  const _BannerActionCard({
    required this.title,
    required this.subtitle,
    required this.meta,
    required this.color,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String meta;
  final Color color;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: textTheme.titleLarge?.copyWith(color: Colors.white),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Icon(
                          Icons.layers_outlined,
                          size: 14,
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            meta,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.labelSmall?.copyWith(
                              color: Colors.white.withValues(alpha: 0.9),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: const Color(0xFF0E0E10), size: 26),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DailyQuestsCard extends StatelessWidget {
  const _DailyQuestsCard({
    required this.gamification,
    required this.brand,
  });

  final GamificationSummary gamification;
  final DeckBrandColors brand;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Icon(Icons.stars_rounded, color: brand.tileYellow, size: 22),
                Text(
                  'Daily Quests',
                  style: textTheme.titleMedium,
                ),
                Text(
                  '${gamification.levelTitle} · Lv ${gamification.level}',
                  style: textTheme.labelMedium?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: gamification.levelProgress,
                minHeight: 6,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${gamification.xpInCurrentLevel} / ${gamification.xpForNextLevel} XP to Level ${gamification.level + 1}',
              style: textTheme.labelSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
            for (final quest in gamification.dailyQuests) ...[
              Row(
                children: [
                  Icon(
                    quest.completed
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 18,
                    color: quest.completed
                        ? colorScheme.secondary
                        : colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      quest.title,
                      style: textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        decoration:
                            quest.completed ? TextDecoration.lineThrough : null,
                      ),
                    ),
                  ),
                  Text(
                    '${quest.progress.clamp(0, quest.target)}/${quest.target} · +${quest.xpReward} XP',
                    style: textTheme.labelSmall?.copyWith(
                      color: quest.completed
                          ? colorScheme.secondary
                          : colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: quest.fraction,
                  minHeight: 5,
                  color: quest.completed
                      ? colorScheme.secondary
                      : colorScheme.primary,
                ),
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}
