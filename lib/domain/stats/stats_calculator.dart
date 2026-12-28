import '../../core/clock.dart';
import '../models/models.dart';

enum StatsRange {
  last7Days('7d', 7),
  last30Days('30d', 30),
  allTime('All', null);

  const StatsRange(this.label, this.days);

  final String label;
  final int? days;
}

class DayCount {
  const DayCount({required this.date, required this.count});

  final DateTime date;
  final int count;
}

class DayAccuracy {
  const DayAccuracy({
    required this.date,
    required this.accuracy,
    required this.total,
  });

  final DateTime date;
  final double accuracy;
  final int total;
}

class IntervalBucket {
  const IntervalBucket({required this.label, required this.count});

  final String label;
  final int count;
}

class TopicStats {
  const TopicStats({
    required this.topic,
    required this.totalItems,
    required this.newCount,
    required this.learningCount,
    required this.matureCount,
    required this.accuracy,
    required this.avgAnswerTimeMs,
  });

  final Topic topic;
  final int totalItems;
  final int newCount;
  final int learningCount;
  final int matureCount;
  final double accuracy;
  final int avgAnswerTimeMs;

  int get learnedCount => learningCount + matureCount;
}

class WeakWordEntry {
  const WeakWordEntry({
    required this.item,
    required this.lapses,
    required this.attempts,
    required this.accuracy,
  });

  final Item item;
  final int lapses;
  final int attempts;
  final double accuracy;
}

class StatsSnapshot {
  const StatsSnapshot({
    required this.totalItems,
    required this.wordsLearned,
    required this.matureWords,
    required this.totalRepetitions,
    required this.quizzesTaken,
    required this.mcqAnswered,
    required this.overallAccuracy,
    required this.currentStreak,
    required this.bestStreak,
    required this.totalStudyTimeMs,
    required this.todayNewLearned,
    required this.todayReviewsDone,
    required this.dueNow,
    required this.todayStudyTimeMs,
    required this.topicStats,
    required this.reviewsPerDay,
    required this.accuracyTrend,
    required this.forecast7Days,
    required this.intervalDistribution,
    required this.weakWords,
  });

  final int totalItems;
  final int wordsLearned;
  final int matureWords;
  final int totalRepetitions;
  final int quizzesTaken;
  final int mcqAnswered;
  final double overallAccuracy;
  final int currentStreak;
  final int bestStreak;
  final int totalStudyTimeMs;

  final int todayNewLearned;
  final int todayReviewsDone;
  final int dueNow;
  final int todayStudyTimeMs;

  final List<TopicStats> topicStats;
  final List<DayCount> reviewsPerDay;
  final List<DayAccuracy> accuracyTrend;
  final List<DayCount> forecast7Days;
  final List<IntervalBucket> intervalDistribution;
  final List<WeakWordEntry> weakWords;
}

class StatsCalculator {
  const StatsCalculator();

  static const int matureIntervalDays = 21;

  StatsSnapshot compute({
    required List<Topic> topics,
    required List<Item> items,
    required List<CardState> cardStates,
    required List<ReviewEvent> reviewLogs,
    required List<QuizSession> quizSessions,
    required DateTime now,
    StatsRange range = StatsRange.allTime,
  }) {
    final today = startOfDay(now);
    final DateTime? cutoff = range.days == null
        ? null
        : DateTime(today.year, today.month, today.day - (range.days! - 1));

    final filteredLogs = cutoff == null
        ? reviewLogs
        : reviewLogs
            .where((r) => !startOfDay(r.timestamp).isBefore(cutoff))
            .toList();

    final filteredSessions = cutoff == null
        ? quizSessions
        : quizSessions
            .where((q) => !startOfDay(q.finishedAt).isBefore(cutoff))
            .toList();

    final stateByItemId = {for (final s in cardStates) s.itemId: s};

    // Overview card-state counts (§3 derived definitions).
    var wordsLearned = 0;
    var matureWords = 0;
    var dueNow = 0;

    for (final item in items) {
      final state = stateByItemId[item.id] ?? CardState.initial(item.id);
      if (state.status == CardStatus.suspended) continue;

      final isLearned = state.status != CardStatus.newCard;
      final isMature = isLearned && state.intervalDays >= matureIntervalDays;
      if (isLearned) wordsLearned++;
      if (isMature) matureWords++;
      if (isLearned && state.dueAt != null && !state.dueAt!.isAfter(now)) {
        dueNow++;
      }
    }

    // Overview review-log counts.
    final totalRepetitions = filteredLogs.length;
    var totalCorrect = 0;
    var mcqAnswered = 0;
    var totalStudyTimeMs = 0;

    for (final log in filteredLogs) {
      if (log.wasCorrect) totalCorrect++;
      if (log.mode == ReviewMode.mcqForward ||
          log.mode == ReviewMode.mcqReverse) {
        mcqAnswered++;
      }
      totalStudyTimeMs += log.timeMs;
    }

    final overallAccuracy =
        totalRepetitions == 0 ? 0.0 : totalCorrect / totalRepetitions;

    // Streaks are always computed across full review history.
    final (currentStreak, bestStreak) = _computeStreaks(reviewLogs, today);

    // Today stats.
    var todayReviewsDone = 0;
    var todayStudyTimeMs = 0;
    final firstReviewDayByItem = <int, DateTime>{};
    for (final log in reviewLogs) {
      final day = startOfDay(log.timestamp);
      final existing = firstReviewDayByItem[log.itemId];
      if (existing == null || day.isBefore(existing)) {
        firstReviewDayByItem[log.itemId] = day;
      }
      if (day == today) {
        todayReviewsDone++;
        todayStudyTimeMs += log.timeMs;
      }
    }
    final todayNewLearned = firstReviewDayByItem.values
        .where((firstDay) => firstDay == today)
        .length;

    // Per-topic stats.
    final itemsByTopicId = <int, List<Item>>{};
    for (final item in items) {
      itemsByTopicId.putIfAbsent(item.topicId, () => []).add(item);
    }
    final logsByItemId = <int, List<ReviewEvent>>{};
    for (final log in filteredLogs) {
      logsByItemId.putIfAbsent(log.itemId, () => []).add(log);
    }

    final topicStats = topics.map((topic) {
      final topicItems = itemsByTopicId[topic.id] ?? const [];
      var newCount = 0;
      var learningCount = 0;
      var matureCount = 0;
      var topicAnswers = 0;
      var topicCorrect = 0;
      var topicTimeMs = 0;

      for (final item in topicItems) {
        final state = stateByItemId[item.id] ?? CardState.initial(item.id);
        if (state.status == CardStatus.newCard) {
          newCount++;
        } else if (state.status != CardStatus.suspended) {
          if (state.intervalDays >= matureIntervalDays) {
            matureCount++;
          } else {
            learningCount++;
          }
        }

        final itemLogs = logsByItemId[item.id] ?? const [];
        for (final log in itemLogs) {
          topicAnswers++;
          if (log.wasCorrect) topicCorrect++;
          topicTimeMs += log.timeMs;
        }
      }

      return TopicStats(
        topic: topic,
        totalItems: topicItems.length,
        newCount: newCount,
        learningCount: learningCount,
        matureCount: matureCount,
        accuracy: topicAnswers == 0 ? 0.0 : topicCorrect / topicAnswers,
        avgAnswerTimeMs:
            topicAnswers == 0 ? 0 : (topicTimeMs / topicAnswers).round(),
      );
    }).toList();

    // Reviews per day (last 30 days) & accuracy trend.
    final reviewsByDay = <DateTime, int>{};
    final correctByDay = <DateTime, int>{};
    for (final log in reviewLogs) {
      final d = startOfDay(log.timestamp);
      reviewsByDay[d] = (reviewsByDay[d] ?? 0) + 1;
      if (log.wasCorrect) {
        correctByDay[d] = (correctByDay[d] ?? 0) + 1;
      }
    }

    final reviewsPerDay = <DayCount>[];
    final accuracyTrend = <DayAccuracy>[];
    for (var offset = 29; offset >= 0; offset--) {
      final d = DateTime(today.year, today.month, today.day - offset);
      final count = reviewsByDay[d] ?? 0;
      reviewsPerDay.add(DayCount(date: d, count: count));
      if (count > 0) {
        accuracyTrend.add(
          DayAccuracy(
            date: d,
            accuracy: (correctByDay[d] ?? 0) / count,
            total: count,
          ),
        );
      }
    }

    // 7-day forecast (overdue cards count on today).
    final forecastCounts = List<int>.filled(7, 0);
    for (final item in items) {
      final state = stateByItemId[item.id];
      if (state == null ||
          state.status == CardStatus.newCard ||
          state.status == CardStatus.suspended ||
          state.dueAt == null) {
        continue;
      }
      final dueDay = startOfDay(state.dueAt!);
      final diffDays = dueDay.difference(today).inDays;
      if (diffDays <= 0) {
        forecastCounts[0]++;
      } else if (diffDays < 7) {
        forecastCounts[diffDays]++;
      }
    }
    final forecast7Days = List<DayCount>.generate(
      7,
      (i) => DayCount(
        date: DateTime(today.year, today.month, today.day + i),
        count: forecastCounts[i],
      ),
    );

    // Interval distribution across learned cards.
    var b0 = 0;
    var b1to3 = 0;
    var b4to7 = 0;
    var b8to20 = 0;
    var b21plus = 0;
    for (final item in items) {
      final state = stateByItemId[item.id];
      if (state == null ||
          state.status == CardStatus.newCard ||
          state.status == CardStatus.suspended) {
        continue;
      }
      final ivl = state.intervalDays;
      if (ivl == 0) {
        b0++;
      } else if (ivl <= 3) {
        b1to3++;
      } else if (ivl <= 7) {
        b4to7++;
      } else if (ivl < 21) {
        b8to20++;
      } else {
        b21plus++;
      }
    }
    final intervalDistribution = [
      IntervalBucket(label: '0d', count: b0),
      IntervalBucket(label: '1–3d', count: b1to3),
      IntervalBucket(label: '4–7d', count: b4to7),
      IntervalBucket(label: '8–20d', count: b8to20),
      IntervalBucket(label: '21d+', count: b21plus),
    ];

    // Weak words: items with lapses or lowest accuracy (at least 1 attempt or lapse).
    final weakEntries = <WeakWordEntry>[];
    for (final item in items) {
      final state = stateByItemId[item.id] ?? CardState.initial(item.id);
      final itemLogs = logsByItemId[item.id] ?? const [];
      if (state.lapses == 0 && itemLogs.isEmpty) continue;

      final attempts = itemLogs.length;
      final correct = itemLogs.where((l) => l.wasCorrect).length;
      final acc = attempts == 0 ? 0.0 : correct / attempts;
      if (state.lapses > 0 || acc < 0.8) {
        weakEntries.add(
          WeakWordEntry(
            item: item,
            lapses: state.lapses,
            attempts: attempts,
            accuracy: acc,
          ),
        );
      }
    }
    weakEntries.sort((a, b) {
      final lapseCmp = b.lapses.compareTo(a.lapses);
      if (lapseCmp != 0) return lapseCmp;
      final accCmp = a.accuracy.compareTo(b.accuracy);
      if (accCmp != 0) return accCmp;
      return b.attempts.compareTo(a.attempts);
    });

    return StatsSnapshot(
      totalItems: items.length,
      wordsLearned: wordsLearned,
      matureWords: matureWords,
      totalRepetitions: totalRepetitions,
      quizzesTaken: filteredSessions.length,
      mcqAnswered: mcqAnswered,
      overallAccuracy: overallAccuracy,
      currentStreak: currentStreak,
      bestStreak: bestStreak,
      totalStudyTimeMs: totalStudyTimeMs,
      todayNewLearned: todayNewLearned,
      todayReviewsDone: todayReviewsDone,
      dueNow: dueNow,
      todayStudyTimeMs: todayStudyTimeMs,
      topicStats: topicStats,
      reviewsPerDay: reviewsPerDay,
      accuracyTrend: accuracyTrend,
      forecast7Days: forecast7Days,
      intervalDistribution: intervalDistribution,
      weakWords: weakEntries.take(20).toList(),
    );
  }

  (int, int) _computeStreaks(List<ReviewEvent> logs, DateTime today) {
    if (logs.isEmpty) return (0, 0);

    final activeDays = logs
        .map((l) => startOfDay(l.timestamp))
        .toSet()
        .toList()
      ..sort();

    // Best streak across all active days.
    var best = 1;
    var run = 1;
    for (var i = 1; i < activeDays.length; i++) {
      final prev = activeDays[i - 1];
      final expectedNext = DateTime(prev.year, prev.month, prev.day + 1);
      if (activeDays[i] == expectedNext) {
        run++;
        if (run > best) best = run;
      } else {
        run = 1;
      }
    }

    // Current streak: consecutive days ending at today, or yesterday if today has no reviews yet.
    final activeSet = activeDays.toSet();
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    DateTime? cursor;
    if (activeSet.contains(today)) {
      cursor = today;
    } else if (activeSet.contains(yesterday)) {
      cursor = yesterday;
    }

    var current = 0;
    while (cursor != null && activeSet.contains(cursor)) {
      current++;
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }

    return (current, best);
  }
}
