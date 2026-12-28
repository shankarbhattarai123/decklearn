import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../domain/models/models.dart';
import '../../domain/scheduler/sm2_scheduler.dart';
import '../common/shimmer_loading.dart';
import 'study_controller.dart';

class StudyScreen extends ConsumerStatefulWidget {
  const StudyScreen({super.key});

  @override
  ConsumerState<StudyScreen> createState() => _StudyScreenState();
}

class _StudyScreenState extends ConsumerState<StudyScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flipController;
  late final Animation<double> _flipAnimation;

  @override
  void initState() {
    super.initState();
    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _flipAnimation = CurvedAnimation(
      parent: _flipController,
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _flipController.dispose();
    super.dispose();
  }

  void _syncFlipAnimation(bool isFlipped) {
    if (isFlipped && _flipController.status != AnimationStatus.forward &&
        _flipController.value != 1.0) {
      _flipController.forward();
    } else if (!isFlipped &&
        _flipController.status != AnimationStatus.reverse &&
        _flipController.value != 0.0) {
      _flipController.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final seedInit = ref.watch(seedInitProvider);
    if (seedInit.isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Study')),
        body: const FlashcardShimmer(),
      );
    }

    final sessionAsync = ref.watch(studySessionProvider);

    return sessionAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Study')),
        body: const FlashcardShimmer(),
      ),
      error: (err, _) => Scaffold(
        appBar: AppBar(title: const Text('Study')),
        body: Center(child: Text('Error loading study session: $err')),
      ),
      data: (session) {
        if (session == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Study')),
            body: const Center(
              child: Text('No deck available. Import a PDF to get started.'),
            ),
          );
        }

        _syncFlipAnimation(session.isFlipped);

        return Scaffold(
          appBar: AppBar(
            title: Text(
              session.isComplete
                  ? 'Session Complete'
                  : '${min(session.completedCount + 1, max(1, session.totalInitialCount))} / ${session.totalInitialCount}',
            ),
            actions: [
              if (session.canUndo)
                IconButton(
                  tooltip: 'Undo last rating',
                  icon: const Icon(Icons.undo),
                  onPressed: session.isBusy
                      ? null
                      : () => ref.read(studySessionProvider.notifier).undo(),
                ),
            ],
          ),
          body: SafeArea(
            child: session.isComplete
                ? _SessionCompleteView(
                    completedCount: session.completedCount,
                    totalCount: session.totalInitialCount,
                    onDone: () => context.pop(),
                  )
                : _ActiveStudyView(
                    session: session,
                    flipAnimation: _flipAnimation,
                    onFlip: () {
                      HapticFeedback.selectionClick();
                      ref.read(studySessionProvider.notifier).flip();
                    },
                    onRate: (rating) {
                      HapticFeedback.lightImpact();
                      ref.read(studySessionProvider.notifier).rate(rating);
                    },
                  ),
          ),
        );
      },
    );
  }
}

class _ActiveStudyView extends ConsumerStatefulWidget {
  const _ActiveStudyView({
    required this.session,
    required this.flipAnimation,
    required this.onFlip,
    required this.onRate,
  });

  final StudySessionState session;
  final Animation<double> flipAnimation;
  final VoidCallback onFlip;
  final ValueChanged<ReviewRating> onRate;

  @override
  ConsumerState<_ActiveStudyView> createState() => _ActiveStudyViewState();
}

class _ActiveStudyViewState extends ConsumerState<_ActiveStudyView> {
  Offset _dragOffset = Offset.zero;

  ReviewRating? get _pendingSwipeRating {
    if (!widget.session.isFlipped) return null;
    if (_dragOffset.dx.abs() >= _dragOffset.dy.abs()) {
      if (_dragOffset.dx > 60) return ReviewRating.good;
      if (_dragOffset.dx < -60) return ReviewRating.again;
    } else {
      if (_dragOffset.dy < -60) return ReviewRating.easy;
      if (_dragOffset.dy > 60) return ReviewRating.hard;
    }
    return null;
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (!widget.session.isFlipped || widget.session.isBusy) return;
    setState(() {
      _dragOffset += details.delta;
    });
  }

  void _onPanEnd(DragEndDetails details) {
    if (!widget.session.isFlipped || widget.session.isBusy) {
      setState(() => _dragOffset = Offset.zero);
      return;
    }
    final rating = _pendingSwipeRating;
    setState(() => _dragOffset = Offset.zero);
    if (rating != null) {
      widget.onRate(rating);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.session;
    final entry = session.currentCard!;
    final scheduler = ref.watch(schedulerProvider);
    final now = ref.watch(clockProvider)();
    final settings = ref.watch(appSettingsProvider).value ?? const AppSettings();
    final tts = ref.watch(ttsServiceProvider);
    final progress = session.totalInitialCount == 0
        ? 0.0
        : session.completedCount / session.totalInitialCount;
    final swipeRating = _pendingSwipeRating;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: GestureDetector(
              onTap: widget.onFlip,
              onPanUpdate: _onPanUpdate,
              onPanEnd: _onPanEnd,
              child: Transform.translate(
                offset: _dragOffset,
                child: Transform.rotate(
                  angle: (_dragOffset.dx / 600).clamp(-0.22, 0.22),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      AnimatedBuilder(
                        animation: widget.flipAnimation,
                        builder: (context, _) {
                          final angle = widget.flipAnimation.value * pi;
                          final showBack = angle > pi / 2;
                          return Transform(
                            alignment: Alignment.center,
                            transform: Matrix4.identity()
                              ..setEntry(3, 2, 0.001)
                              ..rotateY(angle),
                            child: showBack
                                ? Transform(
                                    alignment: Alignment.center,
                                    transform: Matrix4.identity()..rotateY(pi),
                                    child: _FlashcardBack(
                                      item: entry.item,
                                      schema: session.schema,
                                      onSpeak: () => tts.toggleSpeak(
                                        entry.item.displayFront,
                                        locale: session.schema.ttsLocale,
                                        rate: settings.ttsRate,
                                      ),
                                    ),
                                  )
                                : _FlashcardFront(
                                    item: entry.item,
                                    schema: session.schema,
                                    onSpeak: () => tts.toggleSpeak(
                                      entry.item.displayFront,
                                      locale: session.schema.ttsLocale,
                                      rate: settings.ttsRate,
                                    ),
                                  ),
                          );
                        },
                      ),
                      if (swipeRating != null)
                        Positioned(
                          top: 20,
                          left: 20,
                          right: 20,
                          child: Center(
                            child: _SwipeOverlayBadge(rating: swipeRating),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (!session.isFlipped)
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: widget.onFlip,
                child: const Text('Show Answer'),
              ),
            )
          else
            Column(
              children: [
                Text(
                  'Tip: Swipe right (Good) · left (Again) · up (Easy)',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: 8),
                _RatingBar(
                  currentState: entry.cardState,
                  scheduler: scheduler,
                  now: now,
                  disabled: session.isBusy,
                  onRate: widget.onRate,
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _SwipeOverlayBadge extends StatelessWidget {
  const _SwipeOverlayBadge({required this.rating});

  final ReviewRating rating;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (rating) {
      ReviewRating.again => ('AGAIN', const Color(0xFFE0523C)),
      ReviewRating.hard => ('HARD', const Color(0xFFE6A520)),
      ReviewRating.good => ('GOOD', const Color(0xFF2B6A4D)),
      ReviewRating.easy => ('EASY', const Color(0xFF7A63C9)),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.35),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.2,
            ),
      ),
    );
  }
}

class _FlashcardFront extends StatelessWidget {
  const _FlashcardFront({
    required this.item,
    required this.schema,
    required this.onSpeak,
  });

  final Item item;
  final DeckSchema schema;
  final VoidCallback onSpeak;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final articleColor = _articleColor(context, item.article);

    return Card(
      child: SizedBox(
        width: double.infinity,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
              Text(
                schema.frontLabel,
                style: textTheme.labelMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              if (item.article != null && item.article!.isNotEmpty) ...[
                Semantics(
                  label: 'Article ${item.article}',
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: articleColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: articleColor.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Text(
                      item.article!,
                      style: textTheme.titleMedium?.copyWith(
                        color: articleColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Text(
                item.front,
                textAlign: TextAlign.center,
                style: textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 14),
              IconButton.filledTonal(
                tooltip: 'Listen',
                onPressed: onSpeak,
                icon: const Icon(Icons.volume_up_rounded),
              ),
              const SizedBox(height: 16),
              Text(
                'Tap card to reveal',
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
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

class _FlashcardBack extends StatelessWidget {
  const _FlashcardBack({
    required this.item,
    required this.schema,
    required this.onSpeak,
  });

  final Item item;
  final DeckSchema schema;
  final VoidCallback onSpeak;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final articleColor = _articleColor(context, item.article);

    return Card(
      child: SizedBox(
        width: double.infinity,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (item.article != null && item.article!.isNotEmpty)
                  Text(
                    '${item.article} ${item.front}',
                    textAlign: TextAlign.center,
                    style: textTheme.titleLarge?.copyWith(
                      color: articleColor,
                      fontWeight: FontWeight.w600,
                    ),
                  )
                else
                  Text(
                    item.front,
                    textAlign: TextAlign.center,
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                const SizedBox(height: 12),
                const Divider(),
                const SizedBox(height: 12),
                Text(
                  schema.backLabel,
                  style: textTheme.labelMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  item.back,
                  textAlign: TextAlign.center,
                  style: textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (item.plural != null && item.plural!.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    'Plural: ${item.plural}',
                    style: textTheme.bodyLarge,
                  ),
                ],
                if (item.pronunciation != null &&
                    item.pronunciation!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    item.pronunciation!,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                IconButton.outlined(
                  tooltip: 'Play pronunciation',
                  onPressed: onSpeak,
                  icon: const Icon(Icons.volume_up_outlined),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RatingBar extends StatelessWidget {
  const _RatingBar({
    required this.currentState,
    required this.scheduler,
    required this.now,
    required this.disabled,
    required this.onRate,
  });

  final CardState currentState;
  final Sm2Scheduler scheduler;
  final DateTime now;
  final bool disabled;
  final ValueChanged<ReviewRating> onRate;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final buttons = [
      (ReviewRating.again, colorScheme.errorContainer, colorScheme.onErrorContainer),
      (ReviewRating.hard, colorScheme.tertiaryContainer, colorScheme.onTertiaryContainer),
      (ReviewRating.good, colorScheme.primaryContainer, colorScheme.onPrimaryContainer),
      (ReviewRating.easy, colorScheme.secondaryContainer, colorScheme.onSecondaryContainer),
    ];

    return Row(
      children: [
        for (var i = 0; i < buttons.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: _RatingButton(
              rating: buttons[i].$1,
              intervalLabel: scheduler.previewIntervalLabel(
                currentState,
                buttons[i].$1,
                now,
              ),
              backgroundColor: buttons[i].$2,
              foregroundColor: buttons[i].$3,
              disabled: disabled,
              onPressed: () => onRate(buttons[i].$1),
            ),
          ),
        ],
      ],
    );
  }
}

class _RatingButton extends StatelessWidget {
  const _RatingButton({
    required this.rating,
    required this.intervalLabel,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.disabled,
    required this.onPressed,
  });

  final ReviewRating rating;
  final String intervalLabel;
  final Color backgroundColor;
  final Color foregroundColor;
  final bool disabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.tonal(
      style: FilledButton.styleFrom(
        backgroundColor: backgroundColor,
        foregroundColor: foregroundColor,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
        minimumSize: const Size(0, 56),
      ),
      onPressed: disabled ? null : onPressed,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            rating.label,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 2),
          Text(
            intervalLabel,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: foregroundColor,
                ),
          ),
        ],
      ),
    );
  }
}

class _SessionCompleteView extends StatelessWidget {
  const _SessionCompleteView({
    required this.completedCount,
    required this.totalCount,
    required this.onDone,
  });

  final int completedCount;
  final int totalCount;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.check_circle_outline,
              size: 64,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text('All caught up!', style: textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(
              totalCount == 0
                  ? 'No cards are due right now.'
                  : 'You reviewed $completedCount cards in this session.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: onDone,
              child: const Text('Back to Home'),
            ),
          ],
        ),
      ),
    );
  }
}

Color _articleColor(BuildContext context, String? article) {
  final articleColors =
      Theme.of(context).extension<DeckArticleColors>() ?? DeckArticleColors.light;
  return switch (article?.toLowerCase()) {
    'der' => articleColors.masculine,
    'die' => articleColors.feminine,
    'das' => articleColors.neuter,
    _ => Theme.of(context).colorScheme.primary,
  };
}
