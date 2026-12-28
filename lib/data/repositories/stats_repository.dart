import 'package:drift/drift.dart';

import '../../domain/models/models.dart';
import '../db/app_database.dart';

class StatsRepository {
  StatsRepository(this._db);

  final AppDatabase _db;

  Future<DailyStats?> getDailyStats(String date, int deckId) async {
    final row = await _db.statsDao.getDailyStats(date, deckId);
    return row == null ? null : _mapDailyStats(row);
  }

  Future<List<DailyStats>> getDailyStatsForDeck(int deckId) async {
    final rows = await _db.statsDao.getDailyStatsForDeck(deckId);
    return rows.map(_mapDailyStats).toList();
  }

  Future<void> saveDailyStats(DailyStats stats) {
    return _db.statsDao.upsertDailyStats(
      DailyStatsTableCompanion(
        date: Value(stats.date),
        deckId: Value(stats.deckId),
        newLearned: Value(stats.newLearned),
        reviewsDone: Value(stats.reviewsDone),
        quizzesTaken: Value(stats.quizzesTaken),
        mcqAnswered: Value(stats.mcqAnswered),
        correct: Value(stats.correct),
        minutesStudied: Value(stats.minutesStudied),
      ),
    );
  }

  Future<int> saveQuizSession(QuizSession session) {
    return _db.transaction(() async {
      final sessionId = await _db.statsDao.insertQuizSession(
        QuizSessionsCompanion.insert(
          deckId: session.deckId,
          type: session.type,
          startedAt: session.startedAt,
          finishedAt: session.finishedAt,
          totalQuestions: session.totalQuestions,
          correctAnswers: session.correctAnswers,
          topicId: Value(session.topicId),
        ),
      );

      final dateKey = _dateKey(session.finishedAt);
      final existing = await _db.statsDao.getDailyStats(
        dateKey,
        session.deckId,
      );
      await _db.statsDao.upsertDailyStats(
        DailyStatsTableCompanion(
          date: Value(dateKey),
          deckId: Value(session.deckId),
          newLearned: Value(existing?.newLearned ?? 0),
          reviewsDone: Value(existing?.reviewsDone ?? 0),
          quizzesTaken: Value((existing?.quizzesTaken ?? 0) + 1),
          mcqAnswered: Value(existing?.mcqAnswered ?? 0),
          correct: Value(existing?.correct ?? 0),
          minutesStudied: Value(existing?.minutesStudied ?? 0),
        ),
      );

      return sessionId;
    });
  }

  String _dateKey(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Future<List<QuizSession>> getQuizSessionsForDeck(int deckId) async {
    final rows = await _db.statsDao.getQuizSessionsForDeck(deckId);
    return rows.map(_mapQuizSession).toList();
  }

  Future<List<QuizSession>> getAllQuizSessions() async {
    final rows = await _db.statsDao.getAllQuizSessions();
    return rows.map(_mapQuizSession).toList();
  }

  QuizSession _mapQuizSession(QuizSessionRow r) => QuizSession(
        id: r.id,
        deckId: r.deckId,
        type: r.type,
        startedAt: r.startedAt,
        finishedAt: r.finishedAt,
        totalQuestions: r.totalQuestions,
        correctAnswers: r.correctAnswers,
        topicId: r.topicId,
      );

  DailyStats _mapDailyStats(DailyStatsRow row) => DailyStats(
        date: row.date,
        deckId: row.deckId,
        newLearned: row.newLearned,
        reviewsDone: row.reviewsDone,
        quizzesTaken: row.quizzesTaken,
        mcqAnswered: row.mcqAnswered,
        correct: row.correct,
        minutesStudied: row.minutesStudied,
      );
}
