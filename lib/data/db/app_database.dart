import 'package:drift/drift.dart';

import 'card_dao.dart';
import 'database_connection.dart';
import 'deck_dao.dart';
import 'settings_dao.dart';
import 'stats_dao.dart';
import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Decks,
    Topics,
    Sections,
    Items,
    CardStates,
    ReviewLogs,
    QuizSessions,
    StudyPlanDays,
    DailyStatsTable,
    SettingsTable,
  ],
  daos: [DeckDao, CardDao, StatsDao, SettingsDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? openPersistentConnection());

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
        },
        onUpgrade: (m, from, to) async {
          // Future schema migrations will be added here.
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}
