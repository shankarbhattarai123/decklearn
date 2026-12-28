import 'dart:io';

import 'package:decklearn/data/db/app_database.dart';
import 'package:decklearn/data/repositories/card_repository.dart';
import 'package:decklearn/data/repositories/deck_repository.dart';
import 'package:decklearn/data/repositories/plan_repository.dart';
import 'package:decklearn/data/seed/seed_loader.dart';
import 'package:decklearn/domain/plan/study_plan_generator.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late DeckRepository deckRepo;
  late CardRepository cardRepo;
  late PlanRepository planRepo;
  final fixedNow = DateTime(2026, 12, 21, 10, 0);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    deckRepo = DeckRepository(db, () => fixedNow);
    cardRepo = CardRepository(db);
    planRepo = PlanRepository(
      db,
      deckRepo,
      cardRepo,
      const StudyPlanGenerator(),
      () => fixedNow,
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('ensurePlanExists generates 30 days and regeneration keeps completed days',
      () async {
    final loader = SeedLoader(
      deckRepo,
      assetLoader: (path) => File(path).readAsString(),
    );
    final deck = (await loader.ensureSeeded())!;

    final days = await planRepo.ensurePlanExists(deck.id);
    expect(days.length, 30);

    // Mark day 1 completed.
    await planRepo.setDayCompleted(
      dayId: days.first.id,
      completed: true,
      recallPercent: 95.0,
    );

    // Regenerate to 45 days.
    final regenerated = await planRepo.regeneratePlan(
      deckId: deck.id,
      targetDays: 45,
      dailyNewLimit: 15,
    );

    expect(regenerated.days.length, 45);
    expect(regenerated.days.first.completedAt, fixedNow);
    expect(regenerated.days.first.recallPercent, 95.0);
    expect(regenerated.days.first.itemIds, days.first.itemIds);

    final updatedDeck = (await deckRepo.getDeckById(deck.id))!;
    expect(updatedDeck.targetDays, 45);
    expect(updatedDeck.dailyNewLimit, 15);
  });
}
