import 'dart:convert';

import 'package:drift/drift.dart';

import '../../core/clock.dart';
import '../../domain/models/models.dart';
import '../../domain/plan/study_plan_generator.dart';
import '../db/app_database.dart';
import 'card_repository.dart';
import 'deck_repository.dart';

class PlanRepository {
  PlanRepository(
    this._db,
    this._deckRepo,
    this._cardRepo,
    this._generator,
    this._clock,
  );

  final AppDatabase _db;
  final DeckRepository _deckRepo;
  final CardRepository _cardRepo;
  final StudyPlanGenerator _generator;
  final Clock _clock;

  Future<List<StudyPlanDay>> getPlanDaysForDeck(int deckId) async {
    final rows = await (_db.select(_db.studyPlanDays)
          ..where((t) => t.deckId.equals(deckId))
          ..orderBy([(t) => OrderingTerm.asc(t.dayNumber)]))
        .get();
    return rows.map(_mapRow).toList();
  }

  /// Ensures a study plan exists for [deckId]; generates and saves one if empty.
  Future<List<StudyPlanDay>> ensurePlanExists(int deckId) async {
    final existing = await getPlanDaysForDeck(deckId);
    if (existing.isNotEmpty) return existing;

    final deck = await _deckRepo.getDeckById(deckId);
    if (deck == null) return const [];

    await regeneratePlan(
      deckId: deckId,
      targetDays: deck.targetDays,
      dailyNewLimit: deck.dailyNewLimit,
    );
    return getPlanDaysForDeck(deckId);
  }

  /// Regenerates the study plan for [deckId] inside a single transaction,
  /// keeping completed days and already-learned items untouched.
  Future<StudyPlanResult> regeneratePlan({
    required int deckId,
    required int targetDays,
    required int dailyNewLimit,
  }) async {
    final topics = await _deckRepo.getTopicsForDeck(deckId);
    final items = await _deckRepo.getItemsForDeck(deckId);
    final states = await _cardRepo.getCardStatesForDeck(deckId);
    final existingDays = await getPlanDaysForDeck(deckId);

    final completedDays =
        existingDays.where((d) => d.completedAt != null).toList();
    final learnedItemIds = states
        .where((s) => s.status != CardStatus.newCard)
        .map((s) => s.itemId)
        .toSet();

    final result = _generator.generate(
      deckId: deckId,
      topics: topics,
      items: items,
      targetDays: targetDays,
      maxNewPerDay: StudyPlanGenerator.defaultMaxNewPerDay,
      existingCompletedDays: completedDays,
      learnedItemIds: learnedItemIds,
    );

    await _db.transaction(() async {
      await (_db.update(_db.decks)..where((t) => t.id.equals(deckId))).write(
        DecksCompanion(
          targetDays: Value(targetDays),
          dailyNewLimit: Value(dailyNewLimit),
        ),
      );

      await (_db.delete(_db.studyPlanDays)
            ..where((t) => t.deckId.equals(deckId)))
          .go();

      await _db.batch((b) {
        b.insertAll(
          _db.studyPlanDays,
          result.days
              .map(
                (d) => StudyPlanDaysCompanion.insert(
                  deckId: deckId,
                  dayNumber: d.dayNumber,
                  kind: d.kind.wireValue,
                  title: d.title,
                  topicIds: jsonEncode(d.topicIds),
                  itemIds: jsonEncode(d.itemIds),
                  completedAt: Value(d.completedAt),
                  recallPercent: Value(d.recallPercent),
                ),
              )
              .toList(),
        );
      });
    });

    final persisted = await getPlanDaysForDeck(deckId);
    return StudyPlanResult(
      days: persisted,
      warning: result.warning,
      minimumRecommendedDays: result.minimumRecommendedDays,
    );
  }

  Future<void> setDayCompleted({
    required int dayId,
    required bool completed,
    double? recallPercent,
  }) async {
    await (_db.update(_db.studyPlanDays)..where((t) => t.id.equals(dayId)))
        .write(
      StudyPlanDaysCompanion(
        completedAt: Value(completed ? _clock() : null),
        recallPercent: Value(completed ? recallPercent : null),
      ),
    );
  }

  StudyPlanDay _mapRow(StudyPlanDayRow r) {
    final topicIds = (jsonDecode(r.topicIds) as List<dynamic>)
        .map((e) => (e as num).toInt())
        .toList();
    final itemIds = (jsonDecode(r.itemIds) as List<dynamic>)
        .map((e) => (e as num).toInt())
        .toList();
    return StudyPlanDay(
      id: r.id,
      deckId: r.deckId,
      dayNumber: r.dayNumber,
      kind: StudyPlanDayKind.fromWireValue(r.kind),
      title: r.title,
      topicIds: topicIds,
      itemIds: itemIds,
      completedAt: r.completedAt,
      recallPercent: r.recallPercent,
    );
  }
}
