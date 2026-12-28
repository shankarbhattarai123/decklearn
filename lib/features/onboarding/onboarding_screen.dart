import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme.dart';
import '../../core/constants.dart';

/// 3-slide onboarding experience shown on first app launch.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.onFinished,
  });

  final VoidCallback onFinished;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const int _pageCount = 3;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextPage() {
    HapticFeedback.selectionClick();
    if (_currentPage < _pageCount - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 360),
        curve: Curves.easeOutCubic,
      );
    } else {
      widget.onFinished();
    }
  }

  void _skip() {
    HapticFeedback.lightImpact();
    widget.onFinished();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = theme.extension<DeckBrandColors>() ?? DeckBrandColors.light;
    final isDark = theme.brightness == Brightness.dark;

    final slides = [
      _OnboardingSlideData(
        accent: brand.heroPurple,
        secondaryAccent: brand.tileCoral,
        eyebrow: 'GERMAN A1 → C2',
        title: 'Master German,\nStep by Step',
        subtitle:
            'Explore 6,700+ curated words, real-world phrases, and 69 structured grammar chapters — all ready offline.',
        chips: const ['6 CEFR Levels', 'Smart SM-2', '100% Offline'],
        illustrationBuilder: (compact) => _FannedCardsHero(
          brand: brand,
          isDark: isDark,
          compact: compact,
        ),
      ),
      _OnboardingSlideData(
        accent: brand.tileGreen,
        secondaryAccent: brand.heroPurple,
        eyebrow: 'CLEAR PRONUNCIATION',
        title: 'Hear Every Word\nNaturally',
        subtitle:
            'Download crystal-clear German voice packs per level and train your ear at a comfortable learner pace.',
        chips: const ['Clear Pace', 'Per-Level Packs', 'Listen & Pick'],
        illustrationBuilder: (compact) => _AudioWaveHero(
          brand: brand,
          isDark: isDark,
          compact: compact,
        ),
      ),
      _OnboardingSlideData(
        accent: brand.tileCoral,
        secondaryAccent: brand.tileYellow,
        eyebrow: 'INTERACTIVE LEARNING',
        title: 'Play, Quiz &\nBuild Fluency',
        subtitle:
            'Practice with 6 mini-games, 6-option quizzes, unlimited live sentences, and a personalized 30-day plan.',
        chips: const ['6 Mini-Games', 'Live Sentences', '30-Day Plan'],
        illustrationBuilder: (compact) => _GamesAndPlanHero(
          brand: brand,
          isDark: isDark,
          compact: compact,
        ),
      ),
    ];

    final activeSlide = slides[_currentPage];
    final isLastPage = _currentPage == _pageCount - 1;

    return Scaffold(
      key: const Key('onboarding_screen'),
      backgroundColor: brand.canvas,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isShort = constraints.maxHeight < 520;
            return Column(
              children: [
                // Top bar: brand pill + Skip button
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    isShort ? 8 : 14,
                    12,
                    isShort ? 4 : 8,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: activeSlide.accent.withValues(
                              alpha: isDark ? 0.22 : 0.12,
                            ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.style_rounded,
                                size: 16,
                                color: activeSlide.accent,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  kAppName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: activeSlide.accent,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      AnimatedOpacity(
                        opacity: isLastPage ? 0.0 : 1.0,
                        duration: const Duration(milliseconds: 200),
                        child: IgnorePointer(
                          ignoring: isLastPage,
                          child: TextButton(
                            key: const Key('onboarding_skip_btn'),
                            onPressed: _skip,
                            child: Text(
                              'Skip',
                              maxLines: 1,
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: brand.mutedText,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Swipeable 3-slide PageView
                Expanded(
                  child: PageView.builder(
                    key: const Key('onboarding_page_view'),
                    controller: _pageController,
                    physics: const BouncingScrollPhysics(),
                    itemCount: slides.length,
                    onPageChanged: (index) {
                      setState(() => _currentPage = index);
                    },
                    itemBuilder: (context, index) {
                      final slide = slides[index];
                      return _OnboardingSlideView(
                        slide: slide,
                        brand: brand,
                        isDark: isDark,
                        compact: isShort,
                      );
                    },
                  ),
                ),

                // Bottom controls: animated dot indicators + Next / Get Started CTA
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    24,
                    isShort ? 8 : 14,
                    24,
                    isShort ? 12 : 22,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Page indicator dots
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(_pageCount, (index) {
                          final selected = index == _currentPage;
                          return GestureDetector(
                            onTap: () {
                              _pageController.animateToPage(
                                index,
                                duration: const Duration(milliseconds: 320),
                                curve: Curves.easeOutCubic,
                              );
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 260),
                              curve: Curves.easeOutCubic,
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              height: 8,
                              width: selected ? 28 : 8,
                              decoration: BoxDecoration(
                                color: selected
                                    ? activeSlide.accent
                                    : brand.mutedText.withValues(alpha: 0.28),
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          );
                        }),
                      ),
                      SizedBox(height: isShort ? 12 : 20),

                      // Primary CTA pill button
                      SizedBox(
                        width: double.infinity,
                        height: isShort ? 48 : 56,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 280),
                          decoration: BoxDecoration(
                            color: activeSlide.accent,
                            borderRadius: BorderRadius.circular(28),
                            boxShadow: [
                              BoxShadow(
                                color:
                                    activeSlide.accent.withValues(alpha: 0.34),
                                blurRadius: 18,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              key: const Key('onboarding_next_btn'),
                              borderRadius: BorderRadius.circular(28),
                              onTap: _nextPage,
                              child: Center(
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      isLastPage ? 'Get Started' : 'Next',
                                      style:
                                          theme.textTheme.titleMedium?.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Icon(
                                      isLastPage
                                          ? Icons.auto_awesome_rounded
                                          : Icons.arrow_forward_rounded,
                                      color: Colors.white,
                                      size: 20,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _OnboardingSlideData {
  const _OnboardingSlideData({
    required this.accent,
    required this.secondaryAccent,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.chips,
    required this.illustrationBuilder,
  });

  final Color accent;
  final Color secondaryAccent;
  final String eyebrow;
  final String title;
  final String subtitle;
  final List<String> chips;
  final Widget Function(bool compact) illustrationBuilder;
}

class _OnboardingSlideView extends StatelessWidget {
  const _OnboardingSlideView({
    required this.slide,
    required this.brand,
    required this.isDark,
    required this.compact,
  });

  final _OnboardingSlideData slide;
  final DeckBrandColors brand;
  final bool isDark;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.symmetric(
        horizontal: 24,
        vertical: compact ? 6 : 12,
      ),
      child: Column(
        children: [
          // Hero visual illustration (decorative graphic: clamp text scaling)
          MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.0,
            child: slide.illustrationBuilder(compact),
          ),
          SizedBox(height: compact ? 14 : 26),

          // Eyebrow badge
          Text(
            slide.eyebrow,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelMedium?.copyWith(
              color: slide.accent,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
          SizedBox(height: compact ? 6 : 10),

          // Headline
          Text(
            slide.title,
            textAlign: TextAlign.center,
            style: (compact
                    ? theme.textTheme.headlineSmall
                    : theme.textTheme.headlineMedium)
                ?.copyWith(
              fontWeight: FontWeight.w800,
              height: 1.18,
              color: brand.ink,
            ),
          ),
          SizedBox(height: compact ? 8 : 12),

          // Description
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Text(
              slide.subtitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: brand.mutedText,
                height: 1.5,
              ),
            ),
          ),
          SizedBox(height: compact ? 12 : 20),

          // Feature chips
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              for (final chip in slide.chips)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: brand.cardSurface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: slide.accent.withValues(alpha: isDark ? 0.35 : 0.24),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.check_circle_rounded,
                        size: 14,
                        color: slide.accent,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          chip,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: brand.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Slide 1 Hero: Fanned flashcards echoing the DeckLearn app icon + CEFR pills.
class _FannedCardsHero extends StatelessWidget {
  const _FannedCardsHero({
    required this.brand,
    required this.isDark,
    required this.compact,
  });

  final DeckBrandColors brand;
  final bool isDark;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final boxHeight = compact ? 155.0 : 230.0;
    final cardW = compact ? 124.0 : 156.0;
    final cardH = compact ? 124.0 : 168.0;

    return Container(
      height: boxHeight,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            brand.heroPurple,
            Color.lerp(brand.heroPurple, const Color(0xFF4C2FD6), 0.55)!,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: brand.heroPurple.withValues(alpha: isDark ? 0.35 : 0.28),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Back-left coral card
          Transform.translate(
            offset: Offset(compact ? -22 : -30, 6),
            child: Transform.rotate(
              angle: -14 * math.pi / 180,
              child: Container(
                width: cardW,
                height: cardH,
                decoration: BoxDecoration(
                  color: brand.tileCoral,
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          ),
          // Back-right amber card
          Transform.translate(
            offset: Offset(compact ? 22 : 30, 4),
            child: Transform.rotate(
              angle: 13 * math.pi / 180,
              child: Container(
                width: cardW,
                height: cardH,
                decoration: BoxDecoration(
                  color: brand.tileYellow,
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          ),
          // Front cream card
          Transform.rotate(
            angle: 3 * math.pi / 180,
            child: Container(
              width: cardW,
              height: cardH,
              padding: EdgeInsets.all(compact ? 10 : 14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFCF5),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.16),
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: brand.heroPurple.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'A1 → C2',
                      style: TextStyle(
                        color: brand.heroPurple,
                        fontWeight: FontWeight.w800,
                        fontSize: compact ? 10 : 11,
                      ),
                    ),
                  ),
                  SizedBox(height: compact ? 6 : 10),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'der Anfang',
                      maxLines: 1,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: const Color(0xFF1A1916),
                        fontWeight: FontWeight.w800,
                        fontSize: compact ? 14 : 17,
                      ),
                    ),
                  ),
                  const SizedBox(height: 3),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'the beginning',
                      maxLines: 1,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: const Color(0xFF6B655D),
                        fontWeight: FontWeight.w500,
                        fontSize: compact ? 11 : 12.5,
                      ),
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
}

/// Slide 2 Hero: Clear German audio card with stylized soundwave bars.
class _AudioWaveHero extends StatelessWidget {
  const _AudioWaveHero({
    required this.brand,
    required this.isDark,
    required this.compact,
  });

  final DeckBrandColors brand;
  final bool isDark;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final boxHeight = compact ? 155.0 : 230.0;
    final barHeights = compact
        ? const [16.0, 32.0, 22.0, 40.0, 26.0, 36.0, 18.0]
        : const [22.0, 44.0, 30.0, 56.0, 36.0, 48.0, 24.0];

    return Container(
      height: boxHeight,
      width: double.infinity,
      padding: EdgeInsets.all(compact ? 14 : 22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            brand.tileGreen,
            Color.lerp(brand.tileGreen, const Color(0xFF1D4E3B), 0.5)!,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: brand.tileGreen.withValues(alpha: isDark ? 0.35 : 0.26),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 14 : 18,
            vertical: compact ? 10 : 14,
          ),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFCF5),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.14),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: brand.tileGreen.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.volume_up_rounded,
                      color: brand.tileGreen,
                      size: compact ? 18 : 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      for (final h in barHeights)
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 2.5),
                          width: 5,
                          height: h,
                          decoration: BoxDecoration(
                            color: brand.tileGreen,
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
              SizedBox(height: compact ? 6 : 10),
              Text(
                'Guten Morgen! · Good morning!',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: const Color(0xFF1A1916),
                  fontWeight: FontWeight.w700,
                  fontSize: compact ? 12 : 13.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Slide 3 Hero: Mini-games, quiz & 30-day study plan showcase.
class _GamesAndPlanHero extends StatelessWidget {
  const _GamesAndPlanHero({
    required this.brand,
    required this.isDark,
    required this.compact,
  });

  final DeckBrandColors brand;
  final bool isDark;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final boxHeight = compact ? 155.0 : 230.0;

    return Container(
      height: boxHeight,
      width: double.infinity,
      padding: EdgeInsets.all(compact ? 14 : 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            brand.tileCoral,
            Color.lerp(brand.tileCoral, brand.tileYellow, 0.45)!,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: brand.tileCoral.withValues(alpha: isDark ? 0.35 : 0.28),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _MiniShowcaseTile(
                  icon: Icons.extension_rounded,
                  label: '6 Games',
                  color: brand.heroPurple,
                  compact: compact,
                ),
                SizedBox(width: compact ? 10 : 14),
                _MiniShowcaseTile(
                  icon: Icons.quiz_rounded,
                  label: '6-Option Quiz',
                  color: brand.tileGreen,
                  compact: compact,
                ),
              ],
            ),
            SizedBox(height: compact ? 8 : 12),
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 12 : 16,
                vertical: compact ? 7 : 10,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFCF5),
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.local_fire_department_rounded,
                    color: brand.tileCoral,
                    size: compact ? 18 : 22,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '30-Day Plan · Daily Quests · XP',
                    style: TextStyle(
                      color: const Color(0xFF1A1916),
                      fontWeight: FontWeight.w700,
                      fontSize: compact ? 11.5 : 13,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniShowcaseTile extends StatelessWidget {
  const _MiniShowcaseTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.compact,
  });

  final IconData icon;
  final String label;
  final Color color;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 12 : 16,
        vertical: compact ? 10 : 14,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFCF5),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: compact ? 22 : 28),
          SizedBox(height: compact ? 4 : 6),
          Text(
            label,
            style: TextStyle(
              color: const Color(0xFF1A1916),
              fontWeight: FontWeight.w700,
              fontSize: compact ? 11.5 : 12.5,
            ),
          ),
        ],
      ),
    );
  }
}
