import 'package:drift/drift.dart';

@DataClassName('DeckRow')
class Decks extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get sourceFileName => text()();
  IntColumn get sourcePageCount => integer()();
  DateTimeColumn get createdAt => dateTime()();
  TextColumn get schemaJson => text()();
  IntColumn get targetDays => integer().withDefault(const Constant(30))();
  IntColumn get dailyNewLimit => integer().withDefault(const Constant(20))();
  DateTimeColumn get startedAt => dateTime().nullable()();
}

@DataClassName('TopicRow')
@TableIndex(name: 'idx_topics_deck_id', columns: {#deckId})
class Topics extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get deckId =>
      integer().references(Decks, #id, onDelete: KeyAction.cascade)();
  IntColumn get orderIndex => integer()();
  TextColumn get title => text()();
  TextColumn get subtitle => text().nullable()();
  TextColumn get sourceLabel => text().nullable()();
  IntColumn get firstPage => integer().nullable()();
  IntColumn get lastPage => integer().nullable()();
  TextColumn get notes => text().nullable()();
}

@DataClassName('SectionRow')
@TableIndex(name: 'idx_sections_topic_id', columns: {#topicId})
class Sections extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get topicId =>
      integer().references(Topics, #id, onDelete: KeyAction.cascade)();
  IntColumn get orderIndex => integer()();
  TextColumn get title => text()();
}

@DataClassName('ItemRow')
@TableIndex(name: 'idx_items_deck_id', columns: {#deckId})
@TableIndex(name: 'idx_items_topic_id', columns: {#topicId})
@TableIndex(name: 'idx_items_section_id', columns: {#sectionId})
class Items extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get deckId =>
      integer().references(Decks, #id, onDelete: KeyAction.cascade)();
  IntColumn get topicId =>
      integer().references(Topics, #id, onDelete: KeyAction.cascade)();
  IntColumn get sectionId =>
      integer().references(Sections, #id, onDelete: KeyAction.cascade)();
  IntColumn get orderIndex => integer()();
  TextColumn get front => text()();
  TextColumn get article => text().nullable()();
  TextColumn get plural => text().nullable()();
  TextColumn get pronunciation => text().nullable()();
  TextColumn get pronunciationLocal => text().nullable()();
  TextColumn get back => text()();
  TextColumn get extraJson => text().withDefault(const Constant('{}'))();
  IntColumn get sourcePage => integer().nullable()();
  RealColumn get confidence => real().withDefault(const Constant(1.0))();
  BoolColumn get needsReview => boolean().withDefault(const Constant(false))();
}

@DataClassName('CardStateRow')
@TableIndex(name: 'idx_card_state_due_at', columns: {#dueAt})
class CardStates extends Table {
  @override
  String get tableName => 'card_state';

  IntColumn get itemId =>
      integer().references(Items, #id, onDelete: KeyAction.cascade)();
  TextColumn get status => text().withDefault(const Constant('new'))();
  RealColumn get ease => real().withDefault(const Constant(2.5))();
  IntColumn get intervalDays => integer().withDefault(const Constant(0))();
  IntColumn get repetitions => integer().withDefault(const Constant(0))();
  IntColumn get lapses => integer().withDefault(const Constant(0))();
  DateTimeColumn get dueAt => dateTime().nullable()();
  DateTimeColumn get lastReviewedAt => dateTime().nullable()();
  IntColumn get introducedOnDay => integer().nullable()();

  @override
  Set<Column> get primaryKey => {itemId};
}

@DataClassName('ReviewLogRow')
@TableIndex(name: 'idx_review_log_deck_ts', columns: {#deckId, #timestamp})
@TableIndex(name: 'idx_review_log_item_id', columns: {#itemId})
class ReviewLogs extends Table {
  @override
  String get tableName => 'review_log';

  IntColumn get id => integer().autoIncrement()();
  IntColumn get itemId =>
      integer().references(Items, #id, onDelete: KeyAction.cascade)();
  IntColumn get deckId =>
      integer().references(Decks, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get timestamp => dateTime()();
  TextColumn get mode => text()();
  IntColumn get rating => integer().nullable()();
  BoolColumn get wasCorrect => boolean()();
  IntColumn get timeMs => integer()();
  IntColumn get quizSessionId => integer().nullable()();
  IntColumn get intervalBefore => integer()();
  IntColumn get intervalAfter => integer()();
}

@DataClassName('QuizSessionRow')
@TableIndex(name: 'idx_quiz_sessions_deck_id', columns: {#deckId})
class QuizSessions extends Table {
  @override
  String get tableName => 'quiz_sessions';

  IntColumn get id => integer().autoIncrement()();
  IntColumn get deckId =>
      integer().references(Decks, #id, onDelete: KeyAction.cascade)();
  TextColumn get type => text()();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get finishedAt => dateTime()();
  IntColumn get totalQuestions => integer()();
  IntColumn get correctAnswers => integer()();
  IntColumn get topicId => integer().nullable()();
}

@DataClassName('StudyPlanDayRow')
@TableIndex(name: 'idx_study_plan_days_deck', columns: {#deckId, #dayNumber})
class StudyPlanDays extends Table {
  @override
  String get tableName => 'study_plan_days';

  IntColumn get id => integer().autoIncrement()();
  IntColumn get deckId =>
      integer().references(Decks, #id, onDelete: KeyAction.cascade)();
  IntColumn get dayNumber => integer()();
  TextColumn get kind => text()();
  TextColumn get title => text()();
  TextColumn get topicIds => text()();
  TextColumn get itemIds => text()();
  DateTimeColumn get completedAt => dateTime().nullable()();
  RealColumn get recallPercent => real().nullable()();
}

@DataClassName('DailyStatsRow')
class DailyStatsTable extends Table {
  @override
  String get tableName => 'daily_stats';

  TextColumn get date => text()();
  IntColumn get deckId =>
      integer().references(Decks, #id, onDelete: KeyAction.cascade)();
  IntColumn get newLearned => integer().withDefault(const Constant(0))();
  IntColumn get reviewsDone => integer().withDefault(const Constant(0))();
  IntColumn get quizzesTaken => integer().withDefault(const Constant(0))();
  IntColumn get mcqAnswered => integer().withDefault(const Constant(0))();
  IntColumn get correct => integer().withDefault(const Constant(0))();
  IntColumn get minutesStudied => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {date, deckId};
}

@DataClassName('SettingRow')
class SettingsTable extends Table {
  @override
  String get tableName => 'settings';

  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}
