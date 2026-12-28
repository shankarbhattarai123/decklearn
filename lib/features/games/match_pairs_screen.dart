import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../domain/games/game_generators.dart';
import '../common/shimmer_loading.dart';
import 'game_celebration_overlay.dart';
import 'game_session_helper.dart';

class MatchPairsScreen extends ConsumerStatefulWidget {
  const MatchPairsScreen({super.key, this.topicId});

  final int? topicId;

  @override
  ConsumerState<MatchPairsScreen> createState() => _MatchPairsScreenState();
}

class _MatchPairsScreenState extends ConsumerState<MatchPairsScreen> {
  bool _loading = true;
  int? _deckId;
  String? _topicTitle;
  List<MatchRound> _rounds = const [];
  int _roundIndex = 0;

  int? _selectedLeftId;
  int? _selectedRightId;
  final Set<int> _matchedIds = {};
  bool _isMismatch = false;

  int _totalMatches = 0;
  int _mistakes = 0;
  int _combo = 0;
  int _bestCombo = 0;
  int _confettiCount = 0;
  int _elapsedSeconds = 0;
  Timer? _timer;
  DateTime? _startedAt;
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
      _roundIndex = 0;
      _selectedLeftId = null;
      _selectedRightId = null;
      _matchedIds.clear();
      _isMismatch = false;
      _totalMatches = 0;
      _mistakes = 0;
      _combo = 0;
      _bestCombo = 0;
      _elapsedSeconds = 0;
    });

    final pool = await loadGamePool(ref, widget.topicId);
    if (!mounted) return;
    if (pool == null) {
      setState(() => _loading = false);
      return;
    }

    final generator = ref.read(gameGeneratorsProvider);
    final random = ref.read(randomProvider);
    final rounds = generator.generateMatchRounds(
      poolItems: pool.poolItems,
      allDeckItems: pool.allDeckItems,
      rounds: 3,
      pairsPerRound: 5,
      random: random,
    );

    _startedAt = ref.read(clockProvider)();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && !_finished) {
        setState(() => _elapsedSeconds++);
      }
    });

    setState(() {
      _deckId = pool.deck.id;
      _topicTitle = pool.topicTitle;
      _rounds = rounds;
      _loading = false;
    });
  }

  MatchRound get _currentRound => _rounds[_roundIndex];

  void _tapLeft(int itemId) {
    if (_matchedIds.contains(itemId) || _isMismatch) return;
    HapticFeedback.selectionClick();
    setState(() => _selectedLeftId = itemId);
    _evaluatePair();
  }

  void _tapRight(int itemId) {
    if (_matchedIds.contains(itemId) || _isMismatch) return;
    HapticFeedback.selectionClick();
    setState(() => _selectedRightId = itemId);
    _evaluatePair();
  }

  void _evaluatePair() {
    if (_selectedLeftId == null || _selectedRightId == null) return;

    if (_selectedLeftId == _selectedRightId) {
      HapticFeedback.lightImpact();
      ref.read(soundEffectsServiceProvider).playCorrect();
      final matchedId = _selectedLeftId!;
      _matchedIds.add(matchedId);
      _totalMatches++;
      _combo++;
      if (_combo > _bestCombo) _bestCombo = _combo;
      _selectedLeftId = null;
      _selectedRightId = null;

      if (_matchedIds.length == _currentRound.leftOrder.length) {
        _confettiCount++;
        if (_roundIndex + 1 >= _rounds.length) {
          _finishGame();
        } else {
          Future<void>.delayed(const Duration(milliseconds: 450), () {
            if (!mounted) return;
            setState(() {
              _roundIndex++;
              _matchedIds.clear();
            });
          });
        }
      }
      setState(() {});
    } else {
      HapticFeedback.heavyImpact();
      ref.read(soundEffectsServiceProvider).playWrong();
      setState(() {
        _mistakes++;
        _combo = 0;
        _isMismatch = true;
      });
      Future<void>.delayed(const Duration(milliseconds: 450), () {
        if (!mounted) return;
        setState(() {
          _selectedLeftId = null;
          _selectedRightId = null;
          _isMismatch = false;
        });
      });
    }
  }

  Future<void> _finishGame() async {
    _timer?.cancel();
    setState(() => _finished = true);
    if (_deckId != null && _startedAt != null) {
      await recordGameSession(
        ref: ref,
        deckId: _deckId!,
        gameType: 'matchPairs',
        startedAt: _startedAt!,
        totalQuestions: _totalMatches + _mistakes,
        correctAnswers: _totalMatches,
        topicId: widget.topicId,
      );
    }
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
            _topicTitle != null ? 'Match Pairs · $_topicTitle' : 'Match Pairs',
          ),
          actions: [
            if (!_loading && !_finished)
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Chip(
                  avatar: const Icon(Icons.timer_outlined, size: 16),
                  label: Text('${_elapsedSeconds}s'),
                ),
              ),
          ],
        ),
        body: SafeArea(
          child: _loading
              ? const QuizShimmer()
              : _rounds.isEmpty
                  ? const Center(child: Text('Not enough items to match.'))
                  : _finished
                      ? GameSummaryView(
                          title: 'Board Cleared!',
                          scoreLabel: '${_elapsedSeconds}s',
                          subtitle:
                              '$_totalMatches pairs matched · $_mistakes misses',
                          xpEarned: 40 + _totalMatches * 8,
                          bestCombo: _bestCombo,
                          onPlayAgain: _load,
                          onDone: () => context.pop(),
                        )
                      : Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Round ${_roundIndex + 1} / ${_rounds.length}',
                                    style: textTheme.titleSmall,
                                  ),
                                  if (_combo >= 2)
                                    Chip(
                                      avatar: const Icon(
                                        Icons.local_fire_department,
                                        size: 16,
                                      ),
                                      label: Text('${_combo}x Combo'),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Tap a German word, then tap its English match.',
                                style: textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Expanded(
                                child: ListView.separated(
                                  itemCount: _currentRound.leftOrder.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: 10),
                                  itemBuilder: (context, idx) {
                                    final left = _currentRound.leftOrder[idx];
                                    final right = _currentRound.rightOrder[idx];
                                    return IntrinsicHeight(
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          Expanded(
                                            child: _MatchTile(
                                              text: left.german,
                                              matched: _matchedIds
                                                  .contains(left.item.id),
                                              selected: _selectedLeftId ==
                                                  left.item.id,
                                              mismatch: _isMismatch &&
                                                  _selectedLeftId ==
                                                      left.item.id,
                                              onTap: () =>
                                                  _tapLeft(left.item.id),
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: _MatchTile(
                                              text: right.english,
                                              matched: _matchedIds
                                                  .contains(right.item.id),
                                              selected: _selectedRightId ==
                                                  right.item.id,
                                              mismatch: _isMismatch &&
                                                  _selectedRightId ==
                                                      right.item.id,
                                              onTap: () =>
                                                  _tapRight(right.item.id),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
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

class _MatchTile extends StatelessWidget {
  const _MatchTile({
    required this.text,
    required this.matched,
    required this.selected,
    required this.mismatch,
    required this.onTap,
  });

  final String text;
  final bool matched;
  final bool selected;
  final bool mismatch;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final Color bg;
    final Color fg;
    final Color border;
    if (matched) {
      bg = colorScheme.secondary.withValues(alpha: 0.16);
      fg = colorScheme.onSurfaceVariant.withValues(alpha: 0.55);
      border = colorScheme.secondary.withValues(alpha: 0.4);
    } else if (mismatch) {
      bg = colorScheme.errorContainer;
      fg = colorScheme.onErrorContainer;
      border = colorScheme.error;
    } else if (selected) {
      bg = colorScheme.primary;
      fg = Colors.white;
      border = colorScheme.primary;
    } else {
      bg = colorScheme.surfaceContainer;
      fg = colorScheme.onSurface;
      border = colorScheme.outlineVariant;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border, width: selected || mismatch ? 2 : 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: matched ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          child: Center(
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: fg,
                fontWeight: FontWeight.w600,
                decoration: matched ? TextDecoration.lineThrough : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
