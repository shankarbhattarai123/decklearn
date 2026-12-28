import 'package:decklearn/domain/models/models.dart';
import 'package:decklearn/domain/stats/stats_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

Topic _topic(int id, String title) =>
    Topic(id: id, deckId: 1, orderIndex: id, title: title);

Item _item(int id, {int topicId = 1}) => Item(
      id: id,
      deckId: 1,
      topicId: topicId,
      sectionId: 1,
      orderIndex: id,
      front: 'Wort$id',
      back: 'Word$id',
    );

ReviewEvent _log({
  required int id,
  required int itemId,
  required DateTime timestamp,
  ReviewMode mode = ReviewMode.flashcard,
  required bool wasCorrect,
  int timeMs = 1000,
}) {
  return ReviewEvent(
    id: id,
    itemId: itemId,
    deckId: 1,
    timestamp: timestamp,
    mode: mode,
    wasCorrect: wasCorrect,
    timeMs: timeMs,
    intervalBefore: 0,
    intervalAfter: 1,
  );
}

void main() {
  const calculator = StatsCalculator();

  test('accuracy with zero answers returns 0.0 without divide-by-zero', () {
    final snapshot = calculator.compute(
      topics: [_topic(1, 'Basics')],
      items: [_item(1), _item(2)],
      cardStates: [CardState.initial(1), CardState.initial(2)],
      reviewLogs: const [],
      quizSessions: const [],
      now: DateTime(2026, 12, 21, 10, 0),
    );

    expect(snapshot.overallAccuracy, 0.0);
    expect(snapshot.totalRepetitions, 0);
    expect(snapshot.currentStreak, 0);
    expect(snapshot.bestStreak, 0);
    expect(snapshot.topicStats.first.accuracy, 0.0);
    expect(snapshot.topicStats.first.avgAnswerTimeMs, 0);
  });

  test('streak calculation across midnight boundary and missed day', () {
    final now = DateTime(2026, 12, 21, 10, 0);
    final logs = [
      // Earlier 3-day streak: Dec 15, 16, 17
      _log(id: 1, itemId: 1, timestamp: DateTime(2026, 12, 15, 22, 0), wasCorrect: true),
      _log(id: 2, itemId: 1, timestamp: DateTime(2026, 12, 16, 8, 0), wasCorrect: true),
      _log(id: 3, itemId: 1, timestamp: DateTime(2026, 12, 17, 19, 0), wasCorrect: true),
      // Missed Dec 18 & 19 -> streak broken
      // Current 2-day streak across midnight: Dec 20 23:55 and Dec 21 00:05
      _log(id: 4, itemId: 1, timestamp: DateTime(2026, 12, 20, 23, 55), wasCorrect: true),
      _log(id: 5, itemId: 1, timestamp: DateTime(2026, 12, 21, 0, 5), wasCorrect: true),
    ];

    final snapshot = calculator.compute(
      topics: [_topic(1, 'Basics')],
      items: [_item(1)],
      cardStates: [CardState.initial(1)],
      reviewLogs: logs,
      quizSessions: const [],
      now: now,
    );

    expect(snapshot.currentStreak, 2);
    expect(snapshot.bestStreak, 3);
  });

  test('7-day forecast buckets overdue cards on today and ignores > 6 days', () {
    final now = DateTime(2026, 12, 21, 10, 0);
    final items = List.generate(5, (i) => _item(i + 1));
    final states = [
      // Overdue (Dec 19) -> day 0 (today)
      CardState(
        itemId: 1,
        status: CardStatus.learning,
        ease: 2.5,
        intervalDays: 1,
        repetitions: 1,
        lapses: 0,
        dueAt: DateTime(2026, 12, 19),
      ),
      // Due today (Dec 21) -> day 0
      CardState(
        itemId: 2,
        status: CardStatus.learning,
        ease: 2.5,
        intervalDays: 3,
        repetitions: 2,
        lapses: 0,
        dueAt: DateTime(2026, 12, 21, 9, 0),
      ),
      // Due in 2 days (Dec 23) -> day 2
      CardState(
        itemId: 3,
        status: CardStatus.learning,
        ease: 2.5,
        intervalDays: 5,
        repetitions: 2,
        lapses: 0,
        dueAt: DateTime(2026, 12, 23),
      ),
      // Due in 10 days (Dec 31) -> outside 7-day forecast
      CardState(
        itemId: 4,
        status: CardStatus.mature,
        ease: 2.5,
        intervalDays: 25,
        repetitions: 4,
        lapses: 0,
        dueAt: DateTime(2026, 12, 31),
      ),
      // New card -> not in forecast
      CardState.initial(5),
    ];

    final snapshot = calculator.compute(
      topics: [_topic(1, 'Basics')],
      items: items,
      cardStates: states,
      reviewLogs: const [],
      quizSessions: const [],
      now: now,
    );

    expect(snapshot.dueNow, 2);
    expect(snapshot.wordsLearned, 4);
    expect(snapshot.matureWords, 1);
    expect(snapshot.forecast7Days.length, 7);
    expect(snapshot.forecast7Days[0].count, 2);
    expect(snapshot.forecast7Days[1].count, 0);
    expect(snapshot.forecast7Days[2].count, 1);
    expect(snapshot.forecast7Days.skip(3).every((d) => d.count == 0), isTrue);
  });

  test('weak words are sorted by lapses then lowest accuracy', () {
    final now = DateTime(2026, 12, 21, 10, 0);
    final items = [_item(1), _item(2), _item(3)];
    final states = [
      const CardState(
        itemId: 1,
        status: CardStatus.learning,
        ease: 2.0,
        intervalDays: 1,
        repetitions: 1,
        lapses: 3,
      ),
      const CardState(
        itemId: 2,
        status: CardStatus.learning,
        ease: 2.3,
        intervalDays: 1,
        repetitions: 1,
        lapses: 1,
      ),
      const CardState(
        itemId: 3,
        status: CardStatus.mature,
        ease: 2.6,
        intervalDays: 30,
        repetitions: 5,
        lapses: 0,
      ),
    ];
    final logs = [
      _log(id: 1, itemId: 1, timestamp: now, wasCorrect: false),
      _log(id: 2, itemId: 1, timestamp: now, wasCorrect: true),
      _log(id: 3, itemId: 2, timestamp: now, wasCorrect: false),
      _log(id: 4, itemId: 3, timestamp: now, wasCorrect: true),
    ];

    final snapshot = calculator.compute(
      topics: [_topic(1, 'Basics')],
      items: items,
      cardStates: states,
      reviewLogs: logs,
      quizSessions: const [],
      now: now,
    );

    expect(snapshot.weakWords.map((w) => w.item.id).toList(), [1, 2]);
  });
}
