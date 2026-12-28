import 'dart:math';

import '../../core/clock.dart';
import '../models/models.dart';

enum ReviewRating {
  again(0, 'Again'),
  hard(1, 'Hard'),
  good(2, 'Good'),
  easy(3, 'Easy');

  const ReviewRating(this.value, this.label);

  final int value;
  final String label;
}

class Sm2Scheduler {
  const Sm2Scheduler();

  static const double minEase = 1.3;
  static const double initialEase = 2.5;
  static const int matureThresholdDays = 21;
  static const Duration againRequeueDelay = Duration(minutes: 10);

  /// Computes the next [CardState] for [current] given [rating] at [now].
  ///
  /// Pass a seeded [random] to apply deterministic ±5% fuzz to intervals > 7d.
  CardState review(
    CardState current,
    ReviewRating rating,
    DateTime now, {
    Random? random,
    int? currentPlanDay,
  }) {
    final wasLearned = current.status == CardStatus.learning ||
        current.status == CardStatus.mature;

    double nextEase = current.ease;
    int nextIntervalDays;
    int nextRepetitions = current.repetitions;
    int nextLapses = current.lapses;

    switch (rating) {
      case ReviewRating.again:
        nextRepetitions = 0;
        if (wasLearned) {
          nextLapses += 1;
        }
        nextEase = max(minEase, current.ease - 0.20);
        nextIntervalDays = 0;
      case ReviewRating.hard:
        nextEase = max(minEase, current.ease - 0.15);
        nextIntervalDays = max(1, (current.intervalDays * 1.2).round());
      case ReviewRating.good:
        nextIntervalDays = _goodInterval(current);
        nextRepetitions = current.repetitions + 1;
      case ReviewRating.easy:
        final goodInterval = _goodInterval(current);
        nextIntervalDays = max(goodInterval + 1, (goodInterval * 1.3).round());
        nextEase = current.ease + 0.15;
        nextRepetitions = current.repetitions + 1;
    }

    if (nextIntervalDays > 7 && random != null) {
      nextIntervalDays = _applyFuzz(nextIntervalDays, random);
    }

    final DateTime nextDueAt;
    if (nextIntervalDays >= 1) {
      final today = startOfDay(now);
      nextDueAt = DateTime(
        today.year,
        today.month,
        today.day + nextIntervalDays,
      );
    } else {
      nextDueAt = now.add(againRequeueDelay);
    }

    final nextStatus = nextIntervalDays >= matureThresholdDays
        ? CardStatus.mature
        : CardStatus.learning;

    return CardState(
      itemId: current.itemId,
      status: nextStatus,
      ease: nextEase,
      intervalDays: nextIntervalDays,
      repetitions: nextRepetitions,
      lapses: nextLapses,
      dueAt: nextDueAt,
      lastReviewedAt: now,
      introducedOnDay: current.introducedOnDay ?? currentPlanDay,
    );
  }

  /// Returns a compact human-readable label for the next interval (e.g. `10m`, `3d`).
  String previewIntervalLabel(
    CardState current,
    ReviewRating rating,
    DateTime now,
  ) {
    final preview = review(current, rating, now);
    if (preview.intervalDays == 0) {
      return '10m';
    }
    if (preview.intervalDays < 30) {
      return '${preview.intervalDays}d';
    }
    final months = (preview.intervalDays / 30).round();
    return '${months}mo';
  }

  /// Builds today's study queue:
  /// 1. All due cards (`dueAt <= now`), oldest first, capped at [maxReviewsPerDay].
  /// 2. Up to [dailyNewLimit] new cards from [todayPlanItemIds] (or next unlearned items).
  /// 3. Interleaved: new cards in groups of 5 mixed with due reviews.
  List<Item> buildTodayQueue({
    required List<Item> allItems,
    required Map<int, CardState> statesByItemId,
    required DateTime now,
    int dailyNewLimit = 20,
    int maxReviewsPerDay = 200,
    List<int>? todayPlanItemIds,
  }) {
    final itemsById = {for (final item in allItems) item.id: item};

    // 1. Due cards, oldest first.
    final dueEntries = <(Item, DateTime)>[];
    for (final item in allItems) {
      final state = statesByItemId[item.id] ?? CardState.initial(item.id);
      if (state.status == CardStatus.suspended ||
          state.status == CardStatus.newCard) {
        continue;
      }
      final dueAt = state.dueAt;
      if (dueAt != null && !dueAt.isAfter(now)) {
        dueEntries.add((item, dueAt));
      }
    }
    dueEntries.sort((a, b) {
      final cmp = a.$2.compareTo(b.$2);
      return cmp != 0 ? cmp : a.$1.id.compareTo(b.$1.id);
    });
    final dueItems = dueEntries
        .take(maxReviewsPerDay)
        .map((e) => e.$1)
        .toList();

    // 2. New cards, preferring today's plan day if provided.
    final newItems = <Item>[];
    final seenNewIds = <int>{};
    if (todayPlanItemIds != null && todayPlanItemIds.isNotEmpty) {
      for (final id in todayPlanItemIds) {
        if (newItems.length >= dailyNewLimit) break;
        final item = itemsById[id];
        if (item == null || !seenNewIds.add(id)) continue;
        final state = statesByItemId[id] ?? CardState.initial(id);
        if (state.status == CardStatus.newCard) {
          newItems.add(item);
        }
      }
    } else {
      for (final item in allItems) {
        if (newItems.length >= dailyNewLimit) break;
        final state = statesByItemId[item.id] ?? CardState.initial(item.id);
        if (state.status == CardStatus.newCard) {
          newItems.add(item);
        }
      }
    }

    // 3. Interleave due reviews and new cards in groups of 5.
    const batchSize = 5;
    final queue = <Item>[];
    var dueIdx = 0;
    var newIdx = 0;

    while (dueIdx < dueItems.length || newIdx < newItems.length) {
      final dueEnd = min(dueIdx + batchSize, dueItems.length);
      for (var i = dueIdx; i < dueEnd; i++) {
        queue.add(dueItems[i]);
      }
      dueIdx = dueEnd;

      final newEnd = min(newIdx + batchSize, newItems.length);
      for (var i = newIdx; i < newEnd; i++) {
        queue.add(newItems[i]);
      }
      newIdx = newEnd;
    }

    return queue;
  }

  int _goodInterval(CardState current) {
    if (current.repetitions == 0) return 1;
    if (current.repetitions == 1) return 3;
    return max(1, (current.intervalDays * current.ease).round());
  }

  int _applyFuzz(int intervalDays, Random random) {
    final maxDelta = max(1, (intervalDays * 0.05).round());
    final offset = random.nextInt(maxDelta * 2 + 1) - maxDelta;
    return max(8, intervalDays + offset);
  }
}
