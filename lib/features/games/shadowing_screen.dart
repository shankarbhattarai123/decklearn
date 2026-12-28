import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../domain/models/models.dart';
import '../common/shimmer_loading.dart';
import 'game_session_helper.dart';

enum _ShadowStage { german, pauseToRepeat, english }

class ShadowingScreen extends ConsumerStatefulWidget {
  const ShadowingScreen({super.key, this.topicId});

  final int? topicId;

  @override
  ConsumerState<ShadowingScreen> createState() => _ShadowingScreenState();
}

class _ShadowingScreenState extends ConsumerState<ShadowingScreen> {
  bool _loading = true;
  int? _deckId;
  String? _frontLocale;
  String? _backLocale;
  String? _topicTitle;
  List<Item> _items = const [];
  int _index = 0;
  bool _isPlaying = false;
  _ShadowStage _stage = _ShadowStage.german;
  Timer? _stepTimer;
  DateTime? _startedAt;
  int _completedCards = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _stepTimer?.cancel();
    ref.read(ttsServiceProvider).stop();
    super.dispose();
  }

  Future<void> _load() async {
    final pool = await loadGamePool(ref, widget.topicId);
    if (!mounted) return;
    if (pool == null) {
      setState(() => _loading = false);
      return;
    }

    final list = List<Item>.of(pool.poolItems)
      ..shuffle(ref.read(randomProvider));

    setState(() {
      _deckId = pool.deck.id;
      _frontLocale = pool.deck.schema.ttsLocale;
      _backLocale = 'en-US';
      _topicTitle = pool.topicTitle;
      _items = list.take(25).toList();
      _startedAt = ref.read(clockProvider)();
      _loading = false;
    });
  }

  void _togglePlay() {
    if (_items.isEmpty) return;
    if (_isPlaying) {
      _stepTimer?.cancel();
      ref.read(ttsServiceProvider).stop();
      setState(() => _isPlaying = false);
    } else {
      setState(() {
        _isPlaying = true;
        _stage = _ShadowStage.german;
      });
      _runStage();
    }
  }

  void _runStage() {
    if (!mounted || !_isPlaying || _items.isEmpty) return;
    _stepTimer?.cancel();
    final item = _items[_index];
    final tts = ref.read(ttsServiceProvider);
    final rate = ref.read(appSettingsProvider).value?.ttsRate ?? 1.0;

    switch (_stage) {
      case _ShadowStage.german:
        tts.speak(item.displayFront, locale: _frontLocale ?? 'de-DE', rate: rate);
        _stepTimer = Timer(const Duration(milliseconds: 2400), () {
          if (!mounted || !_isPlaying) return;
          setState(() => _stage = _ShadowStage.pauseToRepeat);
          _runStage();
        });
      case _ShadowStage.pauseToRepeat:
        _stepTimer = Timer(const Duration(milliseconds: 2200), () {
          if (!mounted || !_isPlaying) return;
          setState(() => _stage = _ShadowStage.english);
          _runStage();
        });
      case _ShadowStage.english:
        tts.speak(item.back, locale: _backLocale ?? 'en-US', rate: rate);
        _stepTimer = Timer(const Duration(milliseconds: 2200), () {
          if (!mounted || !_isPlaying) return;
          _completedCards++;
          if (_index + 1 >= _items.length) {
            _finishSession();
          } else {
            setState(() {
              _index++;
              _stage = _ShadowStage.german;
            });
            _runStage();
          }
        });
    }
  }

  Future<void> _finishSession() async {
    _stepTimer?.cancel();
    setState(() => _isPlaying = false);
    if (_deckId != null && _startedAt != null && _completedCards > 0) {
      await recordGameSession(
        ref: ref,
        deckId: _deckId!,
        gameType: 'shadowing',
        startedAt: _startedAt!,
        totalQuestions: _completedCards,
        correctAnswers: _completedCards,
        topicId: widget.topicId,
      );
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Shadowing complete! $_completedCards cards practiced.'),
      ),
    );
  }

  void _skip(int delta) {
    if (_items.isEmpty) return;
    _stepTimer?.cancel();
    ref.read(ttsServiceProvider).stop();
    setState(() {
      _index = (_index + delta).clamp(0, _items.length - 1);
      _stage = _ShadowStage.german;
    });
    if (_isPlaying) {
      _runStage();
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _topicTitle != null
              ? 'Audio Shadowing · $_topicTitle'
              : 'Audio Shadowing',
        ),
        actions: [
          if (_completedCards > 0)
            TextButton(
              onPressed: () async {
                await _finishSession();
                if (context.mounted) context.pop();
              },
              child: const Text('Save'),
            ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const FlashcardShimmer()
            : _items.isEmpty
                ? const Center(child: Text('No items available for shadowing.'))
                : Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: (_index + 1) / _items.length,
                            minHeight: 7,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Card ${_index + 1} of ${_items.length}',
                          textAlign: TextAlign.center,
                          style: textTheme.labelMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        Expanded(
                          child: Center(
                            child: SingleChildScrollView(
                              child: Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Chip(
                                        avatar: Icon(
                                          switch (_stage) {
                                            _ShadowStage.german =>
                                              Icons.volume_up_rounded,
                                            _ShadowStage.pauseToRepeat =>
                                              Icons.record_voice_over_rounded,
                                            _ShadowStage.english =>
                                              Icons.translate_rounded,
                                          },
                                          size: 18,
                                        ),
                                        label: Text(
                                          switch (_stage) {
                                            _ShadowStage.german =>
                                              'Listen (German)',
                                            _ShadowStage.pauseToRepeat =>
                                              'Repeat aloud now...',
                                            _ShadowStage.english =>
                                              'English meaning',
                                          },
                                        ),
                                      ),
                                      const SizedBox(height: 20),
                                      Text(
                                        _items[_index].displayFront,
                                        textAlign: TextAlign.center,
                                        style:
                                            textTheme.headlineMedium?.copyWith(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      if (_items[_index].pronunciation !=
                                          null) ...[
                                        const SizedBox(height: 8),
                                        Text(
                                          _items[_index].pronunciation!,
                                          textAlign: TextAlign.center,
                                          style: textTheme.bodyMedium?.copyWith(
                                            color: colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: 16),
                                      AnimatedOpacity(
                                        duration:
                                            const Duration(milliseconds: 220),
                                        opacity:
                                            _stage == _ShadowStage.english ||
                                                    !_isPlaying
                                                ? 1.0
                                                : 0.25,
                                        child: Text(
                                          _items[_index].back,
                                          textAlign: TextAlign.center,
                                          style: textTheme.titleLarge,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            IconButton.outlined(
                              iconSize: 28,
                              tooltip: 'Previous',
                              onPressed: _index > 0 ? () => _skip(-1) : null,
                              icon: const Icon(Icons.skip_previous_rounded),
                            ),
                            const SizedBox(width: 20),
                            FilledButton.icon(
                              onPressed: _togglePlay,
                              icon: Icon(
                                _isPlaying
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                              ),
                              label: Text(_isPlaying ? 'Pause' : 'Start Loop'),
                              style: FilledButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 28,
                                  vertical: 16,
                                ),
                              ),
                            ),
                            const SizedBox(width: 20),
                            IconButton.outlined(
                              iconSize: 28,
                              tooltip: 'Next',
                              onPressed: _index + 1 < _items.length
                                  ? () => _skip(1)
                                  : null,
                              icon: const Icon(Icons.skip_next_rounded),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
      ),
    );
  }
}
