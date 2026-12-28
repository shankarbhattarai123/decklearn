import 'dart:math';

import 'package:decklearn/domain/models/models.dart';
import 'package:decklearn/domain/scheduler/sm2_scheduler.dart';
import 'package:flutter_test/flutter_test.dart';

Item _item(int id) => Item(
      id: id,
      deckId: 1,
      topicId: 1,
      sectionId: 1,
      orderIndex: id,
      front: 'Wort$id',
      back: 'Word$id',
    );

void main() {
  const scheduler = Sm2Scheduler();
  final now = DateTime(2026, 12, 21, 14, 30);

  group('Sm2Scheduler.review', () {
    test('first good review -> 1 day, second good -> 3 days, third -> * ease',
        () {
      var state = CardState.initial(1);

      state = scheduler.review(state, ReviewRating.good, now);
      expect(state.intervalDays, 1);
      expect(state.repetitions, 1);
      expect(state.status, CardStatus.learning);
      expect(state.dueAt, DateTime(2026, 12, 22));

      final day2 = DateTime(2026, 12, 22, 9, 0);
      state = scheduler.review(state, ReviewRating.good, day2);
      expect(state.intervalDays, 3);
      expect(state.repetitions, 2);
      expect(state.dueAt, DateTime(2026, 12, 25));

      final day5 = DateTime(2026, 12, 25, 9, 0);
      state = scheduler.review(state, ReviewRating.good, day5);
      // 3 * 2.5 = 7.5 -> rounds to 8
      expect(state.intervalDays, 8);
      expect(state.repetitions, 3);
      expect(state.dueAt, DateTime(2027, 1, 2));

      final day13 = DateTime(2027, 1, 2, 9, 0);
      state = scheduler.review(state, ReviewRating.good, day13);
      // 8 * 2.5 = 20 -> still learning (< 21)
      expect(state.intervalDays, 20);
      expect(state.status, CardStatus.learning);

      final day33 = DateTime(2027, 1, 22, 9, 0);
      state = scheduler.review(state, ReviewRating.good, day33);
      // 20 * 2.5 = 50 -> mature (>= 21)
      expect(state.intervalDays, 50);
      expect(state.status, CardStatus.mature);
    });

    test('again resets repetitions, lowers ease, re-queues in 10 minutes', () {
      // New card rated again does NOT increment lapses.
      final newCard = CardState.initial(1);
      final afterNewAgain = scheduler.review(newCard, ReviewRating.again, now);
      expect(afterNewAgain.repetitions, 0);
      expect(afterNewAgain.lapses, 0);
      expect(afterNewAgain.ease, closeTo(2.30, 0.0001));
      expect(afterNewAgain.intervalDays, 0);
      expect(afterNewAgain.dueAt, now.add(const Duration(minutes: 10)));

      // Learned card rated again DOES increment lapses.
      final learned = CardState(
        itemId: 1,
        status: CardStatus.learning,
        ease: 2.5,
        intervalDays: 8,
        repetitions: 3,
        lapses: 0,
        dueAt: now,
      );
      final afterAgain = scheduler.review(learned, ReviewRating.again, now);
      expect(afterAgain.repetitions, 0);
      expect(afterAgain.lapses, 1);
      expect(afterAgain.ease, closeTo(2.30, 0.0001));
      expect(afterAgain.intervalDays, 0);
      expect(afterAgain.dueAt, now.add(const Duration(minutes: 10)));
    });

    test('ease never drops below 1.3', () {
      var state = const CardState(
        itemId: 1,
        status: CardStatus.learning,
        ease: 1.4,
        intervalDays: 5,
        repetitions: 2,
        lapses: 1,
      );

      state = scheduler.review(state, ReviewRating.again, now);
      expect(state.ease, closeTo(1.3, 0.0001));

      state = scheduler.review(state, ReviewRating.hard, now);
      expect(state.ease, closeTo(1.3, 0.0001));
    });

    test('hard scales interval by 1.2 (min 1) and lowers ease by 0.15', () {
      const state = CardState(
        itemId: 1,
        status: CardStatus.learning,
        ease: 2.5,
        intervalDays: 10,
        repetitions: 3,
        lapses: 0,
      );

      final next = scheduler.review(state, ReviewRating.hard, now);
      expect(next.intervalDays, 12);
      expect(next.ease, closeTo(2.35, 0.0001));
    });

    test('easy gives at least good + 1 and raises ease by 0.15', () {
      final newCard = CardState.initial(1);
      final next = scheduler.review(newCard, ReviewRating.easy, now);
      // good = 1, round(1 * 1.3) = 1 -> clamped to good + 1 = 2
      expect(next.intervalDays, 2);
      expect(next.ease, closeTo(2.65, 0.0001));
      expect(next.repetitions, 1);
    });

    test('deterministic ±5% fuzz for intervals above 7 days with seeded Random',
        () {
      const state = CardState(
        itemId: 1,
        status: CardStatus.mature,
        ease: 2.5,
        intervalDays: 40,
        repetitions: 5,
        lapses: 0,
      );
      // Base good interval = 40 * 2.5 = 100, ±5% => [95, 105]
      final r1 = scheduler.review(state, ReviewRating.good, now,
          random: Random(42));
      final r2 = scheduler.review(state, ReviewRating.good, now,
          random: Random(42));

      expect(r1.intervalDays, r2.intervalDays);
      expect(r1.intervalDays, inInclusiveRange(95, 105));
    });
  });

  group('Sm2Scheduler.buildTodayQueue', () {
    test('orders due cards oldest-first, caps new & reviews, interleaves by 5',
        () {
      final allItems = List.generate(20, (i) => _item(i + 1));
      final states = <int, CardState>{};

      // Items 1..7 are due (oldest is item 7, newest due is item 1)
      for (var i = 1; i <= 7; i++) {
        states[i] = CardState(
          itemId: i,
          status: CardStatus.learning,
          ease: 2.5,
          intervalDays: 1,
          repetitions: 1,
          lapses: 0,
          dueAt: now.subtract(Duration(hours: i)),
        );
      }
      // Item 8 is not due yet
      states[8] = CardState(
        itemId: 8,
        status: CardStatus.learning,
        ease: 2.5,
        intervalDays: 3,
        repetitions: 2,
        lapses: 0,
        dueAt: now.add(const Duration(days: 1)),
      );
      // Items 9..20 are new (12 new cards)
      for (var i = 9; i <= 20; i++) {
        states[i] = CardState.initial(i);
      }

      final queue = scheduler.buildTodayQueue(
        allItems: allItems,
        statesByItemId: states,
        now: now,
        dailyNewLimit: 7,
        maxReviewsPerDay: 6,
      );

      // 6 due cards (items 7,6,5,4,3,2) + 7 new cards (items 9..15) = 13 total
      expect(queue.length, 13);
      // Interleaved in groups of 5:
      // 5 due: [7, 6, 5, 4, 3], 5 new: [9, 10, 11, 12, 13], 1 due: [2], 2 new: [14, 15]
      expect(
        queue.map((e) => e.id).toList(),
        [7, 6, 5, 4, 3, 9, 10, 11, 12, 13, 2, 14, 15],
      );
    });
  });
}
