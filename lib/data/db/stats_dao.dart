import 'package:drift/drift.dart';

import 'app_database.dart';
import 'tables.dart';

part 'stats_dao.g.dart';

@DriftAccessor(tables: [DailyStatsTable, QuizSessions, ReviewLogs])
class StatsDao extends DatabaseAccessor<AppDatabase> with _$StatsDaoMixin {
  StatsDao(super.db);

  Future<DailyStatsRow?> getDailyStats(String date, int deckId) {
    return (select(dailyStatsTable)
          ..where((t) => t.date.equals(date) & t.deckId.equals(deckId)))
        .getSingleOrNull();
  }

  Future<List<DailyStatsRow>> getDailyStatsForDeck(int deckId) {
    return (select(dailyStatsTable)
          ..where((t) => t.deckId.equals(deckId))
          ..orderBy([(t) => OrderingTerm.asc(t.date)]))
        .get();
  }

  Future<void> upsertDailyStats(DailyStatsTableCompanion entry) {
    return into(dailyStatsTable).insertOnConflictUpdate(entry);
  }

  Future<int> insertQuizSession(QuizSessionsCompanion entry) {
    return into(quizSessions).insert(entry);
  }

  Future<List<QuizSessionRow>> getQuizSessionsForDeck(int deckId) {
    return (select(quizSessions)
          ..where((t) => t.deckId.equals(deckId))
          ..orderBy([(t) => OrderingTerm.desc(t.finishedAt)]))
        .get();
  }

  Future<List<QuizSessionRow>> getAllQuizSessions() {
    return (select(quizSessions)
          ..orderBy([(t) => OrderingTerm.desc(t.finishedAt)]))
        .get();
  }
}
