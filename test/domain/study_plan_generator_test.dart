import 'package:decklearn/domain/models/models.dart';
import 'package:decklearn/domain/plan/study_plan_generator.dart';
import 'package:flutter_test/flutter_test.dart';

(List<Topic>, List<Item>) _syntheticDeck({
  required int topicCount,
  required int itemsPerTopic,
  int sectionsPerTopic = 4,
}) {
  final topics = <Topic>[];
  final items = <Item>[];
  var itemId = 1;
  var sectionId = 1;

  for (var t = 0; t < topicCount; t++) {
    final topicId = t + 1;
    topics.add(
      Topic(
        id: topicId,
        deckId: 1,
        orderIndex: t,
        title: 'Category $topicId',
      ),
    );
    final perSection = (itemsPerTopic / sectionsPerTopic).ceil();
    var createdInTopic = 0;
    for (var s = 0; s < sectionsPerTopic && createdInTopic < itemsPerTopic; s++) {
      final sid = sectionId++;
      for (var k = 0; k < perSection && createdInTopic < itemsPerTopic; k++) {
        items.add(
          Item(
            id: itemId,
            deckId: 1,
            topicId: topicId,
            sectionId: sid,
            orderIndex: k,
            front: 'Wort$itemId',
            back: 'Word$itemId',
          ),
        );
        itemId++;
        createdInTopic++;
      }
    }
  }
  return (topics, items);
}

void main() {
  const generator = StudyPlanGenerator();

  test('30-day plan for 2,000-item synthetic deck satisfies every §7 rule', () {
    final (topics, items) = _syntheticDeck(topicCount: 20, itemsPerTopic: 100);
    final result = generator.generate(
      deckId: 1,
      topics: topics,
      items: items,
      targetDays: 30,
      maxNewPerDay: 120,
    );

    expect(result.hasWarning, isFalse);
    expect(result.days.length, 30);

    // Review days land every 7th day (days 7, 14, 21).
    for (final reviewDayNum in [7, 14, 21]) {
      final day = result.days.firstWhere((d) => d.dayNumber == reviewDayNum);
      expect(day.kind, StudyPlanDayKind.review);
    }

    // Last 4 days (27..30) are finalReview / test.
    expect(result.days[26].kind, StudyPlanDayKind.finalReview);
    expect(result.days[27].kind, StudyPlanDayKind.finalReview);
    expect(result.days[28].kind, StudyPlanDayKind.finalReview);
    expect(result.days[29].kind, StudyPlanDayKind.test);

    // No learn day exceeds maxNewPerDay, and every item appears exactly once.
    final allScheduledIds = <int>[];
    for (final day in result.days) {
      if (day.kind == StudyPlanDayKind.learn) {
        expect(day.itemIds.length, lessThanOrEqualTo(120));
      }
      allScheduledIds.addAll(day.itemIds);
    }
    expect(allScheduledIds.length, 2000);
    expect(allScheduledIds.toSet().length, 2000);
  });

  test('seed-sized 40-item deck generates 30 days with every item once', () {
    final (topics, items) = _syntheticDeck(topicCount: 3, itemsPerTopic: 14);
    final result = generator.generate(
      deckId: 1,
      topics: topics,
      items: items,
      targetDays: 30,
      maxNewPerDay: 120,
    );

    expect(result.hasWarning, isFalse);
    expect(result.days.length, 30);
    final scheduled = result.days.expand((d) => d.itemIds).toList();
    expect(scheduled.length, items.length);
    expect(scheduled.toSet().length, items.length);
  });

  test('returns warning with minimumRecommendedDays when targetDays is too small',
      () {
    final (topics, items) = _syntheticDeck(topicCount: 20, itemsPerTopic: 100);
    final result = generator.generate(
      deckId: 1,
      topics: topics,
      items: items,
      targetDays: 10,
      maxNewPerDay: 120,
    );

    expect(result.hasWarning, isTrue);
    expect(result.minimumRecommendedDays, isNotNull);
    expect(result.minimumRecommendedDays!, greaterThan(10));
    expect(result.days.length, 10);
    for (final day in result.days) {
      expect(day.itemIds.length, lessThanOrEqualTo(120));
    }
  });

  test('regeneration preserves completed days and learned items untouched', () {
    final (topics, items) = _syntheticDeck(topicCount: 4, itemsPerTopic: 10);
    final initial = generator.generate(
      deckId: 1,
      topics: topics,
      items: items,
      targetDays: 15,
    );

    // Mark day 1 and day 2 completed.
    final completed = [
      StudyPlanDay(
        id: 1,
        deckId: 1,
        dayNumber: initial.days[0].dayNumber,
        kind: initial.days[0].kind,
        title: initial.days[0].title,
        topicIds: initial.days[0].topicIds,
        itemIds: initial.days[0].itemIds,
        completedAt: DateTime(2026, 12, 21),
        recallPercent: 92.0,
      ),
      StudyPlanDay(
        id: 2,
        deckId: 1,
        dayNumber: initial.days[1].dayNumber,
        kind: initial.days[1].kind,
        title: initial.days[1].title,
        topicIds: initial.days[1].topicIds,
        itemIds: initial.days[1].itemIds,
        completedAt: DateTime(2026, 12, 22),
        recallPercent: 88.0,
      ),
    ];

    // Also mark one extra item as already learned outside completed days.
    final extraLearnedId = items.last.id;

    final regenerated = generator.generate(
      deckId: 1,
      topics: topics,
      items: items,
      targetDays: 20,
      existingCompletedDays: completed,
      learnedItemIds: {extraLearnedId},
    );

    expect(regenerated.days.length, 20);
    // Completed days are preserved verbatim.
    expect(regenerated.days[0].completedAt, DateTime(2026, 12, 21));
    expect(regenerated.days[0].recallPercent, 92.0);
    expect(regenerated.days[0].itemIds, completed[0].itemIds);
    expect(regenerated.days[1].completedAt, DateTime(2026, 12, 22));
    expect(regenerated.days[1].itemIds, completed[1].itemIds);

    // Remaining days do NOT re-schedule completed or learned items.
    final newDaysItems = regenerated.days.skip(2).expand((d) => d.itemIds).toSet();
    expect(newDaysItems.contains(extraLearnedId), isFalse);
    for (final id in completed.expand((d) => d.itemIds)) {
      expect(newDaysItems.contains(id), isFalse);
    }

    // All non-extra-learned items appear exactly once.
    final allScheduled = regenerated.days.expand((d) => d.itemIds).toList();
    expect(allScheduled.length, items.length - 1);
    expect(allScheduled.toSet().length, items.length - 1);
  });
}
