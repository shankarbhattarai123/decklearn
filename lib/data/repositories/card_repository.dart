import 'package:drift/drift.dart';

import '../../domain/models/models.dart';
import '../db/app_database.dart';

class CardRepository {
  CardRepository(this._db);

  final AppDatabase _db;

  Future<CardState?> getCardState(int itemId) async {
    final row = await _db.cardDao.getCardState(itemId);
    return row == null ? null : _mapCardState(row);
  }

  Future<List<CardState>> getCardStatesForDeck(int deckId) async {
    final rows = await _db.cardDao.getCardStatesForDeck(deckId);
    return rows.map(_mapCardState).toList();
  }

  Future<List<CardState>> getAllCardStates() async {
    final rows = await _db.cardDao.getAllCardStates();
    return rows.map(_mapCardState).toList();
  }

  Future<void> saveCardState(CardState state) {
    return _db.cardDao.upsertCardState(
      CardStatesCompanion(
        itemId: Value(state.itemId),
        status: Value(state.status.wireValue),
        ease: Value(state.ease),
        intervalDays: Value(state.intervalDays),
        repetitions: Value(state.repetitions),
        lapses: Value(state.lapses),
        dueAt: Value(state.dueAt),
        lastReviewedAt: Value(state.lastReviewedAt),
        introducedOnDay: Value(state.introducedOnDay),
      ),
    );
  }

  /// Atomically persists an updated [CardState], appends a [ReviewEvent],
  /// and increments today's [DailyStats] row.
  Future<int> recordReview({
    required CardState updatedState,
    required ReviewEvent event,
    CardState? previousState,
  }) {
    return _db.transaction(() async {
      await saveCardState(updatedState);
      final logId = await _db.cardDao.insertReviewLog(
        ReviewLogsCompanion.insert(
          itemId: event.itemId,
          deckId: event.deckId,
          timestamp: event.timestamp,
          mode: event.mode.wireValue,
          rating: Value(event.rating),
          wasCorrect: event.wasCorrect,
          timeMs: event.timeMs,
          quizSessionId: Value(event.quizSessionId),
          intervalBefore: event.intervalBefore,
          intervalAfter: event.intervalAfter,
        ),
      );

      final dateKey = _dateKey(event.timestamp);
      final existingStats = await _db.statsDao.getDailyStats(
        dateKey,
        event.deckId,
      );
      final wasNew = previousState?.status == CardStatus.newCard;
      final isMcq = event.mode == ReviewMode.mcqForward ||
          event.mode == ReviewMode.mcqReverse;

      await _db.statsDao.upsertDailyStats(
        DailyStatsTableCompanion(
          date: Value(dateKey),
          deckId: Value(event.deckId),
          newLearned: Value((existingStats?.newLearned ?? 0) + (wasNew ? 1 : 0)),
          reviewsDone: Value((existingStats?.reviewsDone ?? 0) + 1),
          quizzesTaken: Value(existingStats?.quizzesTaken ?? 0),
          mcqAnswered:
              Value((existingStats?.mcqAnswered ?? 0) + (isMcq ? 1 : 0)),
          correct:
              Value((existingStats?.correct ?? 0) + (event.wasCorrect ? 1 : 0)),
          minutesStudied: Value(existingStats?.minutesStudied ?? 0),
        ),
      );

      return logId;
    });
  }

  /// Atomically reverts a previously recorded flashcard review.
  Future<void> undoReview({
    required int reviewLogId,
    required CardState previousState,
    required int deckId,
    required DateTime timestamp,
    required bool wasCorrect,
  }) {
    return _db.transaction(() async {
      await saveCardState(previousState);
      await _db.cardDao.deleteReviewLog(reviewLogId);

      final dateKey = _dateKey(timestamp);
      final existingStats = await _db.statsDao.getDailyStats(dateKey, deckId);
      if (existingStats != null) {
        final wasNew = previousState.status == CardStatus.newCard;
        int clampZero(int v) => v < 0 ? 0 : v;
        await _db.statsDao.upsertDailyStats(
          DailyStatsTableCompanion(
            date: Value(dateKey),
            deckId: Value(deckId),
            newLearned: Value(
              clampZero(existingStats.newLearned - (wasNew ? 1 : 0)),
            ),
            reviewsDone: Value(clampZero(existingStats.reviewsDone - 1)),
            quizzesTaken: Value(existingStats.quizzesTaken),
            mcqAnswered: Value(existingStats.mcqAnswered),
            correct: Value(
              clampZero(existingStats.correct - (wasCorrect ? 1 : 0)),
            ),
            minutesStudied: Value(existingStats.minutesStudied),
          ),
        );
      }
    });
  }

  String _dateKey(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Future<List<ReviewEvent>> getReviewLogsForDeck(int deckId) async {
    final rows = await _db.cardDao.getReviewLogsForDeck(deckId);
    return rows.map(_mapReviewLog).toList();
  }

  Future<List<ReviewEvent>> getAllReviewLogs() async {
    final rows = await _db.cardDao.getAllReviewLogs();
    return rows.map(_mapReviewLog).toList();
  }

  ReviewEvent _mapReviewLog(ReviewLogRow r) => ReviewEvent(
        id: r.id,
        itemId: r.itemId,
        deckId: r.deckId,
        timestamp: r.timestamp,
        mode: ReviewMode.fromWireValue(r.mode),
        rating: r.rating,
        wasCorrect: r.wasCorrect,
        timeMs: r.timeMs,
        quizSessionId: r.quizSessionId,
        intervalBefore: r.intervalBefore,
        intervalAfter: r.intervalAfter,
      );

  CardState _mapCardState(CardStateRow row) => CardState(
        itemId: row.itemId,
        status: CardStatus.fromWireValue(row.status),
        ease: row.ease,
        intervalDays: row.intervalDays,
        repetitions: row.repetitions,
        lapses: row.lapses,
        dueAt: row.dueAt,
        lastReviewedAt: row.lastReviewedAt,
        introducedOnDay: row.introducedOnDay,
      );
}
