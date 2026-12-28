import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../domain/models/grammar.dart';
import '../common/shimmer_loading.dart';
import '../games/game_celebration_overlay.dart';
import '../games/game_session_helper.dart';

class GrammarQuizScreen extends ConsumerStatefulWidget {
  const GrammarQuizScreen({super.key, required this.chapterId});

  final String chapterId;

  @override
  ConsumerState<GrammarQuizScreen> createState() => _GrammarQuizScreenState();
}

class _GrammarQuizScreenState extends ConsumerState<GrammarQuizScreen> {
  bool _loading = true;
  GrammarChapter? _chapter;
  List<GrammarQuizQuestion> _questions = const [];
  int _index = 0;
  int? _selectedOptionIdx;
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
      _selectedOptionIdx = null;
      _correctCount = 0;
      _combo = 0;
      _bestCombo = 0;
    });

    final chapter =
        await ref.read(grammarRepositoryProvider).getChapterById(widget.chapterId);
    if (!mounted) return;
    final questions = List<GrammarQuizQuestion>.of(chapter?.quiz ?? const [])
      ..shuffle(ref.read(randomProvider));

    setState(() {
      _chapter = chapter;
      _questions = questions;
      _startedAt = ref.read(clockProvider)();
      _loading = false;
    });
  }

  GrammarQuizQuestion get _current => _questions[_index];

  void _choose(int optionIdx) {
    if (_selectedOptionIdx != null) return;
    final correct = optionIdx == _current.correctIndex;
    if (correct) {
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
    setState(() => _selectedOptionIdx = optionIdx);
  }

  Future<void> _next() async {
    if (_index + 1 >= _questions.length) {
      setState(() {
        _finished = true;
        _confettiCount++;
      });
      final activeDeck = ref.read(activeDeckProvider).value;
      if (activeDeck != null && _startedAt != null) {
        await recordGameSession(
          ref: ref,
          deckId: activeDeck.id,
          gameType: 'grammarQuiz',
          startedAt: _startedAt!,
          totalQuestions: _questions.length,
          correctAnswers: _correctCount,
        );
      }
      return;
    }
    setState(() {
      _index++;
      _selectedOptionIdx = null;
    });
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
            _chapter == null
                ? 'Grammar Practice'
                : _finished
                    ? 'Grammar Summary'
                    : '${_chapter!.title} (${_index + 1}/${_questions.length})',
          ),
        ),
        body: SafeArea(
          child: _loading
              ? const QuizShimmer()
              : _questions.isEmpty
                  ? const Center(
                      child: Text('No practice questions for this chapter.'),
                    )
                  : _finished
                      ? GameSummaryView(
                          title: 'Grammar Mastered!',
                          scoreLabel: '$_correctCount / ${_questions.length}',
                          subtitle: _chapter?.title ?? 'German A1 Grammar',
                          xpEarned: 40 + _correctCount * 10,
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
                                  value: (_index +
                                          (_selectedOptionIdx != null ? 1 : 0)) /
                                      _questions.length,
                                  minHeight: 7,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(20),
                                  child: Text(
                                    _current.prompt,
                                    textAlign: TextAlign.center,
                                    style: textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Expanded(
                                child: ListView.separated(
                                  itemCount: _current.options.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: 10),
                                  itemBuilder: (context, idx) {
                                    final option = _current.options[idx];
                                    final answered = _selectedOptionIdx != null;
                                    final isSelected =
                                        _selectedOptionIdx == idx;
                                    final isCorrect =
                                        idx == _current.correctIndex;

                                    final Color bg;
                                    final Color fg;
                                    final Color border;
                                    if (answered) {
                                      if (isCorrect) {
                                        bg = colorScheme.secondary;
                                        fg = Colors.white;
                                        border = colorScheme.secondary;
                                      } else if (isSelected) {
                                        bg = colorScheme.error;
                                        fg = Colors.white;
                                        border = colorScheme.error;
                                      } else {
                                        bg = colorScheme.surfaceContainer;
                                        fg = colorScheme.onSurfaceVariant;
                                        border = colorScheme.outlineVariant;
                                      }
                                    } else {
                                      bg = colorScheme.surfaceContainer;
                                      fg = colorScheme.onSurface;
                                      border = colorScheme.outlineVariant;
                                    }

                                    return FilledButton.tonal(
                                      style: FilledButton.styleFrom(
                                        backgroundColor: bg,
                                        foregroundColor: fg,
                                        disabledBackgroundColor: bg,
                                        disabledForegroundColor: fg,
                                        side: BorderSide(color: border),
                                        alignment: Alignment.centerLeft,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 18,
                                          vertical: 15,
                                        ),
                                      ),
                                      onPressed: answered
                                          ? null
                                          : () => _choose(idx),
                                      child: Text(
                                        option,
                                        style: textTheme.bodyLarge?.copyWith(
                                          color: fg,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                              if (_selectedOptionIdx != null) ...[
                                const SizedBox(height: 10),
                                Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: _selectedOptionIdx ==
                                            _current.correctIndex
                                        ? colorScheme.secondaryContainer
                                        : colorScheme.errorContainer,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Text(
                                    _current.explanation,
                                    style: textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: _selectedOptionIdx ==
                                              _current.correctIndex
                                          ? colorScheme.onSecondaryContainer
                                          : colorScheme.onErrorContainer,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                FilledButton(
                                  onPressed: _next,
                                  child: Text(
                                    _index + 1 >= _questions.length
                                        ? 'Finish'
                                        : 'Next Question',
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
        ),
      ),
    );
  }
}
