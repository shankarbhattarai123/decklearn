import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../domain/games/game_generators.dart';
import '../common/shimmer_loading.dart';
import 'game_celebration_overlay.dart';
import 'game_session_helper.dart';

class ArticleRushScreen extends ConsumerStatefulWidget {
  const ArticleRushScreen({super.key, this.topicId});

  final int? topicId;

  @override
  ConsumerState<ArticleRushScreen> createState() => _ArticleRushScreenState();
}

class _ArticleRushScreenState extends ConsumerState<ArticleRushScreen> {
  static const int _roundSeconds = 60;

  bool _loading = true;
  int? _deckId;
  String? _topicTitle;
  List<ArticleRushQuestion> _questions = const [];
  int _index = 0;
  int _secondsLeft = _roundSeconds;
  Timer? _timer;
  DateTime? _startedAt;

  int _score = 0;
  int _answered = 0;
  int _combo = 0;
  int _bestCombo = 0;
  String? _feedbackText;
  bool? _lastCorrect;
  int _confettiCount = 0;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    _timer?.cancel();
    setState(() {
      _loading = true;
      _finished = false;
      _index = 0;
      _secondsLeft = _roundSeconds;
      _score = 0;
      _answered = 0;
      _combo = 0;
      _bestCombo = 0;
      _feedbackText = null;
      _lastCorrect = null;
    });

    final pool = await loadGamePool(ref, widget.topicId);
    if (!mounted) return;
    if (pool == null) {
      setState(() => _loading = false);
      return;
    }

    final generator = ref.read(gameGeneratorsProvider);
    final random = ref.read(randomProvider);
    final questions = generator.generateArticleRush(
      poolItems: pool.poolItems,
      allDeckItems: pool.allDeckItems,
      count: 40,
      random: random,
    );

    _startedAt = ref.read(clockProvider)();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _finished) return;
      if (_secondsLeft <= 1) {
        setState(() => _secondsLeft = 0);
        _finish();
      } else {
        setState(() => _secondsLeft--);
      }
    });

    setState(() {
      _deckId = pool.deck.id;
      _topicTitle = pool.topicTitle;
      _questions = questions;
      _loading = false;
    });
  }

  void _pick(String chosenArticle) {
    if (_finished || _questions.isEmpty) return;
    final q = _questions[_index];
    final correct = chosenArticle == q.article;

    _answered++;
    if (correct) {
      HapticFeedback.lightImpact();
      ref.read(soundEffectsServiceProvider).playCorrect();
      _score++;
      _combo++;
      if (_combo > _bestCombo) _bestCombo = _combo;
      if (_combo > 0 && _combo % 5 == 0) _confettiCount++;
      _feedbackText = '✓ ${q.article} ${q.noun}';
    } else {
      HapticFeedback.heavyImpact();
      ref.read(soundEffectsServiceProvider).playWrong();
      _combo = 0;
      _feedbackText = '✗ ${q.article} ${q.noun}';
    }
    _lastCorrect = correct;

    if (_index + 1 >= _questions.length) {
      _finish();
    } else {
      setState(() => _index++);
    }
  }

  Future<void> _finish() async {
    if (_finished) return;
    _timer?.cancel();
    setState(() {
      _finished = true;
      _confettiCount++;
    });
    if (_deckId != null && _startedAt != null && _answered > 0) {
      await recordGameSession(
        ref: ref,
        deckId: _deckId!,
        gameType: 'articleRush',
        startedAt: _startedAt!,
        totalQuestions: _answered,
        correctAnswers: _score,
        topicId: widget.topicId,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final articleColors = Theme.of(context).extension<DeckArticleColors>() ??
        DeckArticleColors.light;

    return ConfettiBurstOverlay(
      triggerCount: _confettiCount,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            _topicTitle != null
                ? 'Article Rush · $_topicTitle'
                : 'Article Rush',
          ),
          actions: [
            if (!_loading && !_finished)
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Chip(
                  avatar: Icon(
                    Icons.timer_outlined,
                    size: 16,
                    color: _secondsLeft <= 10 ? colorScheme.error : null,
                  ),
                  label: Text('${_secondsLeft}s'),
                ),
              ),
          ],
        ),
        body: SafeArea(
          child: _loading
              ? const FlashcardShimmer()
              : _questions.isEmpty
                  ? const Center(
                      child: Text('No nouns with der/die/das available.'),
                    )
                  : _finished
                      ? GameSummaryView(
                          title: 'Time’s Up!',
                          scoreLabel: '$_score / $_answered',
                          subtitle: _answered == 0
                              ? 'Try tapping der, die, or das quickly!'
                              : '${((_score / _answered) * 100).round()}% accuracy in ${_roundSeconds - _secondsLeft}s',
                          xpEarned: 40 + _score * 6,
                          bestCombo: _bestCombo,
                          onPlayAgain: _load,
                          onDone: () => context.pop(),
                        )
                      : Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: _secondsLeft / _roundSeconds,
                                  minHeight: 7,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Score: $_score',
                                    style: textTheme.titleMedium,
                                  ),
                                  if (_combo >= 2)
                                    Chip(
                                      avatar: const Icon(
                                        Icons.local_fire_department,
                                        size: 16,
                                      ),
                                      label: Text('${_combo}x Streak'),
                                    ),
                                ],
                              ),
                              Expanded(
                                child: Center(
                                  child: SingleChildScrollView(
                                    child: Card(
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 20,
                                          vertical: 28,
                                        ),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              'der / die / das ?',
                                              style: textTheme.labelMedium
                                                  ?.copyWith(
                                                color: colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                            ),
                                            const SizedBox(height: 12),
                                            Text(
                                              _questions[_index].noun,
                                              textAlign: TextAlign.center,
                                              style: textTheme.displaySmall
                                                  ?.copyWith(
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              _questions[_index].english,
                                              textAlign: TextAlign.center,
                                              style: textTheme.titleMedium
                                                  ?.copyWith(
                                                color: colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              SizedBox(
                                height: 28,
                                child: _feedbackText == null
                                    ? const SizedBox.shrink()
                                    : Center(
                                        child: Text(
                                          _feedbackText!,
                                          style:
                                              textTheme.titleSmall?.copyWith(
                                            color: _lastCorrect == true
                                                ? colorScheme.secondary
                                                : colorScheme.error,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: _ArticleButton(
                                      label: 'der',
                                      subtitle: 'masc.',
                                      color: articleColors.masculine,
                                      onTap: () => _pick('der'),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: _ArticleButton(
                                      label: 'die',
                                      subtitle: 'fem.',
                                      color: articleColors.feminine,
                                      onTap: () => _pick('die'),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: _ArticleButton(
                                      label: 'das',
                                      subtitle: 'neut.',
                                      color: articleColors.neuter,
                                      onTap: () => _pick('das'),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                            ],
                          ),
                        ),
        ),
      ),
    );
  }
}

class _ArticleButton extends StatelessWidget {
  const _ArticleButton({
    required this.label,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final String label;
  final String subtitle;
  final Color color;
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
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
          child: Column(
            children: [
              Text(
                label,
                style: textTheme.headlineSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                subtitle,
                style: textTheme.labelSmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
