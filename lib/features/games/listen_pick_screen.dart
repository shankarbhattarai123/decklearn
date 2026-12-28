import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../domain/games/game_generators.dart';
import '../common/shimmer_loading.dart';
import 'game_celebration_overlay.dart';
import 'game_session_helper.dart';

class ListenPickScreen extends ConsumerStatefulWidget {
  const ListenPickScreen({super.key, this.topicId});

  final int? topicId;

  @override
  ConsumerState<ListenPickScreen> createState() => _ListenPickScreenState();
}

class _ListenPickScreenState extends ConsumerState<ListenPickScreen> {
  bool _loading = true;
  int? _deckId;
  String? _frontLocale;
  String? _topicTitle;
  List<ListenPickQuestion> _questions = const [];
  int _index = 0;
  String? _selected;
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
      _selected = null;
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
    final questions = generator.generateListenPickQuestions(
      poolItems: pool.poolItems,
      allDeckItems: pool.allDeckItems,
      count: 10,
      random: random,
    );

    setState(() {
      _deckId = pool.deck.id;
      _frontLocale = pool.deck.schema.ttsLocale;
      _topicTitle = pool.topicTitle;
      _questions = questions;
      _startedAt = ref.read(clockProvider)();
      _loading = false;
    });

    if (questions.isNotEmpty) {
      _speakCurrent();
    }
  }

  ListenPickQuestion get _current => _questions[_index];

  void _speakCurrent({bool slow = false}) {
    if (_questions.isEmpty || _finished) return;
    final settings = ref.read(appSettingsProvider).value;
    final baseRate = settings?.ttsRate ?? 1.0;
    ref.read(ttsServiceProvider).speak(
          _current.spokenText,
          locale: _frontLocale ?? 'de-DE',
          rate: slow ? (baseRate * 0.75).clamp(0.5, 0.8) : baseRate,
        );
  }

  void _choose(String option) {
    if (_selected != null) return;
    final correct =
        option.toLowerCase() == _current.correctAnswer.toLowerCase();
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
    setState(() => _selected = option);
  }

  Future<void> _next() async {
    if (_index + 1 >= _questions.length) {
      setState(() {
        _finished = true;
        _confettiCount++;
      });
      if (_deckId != null && _startedAt != null) {
        await recordGameSession(
          ref: ref,
          deckId: _deckId!,
          gameType: 'listenPick',
          startedAt: _startedAt!,
          totalQuestions: _questions.length,
          correctAnswers: _correctCount,
          topicId: widget.topicId,
        );
      }
      return;
    }
    setState(() {
      _index++;
      _selected = null;
    });
    _speakCurrent();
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
                ? 'Listen & Pick · $_topicTitle'
                : 'Listen & Pick',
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
              : _questions.isEmpty
                  ? const Center(child: Text('No audio items available.'))
                  : _finished
                      ? GameSummaryView(
                          title: 'Great Listening!',
                          scoreLabel: '$_correctCount / ${_questions.length}',
                          subtitle:
                              'Training your ear builds real German fluency.',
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
                                  value: (_index + (_selected != null ? 1 : 0)) /
                                      _questions.length,
                                  minHeight: 7,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(20),
                                  child: Column(
                                    children: [
                                      Text(
                                        _selected == null
                                            ? 'Listen carefully and pick the meaning'
                                            : _current.spokenText,
                                        textAlign: TextAlign.center,
                                        style: _selected == null
                                            ? textTheme.titleSmall?.copyWith(
                                                color: colorScheme
                                                    .onSurfaceVariant,
                                              )
                                            : textTheme.headlineSmall?.copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                      ),
                                      const SizedBox(height: 16),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          FilledButton.icon(
                                            onPressed: () => _speakCurrent(),
                                            icon: const Icon(
                                              Icons.volume_up_rounded,
                                            ),
                                            label: const Text('Play Audio'),
                                          ),
                                          const SizedBox(width: 10),
                                          OutlinedButton.icon(
                                            onPressed: () =>
                                                _speakCurrent(slow: true),
                                            icon: const Icon(
                                              Icons.slow_motion_video_rounded,
                                            ),
                                            label: const Text('Slow'),
                                          ),
                                        ],
                                      ),
                                    ],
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
                                    final answered = _selected != null;
                                    final isSelected = _selected == option;
                                    final isCorrect = option.toLowerCase() ==
                                        _current.correctAnswer.toLowerCase();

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
                                          vertical: 16,
                                        ),
                                      ),
                                      onPressed: answered
                                          ? null
                                          : () => _choose(option),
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
                              if (_selected != null) ...[
                                const SizedBox(height: 12),
                                FilledButton(
                                  onPressed: _next,
                                  child: Text(
                                    _index + 1 >= _questions.length
                                        ? 'Finish'
                                        : 'Next',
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
