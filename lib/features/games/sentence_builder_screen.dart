import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../data/seed/seed_loader.dart';
import '../../domain/games/game_generators.dart';
import '../common/shimmer_loading.dart';
import 'game_celebration_overlay.dart';
import 'game_session_helper.dart';

class SentenceBuilderScreen extends ConsumerStatefulWidget {
  const SentenceBuilderScreen({super.key, this.topicId});

  final int? topicId;

  @override
  ConsumerState<SentenceBuilderScreen> createState() =>
      _SentenceBuilderScreenState();
}

class _SentenceBuilderScreenState extends ConsumerState<SentenceBuilderScreen> {
  bool _loading = true;
  int? _deckId;
  String? _frontLocale;
  String? _topicTitle;
  List<SentencePuzzle> _puzzles = const [];
  int _index = 0;
  final List<int> _pickedIndices = [];
  bool _checked = false;
  bool _lastCorrect = false;
  int _correctCount = 0;
  int _combo = 0;
  int _bestCombo = 0;
  int _confettiCount = 0;
  bool _finished = false;
  DateTime? _startedAt;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _finished = false;
      _index = 0;
      _pickedIndices.clear();
      _checked = false;
      _correctCount = 0;
      _combo = 0;
      _bestCombo = 0;
    });

    final pool = await loadGamePool(ref, widget.topicId);
    if (!mounted) return;
    if (pool == null) {
      setState(() => _loading = false);
      return;
    }

    final generator = ref.read(gameGeneratorsProvider);
    final random = ref.read(randomProvider);
    final puzzles = generator.generateSentencePuzzles(
      poolItems: pool.poolItems,
      allDeckItems: pool.allDeckItems,
      count: 8,
      levelCode: SeedLoader.levelCodeForDeck(pool.deck),
      random: random,
    );

    setState(() {
      _deckId = pool.deck.id;
      _frontLocale = pool.deck.schema.ttsLocale;
      _topicTitle = pool.topicTitle;
      _puzzles = puzzles;
      _startedAt = ref.read(clockProvider)();
      _loading = false;
    });
  }

  SentencePuzzle get _current => _puzzles[_index];

  void _tapBankToken(int tokenIdx) {
    if (_checked || _pickedIndices.contains(tokenIdx)) return;
    HapticFeedback.selectionClick();
    setState(() => _pickedIndices.add(tokenIdx));
  }

  void _tapAnswerToken(int positionInAnswer) {
    if (_checked) return;
    HapticFeedback.selectionClick();
    setState(() => _pickedIndices.removeAt(positionInAnswer));
  }

  void _checkAnswer() {
    if (_checked || _pickedIndices.isEmpty) return;
    final selected =
        _pickedIndices.map((i) => _current.shuffledTokens[i]).toList();
    final solved = _current.isSolved(selected);

    if (solved) {
      HapticFeedback.lightImpact();
      ref.read(soundEffectsServiceProvider).playCorrect();
      _correctCount++;
      _combo++;
      if (_combo > _bestCombo) _bestCombo = _combo;
      if (_combo >= 3) _confettiCount++;
    } else {
      HapticFeedback.heavyImpact();
      ref.read(soundEffectsServiceProvider).playWrong();
      _combo = 0;
    }

    setState(() {
      _checked = true;
      _lastCorrect = solved;
    });
  }

  Future<void> _next() async {
    if (_index + 1 >= _puzzles.length) {
      setState(() {
        _finished = true;
        _confettiCount++;
      });
      if (_deckId != null && _startedAt != null) {
        await recordGameSession(
          ref: ref,
          deckId: _deckId!,
          gameType: 'sentenceBuilder',
          startedAt: _startedAt!,
          totalQuestions: _puzzles.length,
          correctAnswers: _correctCount,
          topicId: widget.topicId,
        );
      }
      return;
    }
    setState(() {
      _index++;
      _pickedIndices.clear();
      _checked = false;
      _lastCorrect = false;
    });
  }

  void _speakCurrent() {
    final settings = ref.read(appSettingsProvider).value;
    ref.read(ttsServiceProvider).speak(
          _current.item.front,
          locale: _frontLocale ?? 'de-DE',
          rate: settings?.ttsRate ?? 1.0,
        );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return ConfettiBurstOverlay(
      triggerCount: _confettiCount,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            _topicTitle != null
                ? 'Sentence Builder · $_topicTitle'
                : 'Sentence Builder',
          ),
          actions: [
            if (!_loading && !_finished && _combo >= 2)
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Chip(
                  avatar: const Icon(Icons.local_fire_department, size: 16),
                  label: Text('${_combo}x'),
                ),
              ),
          ],
        ),
        body: SafeArea(
          child: _loading
              ? const QuizShimmer()
              : _puzzles.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text('No example sentences available yet.'),
                      ),
                    )
                  : _finished
                      ? GameSummaryView(
                          title: 'Sentences Built!',
                          scoreLabel: '$_correctCount / ${_puzzles.length}',
                          subtitle:
                              'Great work practicing real German sentence order.',
                          xpEarned: 40 + _correctCount * 10,
                          bestCombo: _bestCombo,
                          onPlayAgain: _load,
                          onDone: () => context.pop(),
                        )
                      : ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: (_index + (_checked ? 1 : 0)) /
                                    _puzzles.length,
                                minHeight: 7,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Sentence ${_index + 1} of ${_puzzles.length}',
                              style: textTheme.labelMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(18),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Translate into German:',
                                      style: textTheme.labelMedium?.copyWith(
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      _current.item.back,
                                      style: textTheme.titleLarge,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text('Your sentence', style: textTheme.titleSmall),
                            const SizedBox(height: 8),
                            Container(
                              constraints: const BoxConstraints(minHeight: 84),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: colorScheme.surfaceContainer,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: _checked
                                      ? (_lastCorrect
                                          ? colorScheme.secondary
                                          : colorScheme.error)
                                      : colorScheme.outlineVariant,
                                  width: _checked ? 2 : 1,
                                ),
                              ),
                              child: _pickedIndices.isEmpty
                                  ? Center(
                                      child: Text(
                                        'Tap words below in order...',
                                        style: textTheme.bodyMedium?.copyWith(
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    )
                                  : Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: [
                                        for (var pos = 0;
                                            pos < _pickedIndices.length;
                                            pos++)
                                          InputChip(
                                            label: Text(
                                              _current.shuffledTokens[
                                                  _pickedIndices[pos]],
                                            ),
                                            onPressed: _checked
                                                ? null
                                                : () => _tapAnswerToken(pos),
                                          ),
                                      ],
                                    ),
                            ),
                            const SizedBox(height: 16),
                            Text('Word bank', style: textTheme.titleSmall),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (var i = 0;
                                    i < _current.shuffledTokens.length;
                                    i++)
                                  ActionChip(
                                    label: Text(_current.shuffledTokens[i]),
                                    backgroundColor: _pickedIndices.contains(i)
                                        ? colorScheme.surfaceContainerHighest
                                            .withValues(alpha: 0.4)
                                        : colorScheme.surfaceContainer,
                                    onPressed: _checked ||
                                            _pickedIndices.contains(i)
                                        ? null
                                        : () => _tapBankToken(i),
                                  ),
                              ],
                            ),
                            if (_checked) ...[
                              const SizedBox(height: 16),
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: _lastCorrect
                                      ? colorScheme.secondaryContainer
                                      : colorScheme.errorContainer,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      _lastCorrect
                                          ? Icons.check_circle_outline
                                          : Icons.cancel_outlined,
                                      color: _lastCorrect
                                          ? colorScheme.onSecondaryContainer
                                          : colorScheme.onErrorContainer,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        _lastCorrect
                                            ? 'Perfect! ${_current.item.front}'
                                            : 'Correct: ${_current.item.front}',
                                        style: textTheme.bodyMedium?.copyWith(
                                          fontWeight: FontWeight.w600,
                                          color: _lastCorrect
                                              ? colorScheme.onSecondaryContainer
                                              : colorScheme.onErrorContainer,
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Listen',
                                      onPressed: _speakCurrent,
                                      icon: const Icon(Icons.volume_up),
                                    ),
                                  ],
                                ),
                              ),
                              if (_current.explanation != null &&
                                  _current.explanation!.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: colorScheme.surfaceContainer,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: colorScheme.outlineVariant,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.auto_stories_outlined,
                                            size: 16,
                                            color: colorScheme.primary,
                                          ),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Text(
                                              _current.ruleTitle ??
                                                  'Sentence Grammar Rule',
                                              style: textTheme.labelLarge
                                                  ?.copyWith(
                                                color: colorScheme.primary,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (_current.structure != null &&
                                          _current.structure!.isNotEmpty) ...[
                                        const SizedBox(height: 8),
                                        Container(
                                          width: double.infinity,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: colorScheme
                                                .surfaceContainerHighest,
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            _current.structure!,
                                            style: textTheme.labelMedium
                                                ?.copyWith(
                                              fontWeight: FontWeight.w600,
                                              color: colorScheme.onSurface,
                                            ),
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: 8),
                                      Text(
                                        _current.explanation!,
                                        style: textTheme.bodySmall?.copyWith(
                                          color: colorScheme.onSurfaceVariant,
                                          height: 1.45,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                            const SizedBox(height: 20),
                            if (!_checked)
                              Row(
                                children: [
                                  OutlinedButton(
                                    onPressed: _pickedIndices.isEmpty
                                        ? null
                                        : () => setState(
                                            () => _pickedIndices.clear()),
                                    child: const Text('Clear'),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: FilledButton(
                                      onPressed: _pickedIndices.length ==
                                              _current.shuffledTokens.length
                                          ? _checkAnswer
                                          : null,
                                      child: const Text('Check Sentence'),
                                    ),
                                  ),
                                ],
                              )
                            else
                              FilledButton(
                                onPressed: _next,
                                child: Text(
                                  _index + 1 >= _puzzles.length
                                      ? 'Finish'
                                      : 'Next Sentence',
                                ),
                              ),
                          ],
                        ),
        ),
      ),
    );
  }
}
