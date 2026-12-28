import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'theme.dart';

import '../features/course/course_screen.dart';
import '../features/course/topic_detail_screen.dart';
import '../features/games/article_rush_screen.dart';
import '../features/games/fill_blank_screen.dart';
import '../features/games/games_hub_screen.dart';
import '../features/games/listen_pick_screen.dart';
import '../features/games/match_pairs_screen.dart';
import '../features/games/sentence_builder_screen.dart';
import '../features/games/shadowing_screen.dart';
import '../features/grammar/grammar_chapter_screen.dart';
import '../features/grammar/grammar_hub_screen.dart';
import '../features/grammar/grammar_quiz_screen.dart';
import '../features/home/home_screen.dart';
import '../features/plan/plan_screen.dart';
import '../features/quiz/quiz_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/study/study_screen.dart';

abstract final class AppRoutes {
  static const String home = '/';
  static const String course = '/course';
  static const String grammar = '/grammar';
  static const String plan = '/plan';
  static const String settings = '/settings';
  static const String study = '/study';
  static const String quiz = '/quiz';
  static const String games = '/games';

  static String topicDetail(int topicId) => '/course/topic/$topicId';
  static String topicQuiz(int topicId) => '/quiz?topicId=$topicId';
  static String topicGames(int topicId) => '/games?topicId=$topicId';
  static String grammarChapter(String chapterId) => '/grammar/$chapterId';
  static String grammarQuiz(String chapterId) => '/grammar/$chapterId/quiz';

  static String gameSentenceBuilder([int? topicId]) => topicId == null
      ? '/games/sentence-builder'
      : '/games/sentence-builder?topicId=$topicId';
  static String gameMatchPairs([int? topicId]) => topicId == null
      ? '/games/match-pairs'
      : '/games/match-pairs?topicId=$topicId';
  static String gameArticleRush([int? topicId]) => topicId == null
      ? '/games/article-rush'
      : '/games/article-rush?topicId=$topicId';
  static String gameFillBlank([int? topicId]) => topicId == null
      ? '/games/fill-blank'
      : '/games/fill-blank?topicId=$topicId';
  static String gameListenPick([int? topicId]) => topicId == null
      ? '/games/listen-pick'
      : '/games/listen-pick?topicId=$topicId';
  static String gameShadowing([int? topicId]) => topicId == null
      ? '/games/shadowing'
      : '/games/shadowing?topicId=$topicId';
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: AppRoutes.home,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return _AppShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.course,
                builder: (context, state) => const CourseScreen(),
                routes: [
                  GoRoute(
                    path: 'topic/:topicId',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) {
                      final topicId = int.parse(
                        state.pathParameters['topicId']!,
                      );
                      return TopicDetailScreen(topicId: topicId);
                    },
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.grammar,
                builder: (context, state) => const GrammarHubScreen(),
                routes: [
                  GoRoute(
                    path: ':chapterId',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) => GrammarChapterScreen(
                      chapterId: state.pathParameters['chapterId']!,
                    ),
                    routes: [
                      GoRoute(
                        path: 'quiz',
                        parentNavigatorKey: rootNavigatorKey,
                        builder: (context, state) => GrammarQuizScreen(
                          chapterId: state.pathParameters['chapterId']!,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.plan,
                builder: (context, state) => const PlanScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.settings,
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.study,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const StudyScreen(),
      ),
      GoRoute(
        path: AppRoutes.quiz,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final topicIdParam = state.uri.queryParameters['topicId'];
          final initialTopicId =
              topicIdParam != null ? int.tryParse(topicIdParam) : null;
          return QuizScreen(initialTopicId: initialTopicId);
        },
      ),
      GoRoute(
        path: AppRoutes.games,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final topicIdParam = state.uri.queryParameters['topicId'];
          final initialTopicId =
              topicIdParam != null ? int.tryParse(topicIdParam) : null;
          return GamesHubScreen(initialTopicId: initialTopicId);
        },
        routes: [
          GoRoute(
            path: 'sentence-builder',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) {
              final p = state.uri.queryParameters['topicId'];
              return SentenceBuilderScreen(
                topicId: p != null ? int.tryParse(p) : null,
              );
            },
          ),
          GoRoute(
            path: 'match-pairs',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) {
              final p = state.uri.queryParameters['topicId'];
              return MatchPairsScreen(
                topicId: p != null ? int.tryParse(p) : null,
              );
            },
          ),
          GoRoute(
            path: 'article-rush',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) {
              final p = state.uri.queryParameters['topicId'];
              return ArticleRushScreen(
                topicId: p != null ? int.tryParse(p) : null,
              );
            },
          ),
          GoRoute(
            path: 'fill-blank',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) {
              final p = state.uri.queryParameters['topicId'];
              return FillBlankScreen(
                topicId: p != null ? int.tryParse(p) : null,
              );
            },
          ),
          GoRoute(
            path: 'listen-pick',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) {
              final p = state.uri.queryParameters['topicId'];
              return ListenPickScreen(
                topicId: p != null ? int.tryParse(p) : null,
              );
            },
          ),
          GoRoute(
            path: 'shadowing',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) {
              final p = state.uri.queryParameters['topicId'];
              return ShadowingScreen(
                topicId: p != null ? int.tryParse(p) : null,
              );
            },
          ),
        ],
      ),
    ],
  );
});

class _AppShell extends StatelessWidget {
  const _AppShell({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _onDestinationSelected(int index) {
    HapticFeedback.selectionClick();
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final brand = Theme.of(context).extension<DeckBrandColors>() ??
        DeckBrandColors.light;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final navHorizontalMargin = screenWidth < 360 ? 8.0 : 14.0;
    final currentIndex = navigationShell.currentIndex;

    final items = [
      (
        label: 'Home',
        icon: Icons.home_outlined,
        selectedIcon: Icons.home_rounded,
        color: brand.heroPurple,
      ),
      (
        label: 'Course',
        icon: Icons.menu_book_outlined,
        selectedIcon: Icons.menu_book_rounded,
        color: brand.tileGreen,
      ),
      (
        label: 'Grammar',
        icon: Icons.auto_stories_outlined,
        selectedIcon: Icons.auto_stories_rounded,
        color: brand.tileYellow,
      ),
      (
        label: 'Plan',
        icon: Icons.calendar_month_outlined,
        selectedIcon: Icons.calendar_month_rounded,
        color: brand.tileCoral,
      ),
      (
        label: 'Settings',
        icon: Icons.tune_outlined,
        selectedIcon: Icons.tune_rounded,
        color: isDark ? const Color(0xFF5FA2FF) : const Color(0xFF3A86FF),
      ),
    ];

    final activeColor = items[currentIndex.clamp(0, items.length - 1)].color;

    return Scaffold(
      extendBody: true,
      body: navigationShell,
      bottomNavigationBar: SafeArea(
        minimum: EdgeInsets.fromLTRB(
          navHorizontalMargin,
          0,
          navHorizontalMargin,
          10,
        ),
        child: AnimatedContainer(
          key: const Key('bottom_nav_bar'),
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
          decoration: BoxDecoration(
            color: brand.cardSurface,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: activeColor.withValues(alpha: isDark ? 0.42 : 0.32),
              width: 1.4,
            ),
            boxShadow: [
              BoxShadow(
                color: activeColor.withValues(alpha: isDark ? 0.24 : 0.18),
                blurRadius: 22,
                offset: const Offset(0, 8),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.06),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.0,
              child: Row(
                children: [
                  for (var i = 0; i < items.length; i++)
                    Expanded(
                      child: _FancyNavItem(
                        label: items[i].label,
                        icon: items[i].icon,
                        selectedIcon: items[i].selectedIcon,
                        accentColor: items[i].color,
                        selected: currentIndex == i,
                        isDark: isDark,
                        mutedColor: brand.mutedText,
                        onTap: () => _onDestinationSelected(i),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FancyNavItem extends StatelessWidget {
  const _FancyNavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.accentColor,
    required this.selected,
    required this.isDark,
    required this.mutedColor,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final Color accentColor;
  final bool selected;
  final bool isDark;
  final Color mutedColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final gradientEnd = Color.lerp(
      accentColor,
      isDark ? Colors.white : Colors.black,
      0.16,
    )!;

    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        splashColor: accentColor.withValues(alpha: 0.18),
        highlightColor: accentColor.withValues(alpha: 0.08),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                padding: EdgeInsets.symmetric(
                  horizontal: selected ? 14 : 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  gradient: selected
                      ? LinearGradient(
                          colors: [accentColor, gradientEnd],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        )
                      : null,
                  color: selected
                      ? null
                      : accentColor.withValues(alpha: isDark ? 0.12 : 0.09),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: accentColor.withValues(alpha: 0.38),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : null,
                ),
                child: AnimatedScale(
                  scale: selected ? 1.08 : 1.0,
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutBack,
                  child: Icon(
                    selected ? selectedIcon : icon,
                    size: 21,
                    color: selected
                        ? Colors.white
                        : accentColor.withValues(alpha: isDark ? 0.85 : 0.78),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  letterSpacing: -0.2,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected ? accentColor : mutedColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
