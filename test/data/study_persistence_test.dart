import 'dart:io';

import 'package:decklearn/data/db/app_database.dart';
import 'package:decklearn/data/repositories/card_repository.dart';
import 'package:decklearn/data/repositories/deck_repository.dart';
import 'package:decklearn/data/repositories/stats_repository.dart';
import 'package:decklearn/data/seed/seed_loader.dart';
import 'package:decklearn/domain/models/models.dart';
import 'package:decklearn/domain/scheduler/sm2_scheduler.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late DeckRepository deckRepo;
  late CardRepository cardRepo;
  late StatsRepository statsRepo;
  const scheduler = Sm2Scheduler();
  final fixedNow = DateTime(2026, 12, 21, 10, 0);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    deckRepo = DeckRepository(db, () => fixedNow);
    cardRepo = CardRepository(db);
    statsRepo = StatsRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('recordReview updates card_state, review_log, daily_stats and undo reverts all',
      () async {
    final loader = SeedLoader(
      deckRepo,
      assetLoader: (path) => File(path).readAsString(),
    );
    final deck = (await loader.ensureSeeded())!;
    final item = (await deckRepo.getItemsForDeck(deck.id)).first;
    final initialState = (await cardRepo.getCardState(item.id))!;

    final nextState = scheduler.review(initialState, ReviewRating.good, fixedNow);
    final logId = await cardRepo.recordReview(
      updatedState: nextState,
      previousState: initialState,
      event: ReviewEvent(
        id: 0,
        itemId: item.id,
        deckId: deck.id,
        timestamp: fixedNow,
        mode: ReviewMode.flashcard,
        rating: ReviewRating.good.value,
        wasCorrect: true,
        timeMs: 1200,
        intervalBefore: initialState.intervalDays,
        intervalAfter: nextState.intervalDays,
      ),
    );

    final persisted = (await cardRepo.getCardState(item.id))!;
    expect(persisted.status, CardStatus.learning);
    expect(persisted.intervalDays, 1);
    expect(persisted.dueAt, DateTime(2026, 12, 22));

    final daily = (await statsRepo.getDailyStats('2026-12-21', deck.id))!;
    expect(daily.newLearned, 1);
    expect(daily.reviewsDone, 1);
    expect(daily.correct, 1);

    expect((await cardRepo.getReviewLogsForDeck(deck.id)).length, 1);

    // Undo restores everything cleanly.
    await cardRepo.undoReview(
      reviewLogId: logId,
      previousState: initialState,
      deckId: deck.id,
      timestamp: fixedNow,
      wasCorrect: true,
    );

    final reverted = (await cardRepo.getCardState(item.id))!;
    expect(reverted.status, CardStatus.newCard);
    expect(reverted.intervalDays, 0);
    expect(reverted.dueAt, isNull);
    expect(await cardRepo.getReviewLogsForDeck(deck.id), isEmpty);

    final revertedDaily = (await statsRepo.getDailyStats('2026-12-21', deck.id))!;
    expect(revertedDaily.newLearned, 0);
    expect(revertedDaily.reviewsDone, 0);
    expect(revertedDaily.correct, 0);
  });
}
