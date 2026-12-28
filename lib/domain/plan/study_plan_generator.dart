import 'dart:math';

import '../models/models.dart';

class StudyPlanResult {
  const StudyPlanResult({
    required this.days,
    this.warning,
    this.minimumRecommendedDays,
  });

  final List<StudyPlanDay> days;
  final String? warning;
  final int? minimumRecommendedDays;

  bool get hasWarning => warning != null;
}

class StudyPlanGenerator {
  const StudyPlanGenerator();

  static const int defaultTargetDays = 30;
  static const int defaultMaxNewPerDay = 120;
  static const int reviewInterval = 7;
  static const int defaultFinalDays = 4;

  /// Generates a study plan for [items] grouped by [topics].
  ///
  /// When [existingCompletedDays] and [learnedItemIds] are supplied (plan
  /// regeneration), completed days are preserved verbatim and only unlearned
  /// items are scheduled into the remaining days.
  StudyPlanResult generate({
    required int deckId,
    required List<Topic> topics,
    required List<Item> items,
    int targetDays = defaultTargetDays,
    int maxNewPerDay = defaultMaxNewPerDay,
    List<StudyPlanDay> existingCompletedDays = const [],
    Set<int> learnedItemIds = const {},
  }) {
    final safeTargetDays = max(1, targetDays);
    final safeMaxNew = max(1, maxNewPerDay);

    // Preserve completed days verbatim during regeneration.
    final completedSorted = List<StudyPlanDay>.of(existingCompletedDays)
      ..sort((a, b) => a.dayNumber.compareTo(b.dayNumber));
    final preservedItemIds = <int>{
      ...learnedItemIds,
      for (final d in completedSorted) ...d.itemIds,
    };

    final unlearnedItems =
        items.where((i) => !preservedItemIds.contains(i.id)).toList();

    final remainingDayCount = max(0, safeTargetDays - completedSorted.length);
    if (remainingDayCount == 0) {
      return StudyPlanResult(days: completedSorted);
    }

    final startDayNumber = completedSorted.isEmpty
        ? 1
        : completedSorted.last.dayNumber + 1;

    // 1. Reserve final days (last 4 days for >= 7 remaining days; scaled down for tiny plans).
    final int finalDaysCount;
    if (remainingDayCount >= 7) {
      finalDaysCount = defaultFinalDays;
    } else if (remainingDayCount >= 3) {
      finalDaysCount = 1;
    } else {
      finalDaysCount = 0;
    }

    final firstFinalDay = startDayNumber + remainingDayCount - finalDaysCount;

    // 2. Classify each remaining day into learn / review / finalReview / test.
    final daySlots = <_DaySlot>[];
    for (var offset = 0; offset < remainingDayCount; offset++) {
      final dayNumber = startDayNumber + offset;
      if (finalDaysCount > 0 && dayNumber >= firstFinalDay) {
        final isLast = dayNumber == startDayNumber + remainingDayCount - 1;
        daySlots.add(
          _DaySlot(
            dayNumber: dayNumber,
            kind: isLast ? StudyPlanDayKind.test : StudyPlanDayKind.finalReview,
          ),
        );
      } else if (dayNumber % reviewInterval == 0) {
        daySlots.add(
          _DaySlot(dayNumber: dayNumber, kind: StudyPlanDayKind.review),
        );
      } else {
        daySlots.add(
          _DaySlot(dayNumber: dayNumber, kind: StudyPlanDayKind.learn),
        );
      }
    }

    // Guarantee at least one learn day if there are unlearned items.
    var learnSlots =
        daySlots.where((s) => s.kind == StudyPlanDayKind.learn).toList();
    if (learnSlots.isEmpty && unlearnedItems.isNotEmpty) {
      daySlots.first.kind = StudyPlanDayKind.learn;
      learnSlots = [daySlots.first];
    }

    // 3. Check capacity against maxNewPerDay and compute warning if needed.
    String? warning;
    int? minimumRecommendedDays;
    final totalCapacity = learnSlots.length * safeMaxNew;
    if (unlearnedItems.length > totalCapacity) {
      final neededLearnDays = (unlearnedItems.length / safeMaxNew).ceil();
      // Account for 1 review day per 6 learn days + 4 final days.
      final neededReviewDays = neededLearnDays ~/ (reviewInterval - 1);
      minimumRecommendedDays =
          completedSorted.length + neededLearnDays + neededReviewDays + defaultFinalDays;
      warning =
          '${unlearnedItems.length} items exceed the $safeMaxNew/day limit for '
          '$safeTargetDays days. Recommend at least $minimumRecommendedDays days.';
    }

    // 4. Group unlearned items by topic (in topic order) and by section within topic.
    final topicById = {for (final t in topics) t.id: t};
    final orderedTopics = List<Topic>.of(topics)
      ..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));

    final itemsByTopicId = <int, List<Item>>{};
    for (final item in unlearnedItems) {
      itemsByTopicId.putIfAbsent(item.topicId, () => []).add(item);
    }

    // Build section-level chunks so splitting prefers section boundaries.
    final sectionChunks = <_ItemChunk>[];
    for (final topic in orderedTopics) {
      final topicItems = itemsByTopicId[topic.id];
      if (topicItems == null || topicItems.isEmpty) continue;

      final bySection = <int, List<Item>>{};
      final sectionOrder = <int>[];
      for (final item in topicItems) {
        if (!bySection.containsKey(item.sectionId)) {
          sectionOrder.add(item.sectionId);
          bySection[item.sectionId] = [];
        }
        bySection[item.sectionId]!.add(item);
      }

      for (final sectionId in sectionOrder) {
        sectionChunks.add(
          _ItemChunk(topicId: topic.id, items: bySection[sectionId]!),
        );
      }
    }

    // 5. Fill learn days up to dailyTarget (capped at safeMaxNew).
    if (learnSlots.isNotEmpty && sectionChunks.isNotEmpty) {
      final rawTarget = (unlearnedItems.length / learnSlots.length).ceil();
      final dailyTarget = min(safeMaxNew, max(1, rawTarget));

      var slotIdx = 0;
      var chunkIdx = 0;
      var itemOffsetInChunk = 0;

      while (chunkIdx < sectionChunks.length && slotIdx < learnSlots.length) {
        final slot = learnSlots[slotIdx];
        final remainingLearnDays = learnSlots.length - slotIdx;
        final remainingItemsTotal =
            _countRemaining(sectionChunks, chunkIdx, itemOffsetInChunk);

        // Compute target for this slot + remaining learn days combined.
        final totalForRemainingSlots = slot.itemIds.length + remainingItemsTotal;
        final dynamicTarget = min(
          safeMaxNew,
          max(dailyTarget, (totalForRemainingSlots / remainingLearnDays).ceil()),
        );

        final chunk = sectionChunks[chunkIdx];
        final chunkRemaining = chunk.items.length - itemOffsetInChunk;
        final hardSpaceLeft = safeMaxNew - slot.itemIds.length;
        final spaceLeft = slotIdx == learnSlots.length - 1
            ? hardSpaceLeft
            : (dynamicTarget - slot.itemIds.length);

        if (hardSpaceLeft <= 0) {
          slotIdx++;
          continue;
        }

        // If the whole section fits in remaining target, add it.
        if (chunkRemaining <= spaceLeft) {
          slot.addItems(
            chunk.topicId,
            chunk.items.sublist(itemOffsetInChunk),
          );
          chunkIdx++;
          itemOffsetInChunk = 0;
        } else if (slot.itemIds.isNotEmpty &&
            chunkRemaining <= safeMaxNew &&
            slotIdx + 1 < learnSlots.length &&
            (remainingLearnDays - 1) * safeMaxNew >= remainingItemsTotal) {
          // Start the next section cleanly on the next day when capacity permits.
          slotIdx++;
        } else {
          // Fill remaining space on this day, splitting cleanly at item boundary.
          final take = min(chunkRemaining, min(hardSpaceLeft, max(1, spaceLeft)));
          slot.addItems(
            chunk.topicId,
            chunk.items.sublist(itemOffsetInChunk, itemOffsetInChunk + take),
          );
          itemOffsetInChunk += take;
          if (itemOffsetInChunk >= chunk.items.length) {
            chunkIdx++;
            itemOffsetInChunk = 0;
          }
          if (slot.itemIds.length >= dynamicTarget &&
              slotIdx + 1 < learnSlots.length) {
            slotIdx++;
          }
        }
      }
    }

    // 6. Build final StudyPlanDay models with readable titles.
    final generatedDays = <StudyPlanDay>[...completedSorted];
    final seenTopicsSoFar = <int>[
      for (final d in completedSorted) ...d.topicIds,
    ];

    for (final slot in daySlots) {
      final String title;
      List<int> slotTopics = List<int>.of(slot.topicIds);
      switch (slot.kind) {
        case StudyPlanDayKind.learn:
          for (final tid in slotTopics) {
            if (!seenTopicsSoFar.contains(tid)) {
              seenTopicsSoFar.add(tid);
            }
          }
          if (slotTopics.isEmpty) {
            title = 'Day ${slot.dayNumber} — Consolidation & Catch-up';
          } else {
            final names = slotTopics
                .map((id) => topicById[id]?.title ?? 'Topic $id')
                .toList();
            title = 'Day ${slot.dayNumber} — ${names.join(' + ')}';
          }
        case StudyPlanDayKind.review:
          slotTopics = List<int>.of(seenTopicsSoFar);
          title = 'Day ${slot.dayNumber} — Weekly Review';
        case StudyPlanDayKind.finalReview:
          slotTopics = orderedTopics.map((t) => t.id).toList();
          title = 'Day ${slot.dayNumber} — Final Review';
        case StudyPlanDayKind.test:
          slotTopics = orderedTopics.map((t) => t.id).toList();
          title = 'Day ${slot.dayNumber} — Final Self-Test';
      }

      generatedDays.add(
        StudyPlanDay(
          id: 0,
          deckId: deckId,
          dayNumber: slot.dayNumber,
          kind: slot.kind,
          title: title,
          topicIds: slotTopics,
          itemIds: List<int>.of(slot.itemIds),
        ),
      );
    }

    return StudyPlanResult(
      days: generatedDays,
      warning: warning,
      minimumRecommendedDays: minimumRecommendedDays,
    );
  }

  int _countRemaining(
    List<_ItemChunk> chunks,
    int chunkIdx,
    int itemOffset,
  ) {
    if (chunkIdx >= chunks.length) return 0;
    var sum = chunks[chunkIdx].items.length - itemOffset;
    for (var i = chunkIdx + 1; i < chunks.length; i++) {
      sum += chunks[i].items.length;
    }
    return sum;
  }
}

class _ItemChunk {
  const _ItemChunk({required this.topicId, required this.items});

  final int topicId;
  final List<Item> items;
}

class _DaySlot {
  _DaySlot({required this.dayNumber, required this.kind});

  final int dayNumber;
  StudyPlanDayKind kind;
  final List<int> topicIds = [];
  final List<int> itemIds = [];

  void addItems(int topicId, List<Item> items) {
    if (items.isEmpty) return;
    if (!topicIds.contains(topicId)) {
      topicIds.add(topicId);
    }
    for (final item in items) {
      itemIds.add(item.id);
    }
  }
}
