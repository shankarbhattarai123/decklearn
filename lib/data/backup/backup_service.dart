import 'dart:convert';

import 'package:drift/drift.dart';

import '../../core/clock.dart';
import '../db/app_database.dart';

class BackupPreview {
  const BackupPreview({
    required this.backupVersion,
    required this.exportedAt,
    required this.deckCount,
    required this.topicCount,
    required this.itemCount,
    required this.reviewCount,
    required this.quizSessionCount,
  });

  final int backupVersion;
  final String? exportedAt;
  final int deckCount;
  final int topicCount;
  final int itemCount;
  final int reviewCount;
  final int quizSessionCount;
}

class BackupService {
  BackupService(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  static const int currentBackupVersion = 1;

  /// Exports all 10 Drift tables plus [currentBackupVersion] into one JSON string.
  Future<String> exportToJson() async {
    final decks = await _db.select(_db.decks).get();
    final topics = await _db.select(_db.topics).get();
    final sections = await _db.select(_db.sections).get();
    final items = await _db.select(_db.items).get();
    final cardStates = await _db.select(_db.cardStates).get();
    final reviewLogs = await _db.select(_db.reviewLogs).get();
    final quizSessions = await _db.select(_db.quizSessions).get();
    final studyPlanDays = await _db.select(_db.studyPlanDays).get();
    final dailyStats = await _db.select(_db.dailyStatsTable).get();
    final settings = await _db.select(_db.settingsTable).get();

    final payload = <String, Object?>{
      'backupVersion': currentBackupVersion,
      'exportedAt': _clock().toIso8601String(),
      'decks': decks
          .map(
            (r) => {
              'id': r.id,
              'name': r.name,
              'sourceFileName': r.sourceFileName,
              'sourcePageCount': r.sourcePageCount,
              'createdAt': r.createdAt.toIso8601String(),
              'schemaJson': r.schemaJson,
              'targetDays': r.targetDays,
              'dailyNewLimit': r.dailyNewLimit,
              'startedAt': r.startedAt?.toIso8601String(),
            },
          )
          .toList(),
      'topics': topics
          .map(
            (r) => {
              'id': r.id,
              'deckId': r.deckId,
              'orderIndex': r.orderIndex,
              'title': r.title,
              'subtitle': r.subtitle,
              'sourceLabel': r.sourceLabel,
              'firstPage': r.firstPage,
              'lastPage': r.lastPage,
              'notes': r.notes,
            },
          )
          .toList(),
      'sections': sections
          .map(
            (r) => {
              'id': r.id,
              'topicId': r.topicId,
              'orderIndex': r.orderIndex,
              'title': r.title,
            },
          )
          .toList(),
      'items': items
          .map(
            (r) => {
              'id': r.id,
              'deckId': r.deckId,
              'topicId': r.topicId,
              'sectionId': r.sectionId,
              'orderIndex': r.orderIndex,
              'front': r.front,
              'article': r.article,
              'plural': r.plural,
              'pronunciation': r.pronunciation,
              'pronunciationLocal': r.pronunciationLocal,
              'back': r.back,
              'extraJson': r.extraJson,
              'sourcePage': r.sourcePage,
              'confidence': r.confidence,
              'needsReview': r.needsReview,
            },
          )
          .toList(),
      'card_state': cardStates
          .map(
            (r) => {
              'itemId': r.itemId,
              'status': r.status,
              'ease': r.ease,
              'intervalDays': r.intervalDays,
              'repetitions': r.repetitions,
              'lapses': r.lapses,
              'dueAt': r.dueAt?.toIso8601String(),
              'lastReviewedAt': r.lastReviewedAt?.toIso8601String(),
              'introducedOnDay': r.introducedOnDay,
            },
          )
          .toList(),
      'review_log': reviewLogs
          .map(
            (r) => {
              'id': r.id,
              'itemId': r.itemId,
              'deckId': r.deckId,
              'timestamp': r.timestamp.toIso8601String(),
              'mode': r.mode,
              'rating': r.rating,
              'wasCorrect': r.wasCorrect,
              'timeMs': r.timeMs,
              'quizSessionId': r.quizSessionId,
              'intervalBefore': r.intervalBefore,
              'intervalAfter': r.intervalAfter,
            },
          )
          .toList(),
      'quiz_sessions': quizSessions
          .map(
            (r) => {
              'id': r.id,
              'deckId': r.deckId,
              'type': r.type,
              'startedAt': r.startedAt.toIso8601String(),
              'finishedAt': r.finishedAt.toIso8601String(),
              'totalQuestions': r.totalQuestions,
              'correctAnswers': r.correctAnswers,
              'topicId': r.topicId,
            },
          )
          .toList(),
      'study_plan_days': studyPlanDays
          .map(
            (r) => {
              'id': r.id,
              'deckId': r.deckId,
              'dayNumber': r.dayNumber,
              'kind': r.kind,
              'title': r.title,
              'topicIds': r.topicIds,
              'itemIds': r.itemIds,
              'completedAt': r.completedAt?.toIso8601String(),
              'recallPercent': r.recallPercent,
            },
          )
          .toList(),
      'daily_stats': dailyStats
          .map(
            (r) => {
              'date': r.date,
              'deckId': r.deckId,
              'newLearned': r.newLearned,
              'reviewsDone': r.reviewsDone,
              'quizzesTaken': r.quizzesTaken,
              'mcqAnswered': r.mcqAnswered,
              'correct': r.correct,
              'minutesStudied': r.minutesStudied,
            },
          )
          .toList(),
      'settings': settings
          .map((r) => {'key': r.key, 'value': r.value})
          .toList(),
    };

    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Validates the backup file and returns summary counts before restoring.
  BackupPreview previewBackup(String jsonString) {
    final decoded = _decodeAndValidate(jsonString);
    return BackupPreview(
      backupVersion: decoded['backupVersion'] as int,
      exportedAt: decoded['exportedAt'] as String?,
      deckCount: (decoded['decks'] as List<dynamic>? ?? const []).length,
      topicCount: (decoded['topics'] as List<dynamic>? ?? const []).length,
      itemCount: (decoded['items'] as List<dynamic>? ?? const []).length,
      reviewCount: (decoded['review_log'] as List<dynamic>? ?? const []).length,
      quizSessionCount:
          (decoded['quiz_sessions'] as List<dynamic>? ?? const []).length,
    );
  }

  /// Wipes all tables and restores every row from [jsonString] in a single transaction.
  Future<void> restoreFromJson(String jsonString) async {
    final data = _decodeAndValidate(jsonString);

    await _db.transaction(() async {
      await wipeAllTables();

      await _db.batch((b) {
        final decksList = (data['decks'] as List<dynamic>? ?? const []);
        if (decksList.isNotEmpty) {
          b.insertAll(
            _db.decks,
            decksList.map((e) {
              final m = e as Map<String, dynamic>;
              return DecksCompanion.insert(
                id: Value(m['id'] as int),
                name: m['name'] as String,
                sourceFileName: m['sourceFileName'] as String,
                sourcePageCount: m['sourcePageCount'] as int,
                createdAt: DateTime.parse(m['createdAt'] as String),
                schemaJson: m['schemaJson'] as String,
                targetDays: Value(m['targetDays'] as int),
                dailyNewLimit: Value(m['dailyNewLimit'] as int),
                startedAt: Value(
                  m['startedAt'] == null
                      ? null
                      : DateTime.parse(m['startedAt'] as String),
                ),
              );
            }).toList(),
          );
        }

        final topicsList = (data['topics'] as List<dynamic>? ?? const []);
        if (topicsList.isNotEmpty) {
          b.insertAll(
            _db.topics,
            topicsList.map((e) {
              final m = e as Map<String, dynamic>;
              return TopicsCompanion.insert(
                id: Value(m['id'] as int),
                deckId: m['deckId'] as int,
                orderIndex: m['orderIndex'] as int,
                title: m['title'] as String,
                subtitle: Value(m['subtitle'] as String?),
                sourceLabel: Value(m['sourceLabel'] as String?),
                firstPage: Value(m['firstPage'] as int?),
                lastPage: Value(m['lastPage'] as int?),
                notes: Value(m['notes'] as String?),
              );
            }).toList(),
          );
        }

        final sectionsList = (data['sections'] as List<dynamic>? ?? const []);
        if (sectionsList.isNotEmpty) {
          b.insertAll(
            _db.sections,
            sectionsList.map((e) {
              final m = e as Map<String, dynamic>;
              return SectionsCompanion.insert(
                id: Value(m['id'] as int),
                topicId: m['topicId'] as int,
                orderIndex: m['orderIndex'] as int,
                title: m['title'] as String,
              );
            }).toList(),
          );
        }

        final itemsList = (data['items'] as List<dynamic>? ?? const []);
        if (itemsList.isNotEmpty) {
          b.insertAll(
            _db.items,
            itemsList.map((e) {
              final m = e as Map<String, dynamic>;
              return ItemsCompanion.insert(
                id: Value(m['id'] as int),
                deckId: m['deckId'] as int,
                topicId: m['topicId'] as int,
                sectionId: m['sectionId'] as int,
                orderIndex: m['orderIndex'] as int,
                front: m['front'] as String,
                article: Value(m['article'] as String?),
                plural: Value(m['plural'] as String?),
                pronunciation: Value(m['pronunciation'] as String?),
                pronunciationLocal: Value(m['pronunciationLocal'] as String?),
                back: m['back'] as String,
                extraJson: Value(m['extraJson'] as String? ?? '{}'),
                sourcePage: Value(m['sourcePage'] as int?),
                confidence: Value((m['confidence'] as num?)?.toDouble() ?? 1.0),
                needsReview: Value(m['needsReview'] as bool? ?? false),
              );
            }).toList(),
          );
        }

        final cardStatesList =
            (data['card_state'] as List<dynamic>? ?? const []);
        if (cardStatesList.isNotEmpty) {
          b.insertAll(
            _db.cardStates,
            cardStatesList.map((e) {
              final m = e as Map<String, dynamic>;
              return CardStatesCompanion.insert(
                itemId: Value(m['itemId'] as int),
                status: Value(m['status'] as String),
                ease: Value((m['ease'] as num).toDouble()),
                intervalDays: Value(m['intervalDays'] as int),
                repetitions: Value(m['repetitions'] as int),
                lapses: Value(m['lapses'] as int),
                dueAt: Value(
                  m['dueAt'] == null
                      ? null
                      : DateTime.parse(m['dueAt'] as String),
                ),
                lastReviewedAt: Value(
                  m['lastReviewedAt'] == null
                      ? null
                      : DateTime.parse(m['lastReviewedAt'] as String),
                ),
                introducedOnDay: Value(m['introducedOnDay'] as int?),
              );
            }).toList(),
          );
        }

        final reviewLogsList =
            (data['review_log'] as List<dynamic>? ?? const []);
        if (reviewLogsList.isNotEmpty) {
          b.insertAll(
            _db.reviewLogs,
            reviewLogsList.map((e) {
              final m = e as Map<String, dynamic>;
              return ReviewLogsCompanion.insert(
                id: Value(m['id'] as int),
                itemId: m['itemId'] as int,
                deckId: m['deckId'] as int,
                timestamp: DateTime.parse(m['timestamp'] as String),
                mode: m['mode'] as String,
                rating: Value(m['rating'] as int?),
                wasCorrect: m['wasCorrect'] as bool,
                timeMs: m['timeMs'] as int,
                quizSessionId: Value(m['quizSessionId'] as int?),
                intervalBefore: m['intervalBefore'] as int,
                intervalAfter: m['intervalAfter'] as int,
              );
            }).toList(),
          );
        }

        final sessionsList =
            (data['quiz_sessions'] as List<dynamic>? ?? const []);
        if (sessionsList.isNotEmpty) {
          b.insertAll(
            _db.quizSessions,
            sessionsList.map((e) {
              final m = e as Map<String, dynamic>;
              return QuizSessionsCompanion.insert(
                id: Value(m['id'] as int),
                deckId: m['deckId'] as int,
                type: m['type'] as String,
                startedAt: DateTime.parse(m['startedAt'] as String),
                finishedAt: DateTime.parse(m['finishedAt'] as String),
                totalQuestions: m['totalQuestions'] as int,
                correctAnswers: m['correctAnswers'] as int,
                topicId: Value(m['topicId'] as int?),
              );
            }).toList(),
          );
        }

        final planDaysList =
            (data['study_plan_days'] as List<dynamic>? ?? const []);
        if (planDaysList.isNotEmpty) {
          b.insertAll(
            _db.studyPlanDays,
            planDaysList.map((e) {
              final m = e as Map<String, dynamic>;
              return StudyPlanDaysCompanion.insert(
                id: Value(m['id'] as int),
                deckId: m['deckId'] as int,
                dayNumber: m['dayNumber'] as int,
                kind: m['kind'] as String,
                title: m['title'] as String,
                topicIds: m['topicIds'] as String,
                itemIds: m['itemIds'] as String,
                completedAt: Value(
                  m['completedAt'] == null
                      ? null
                      : DateTime.parse(m['completedAt'] as String),
                ),
                recallPercent: Value((m['recallPercent'] as num?)?.toDouble()),
              );
            }).toList(),
          );
        }

        final dailyStatsList =
            (data['daily_stats'] as List<dynamic>? ?? const []);
        if (dailyStatsList.isNotEmpty) {
          b.insertAll(
            _db.dailyStatsTable,
            dailyStatsList.map((e) {
              final m = e as Map<String, dynamic>;
              return DailyStatsTableCompanion.insert(
                date: m['date'] as String,
                deckId: m['deckId'] as int,
                newLearned: Value(m['newLearned'] as int),
                reviewsDone: Value(m['reviewsDone'] as int),
                quizzesTaken: Value(m['quizzesTaken'] as int),
                mcqAnswered: Value(m['mcqAnswered'] as int),
                correct: Value(m['correct'] as int),
                minutesStudied: Value(m['minutesStudied'] as int),
              );
            }).toList(),
          );
        }

        final settingsList = (data['settings'] as List<dynamic>? ?? const []);
        if (settingsList.isNotEmpty) {
          b.insertAll(
            _db.settingsTable,
            settingsList.map((e) {
              final m = e as Map<String, dynamic>;
              return SettingsTableCompanion.insert(
                key: m['key'] as String,
                value: m['value'] as String,
              );
            }).toList(),
          );
        }
      });
    });
  }

  /// Clears all user data tables in safe foreign-key order.
  Future<void> wipeAllTables() async {
    await _db.delete(_db.reviewLogs).go();
    await _db.delete(_db.quizSessions).go();
    await _db.delete(_db.dailyStatsTable).go();
    await _db.delete(_db.studyPlanDays).go();
    await _db.delete(_db.cardStates).go();
    await _db.delete(_db.items).go();
    await _db.delete(_db.sections).go();
    await _db.delete(_db.topics).go();
    await _db.delete(_db.decks).go();
    await _db.delete(_db.settingsTable).go();
  }

  Map<String, dynamic> _decodeAndValidate(String jsonString) {
    final dynamic decoded;
    try {
      decoded = jsonDecode(jsonString);
    } catch (_) {
      throw const FormatException('Backup file is not valid JSON.');
    }
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Backup file has an unexpected format.');
    }
    final version = decoded['backupVersion'];
    if (version is! int || version != currentBackupVersion) {
      throw FormatException(
        'Unsupported backup version: $version (expected $currentBackupVersion).',
      );
    }
    return decoded;
  }
}
