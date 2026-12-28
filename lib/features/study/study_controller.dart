import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../domain/models/models.dart';
import '../../domain/scheduler/sm2_scheduler.dart';
import '../stats/stats_controller.dart';

class StudyCardEntry {
  const StudyCardEntry({required this.item, required this.cardState});

  final Item item;
  final CardState cardState;
}

class _UndoRecord {
  const _UndoRecord({
    required this.reviewLogId,
    required this.previousState,
    required this.previousQueue,
    required this.previousIndex,
    required this.previousCompletedCount,
    required this.previousCorrectCount,
    required this.timestamp,
    required this.wasCorrect,
  });

  final int reviewLogId;
  final CardState previousState;
  final List<StudyCardEntry> previousQueue;
  final int previousIndex;
  final int previousCompletedCount;
  final int previousCorrectCount;
  final DateTime timestamp;
  final bool wasCorrect;
}

class StudySessionState {
  const StudySessionState({
    required this.deckId,
    required this.schema,
    required this.queue,
    required this.currentIndex,
    required this.isFlipped,
    required this.completedCount,
    required this.totalInitialCount,
    required this.correctCount,
    required this.canUndo,
    required this.isBusy,
  });

  final int deckId;
  final DeckSchema schema;
  final List<StudyCardEntry> queue;
  final int currentIndex;
  final bool isFlipped;
  final int completedCount;
  final int totalInitialCount;
  final int correctCount;
  final bool canUndo;
  final bool isBusy;

  bool get isComplete => currentIndex >= queue.length;

  StudyCardEntry? get currentCard => isComplete ? null : queue[currentIndex];

  int get remainingCount => isComplete ? 0 : queue.length - currentIndex;

  StudySessionState copyWith({
    List<StudyCardEntry>? queue,
    int? currentIndex,
    bool? isFlipped,
    int? completedCount,
    int? correctCount,
    bool? canUndo,
    bool? isBusy,
  }) {
    return StudySessionState(
      deckId: deckId,
      schema: schema,
      queue: queue ?? this.queue,
      currentIndex: currentIndex ?? this.currentIndex,
      isFlipped: isFlipped ?? this.isFlipped,
      completedCount: completedCount ?? this.completedCount,
      totalInitialCount: totalInitialCount,
      correctCount: correctCount ?? this.correctCount,
      canUndo: canUndo ?? this.canUndo,
      isBusy: isBusy ?? this.isBusy,
    );
  }
}

class StudySessionNotifier
    extends AsyncNotifier<StudySessionState?> {
  _UndoRecord? _lastUndo;
  DateTime? _cardShownAt;

  @override
  Future<StudySessionState?> build() async {
    final deckRepo = ref.watch(deckRepositoryProvider);
    final cardRepo = ref.watch(cardRepositoryProvider);
    final settingsRepo = ref.watch(settingsRepositoryProvider);
    final scheduler = ref.watch(schedulerProvider);
    final now = ref.watch(clockProvider)();
    final settings = await settingsRepo.getSettings();
    final selectedId = ref.watch(selectedDeckIdProvider) ??
        ref.watch(appSettingsProvider).value?.selectedDeckId ??
        settings.selectedDeckId;

    final decks = await deckRepo.getAllDecks();
    if (decks.isEmpty) return null;
    final deck = selectedId == null
        ? decks.first
        : decks.firstWhere(
            (d) => d.id == selectedId,
            orElse: () => decks.first,
          );

    final items = await deckRepo.getItemsForDeck(deck.id);
    final states = await cardRepo.getCardStatesForDeck(deck.id);
    final stateMap = {for (final s in states) s.itemId: s};

    final planDays = await ref.read(planRepositoryProvider).ensurePlanExists(
          deck.id,
        );
    final todayPlanDay = planDays
        .where((d) => d.completedAt == null && d.itemIds.isNotEmpty)
        .firstOrNull;

    final queueItems = scheduler.buildTodayQueue(
      allItems: items,
      statesByItemId: stateMap,
      now: now,
      dailyNewLimit: settings.dailyNewLimit,
      todayPlanItemIds: todayPlanDay?.itemIds,
    );

    final entries = queueItems
        .map(
          (item) => StudyCardEntry(
            item: item,
            cardState: stateMap[item.id] ?? CardState.initial(item.id),
          ),
        )
        .toList();

    _lastUndo = null;
    _cardShownAt = now;

    return StudySessionState(
      deckId: deck.id,
      schema: deck.schema,
      queue: entries,
      currentIndex: 0,
      isFlipped: false,
      completedCount: 0,
      totalInitialCount: entries.length,
      correctCount: 0,
      canUndo: false,
      isBusy: false,
    );
  }

  void flip() {
    final current = state.value;
    if (current == null || current.isComplete || current.isBusy) return;
    state = AsyncData(current.copyWith(isFlipped: !current.isFlipped));
  }

  Future<void> rate(ReviewRating rating) async {
    final current = state.value;
    if (current == null || current.isComplete || current.isBusy) return;

    final entry = current.currentCard!;
    final clock = ref.read(clockProvider);
    final now = clock();
    final elapsedMs = _cardShownAt == null
        ? 0
        : max(0, now.difference(_cardShownAt!).inMilliseconds);

    state = AsyncData(current.copyWith(isBusy: true));

    final scheduler = ref.read(schedulerProvider);
    final random = ref.read(randomProvider);
    final cardRepo = ref.read(cardRepositoryProvider);

    final updatedState = scheduler.review(
      entry.cardState,
      rating,
      now,
      random: random,
    );
    final wasCorrect = rating != ReviewRating.again;

    final logId = await cardRepo.recordReview(
      updatedState: updatedState,
      previousState: entry.cardState,
      event: ReviewEvent(
        id: 0,
        itemId: entry.item.id,
        deckId: current.deckId,
        timestamp: now,
        mode: ReviewMode.flashcard,
        rating: rating.value,
        wasCorrect: wasCorrect,
        timeMs: elapsedMs,
        intervalBefore: entry.cardState.intervalDays,
        intervalAfter: updatedState.intervalDays,
      ),
    );

    final previousQueue = List<StudyCardEntry>.of(current.queue);
    final nextQueue = List<StudyCardEntry>.of(current.queue);

    // Re-queue "Again" cards ~10 cards ahead (or at the end) in the same session.
    if (rating == ReviewRating.again) {
      final insertAt = min(nextQueue.length, current.currentIndex + 1 + 10);
      nextQueue.insert(
        insertAt,
        StudyCardEntry(item: entry.item, cardState: updatedState),
      );
    }

    _lastUndo = _UndoRecord(
      reviewLogId: logId,
      previousState: entry.cardState,
      previousQueue: previousQueue,
      previousIndex: current.currentIndex,
      previousCompletedCount: current.completedCount,
      previousCorrectCount: current.correctCount,
      timestamp: now,
      wasCorrect: wasCorrect,
    );
    _cardShownAt = clock();

    state = AsyncData(
      current.copyWith(
        queue: nextQueue,
        currentIndex: current.currentIndex + 1,
        isFlipped: false,
        completedCount: current.completedCount + (wasCorrect ? 1 : 0),
        correctCount: current.correctCount + (wasCorrect ? 1 : 0),
        canUndo: true,
        isBusy: false,
      ),
    );

    ref.invalidate(todayQueueSummaryProvider(current.deckId));
    ref.invalidate(topicSummariesProvider(current.deckId));
    ref.invalidate(statsSnapshotProvider);
  }

  Future<void> undo() async {
    final current = state.value;
    final undoRecord = _lastUndo;
    if (current == null || undoRecord == null || current.isBusy) return;

    state = AsyncData(current.copyWith(isBusy: true));

    await ref.read(cardRepositoryProvider).undoReview(
          reviewLogId: undoRecord.reviewLogId,
          previousState: undoRecord.previousState,
          deckId: current.deckId,
          timestamp: undoRecord.timestamp,
          wasCorrect: undoRecord.wasCorrect,
        );

    _lastUndo = null;
    _cardShownAt = ref.read(clockProvider)();

    state = AsyncData(
      current.copyWith(
        queue: undoRecord.previousQueue,
        currentIndex: undoRecord.previousIndex,
        isFlipped: false,
        completedCount: undoRecord.previousCompletedCount,
        correctCount: undoRecord.previousCorrectCount,
        canUndo: false,
        isBusy: false,
      ),
    );

    ref.invalidate(todayQueueSummaryProvider(current.deckId));
    ref.invalidate(topicSummariesProvider(current.deckId));
    ref.invalidate(statsSnapshotProvider);
  }
}

final studySessionProvider =
    AsyncNotifierProvider.autoDispose<StudySessionNotifier, StudySessionState?>(
  StudySessionNotifier.new,
);
