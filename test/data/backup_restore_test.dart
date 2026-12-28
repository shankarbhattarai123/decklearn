import 'dart:io';

import 'package:decklearn/data/backup/backup_service.dart';
import 'package:decklearn/data/db/app_database.dart';
import 'package:decklearn/data/repositories/card_repository.dart';
import 'package:decklearn/data/repositories/deck_repository.dart';
import 'package:decklearn/data/repositories/plan_repository.dart';
import 'package:decklearn/data/repositories/settings_repository.dart';
import 'package:decklearn/data/repositories/stats_repository.dart';
import 'package:decklearn/data/seed/seed_loader.dart';
import 'package:decklearn/domain/models/models.dart';
import 'package:decklearn/domain/plan/study_plan_generator.dart';
import 'package:decklearn/domain/scheduler/sm2_scheduler.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late DeckRepository deckRepo;
  late CardRepository cardRepo;
  late StatsRepository statsRepo;
  late SettingsRepository settingsRepo;
  late PlanRepository planRepo;
  late BackupService backupService;
  final fixedNow = DateTime(2026, 12, 21, 10, 0);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    deckRepo = DeckRepository(db, () => fixedNow);
    cardRepo = CardRepository(db);
    statsRepo = StatsRepository(db);
    settingsRepo = SettingsRepository(db);
    planRepo = PlanRepository(
      db,
      deckRepo,
      cardRepo,
      const StudyPlanGenerator(),
      () => fixedNow,
    );
    backupService = BackupService(db, () => fixedNow);
  });

  tearDown(() async {
    await db.close();
  });

  test('export -> wipe database -> import -> every table matches (§10)',
      () async {
    // Populate all 10 tables.
    final loader = SeedLoader(
      deckRepo,
      assetLoader: (path) => File(path).readAsString(),
    );
    final deck = (await loader.ensureSeeded())!;
    final items = await deckRepo.getItemsForDeck(deck.id);
    final days = await planRepo.ensurePlanExists(deck.id);
    await planRepo.setDayCompleted(
      dayId: days.first.id,
      completed: true,
      recallPercent: 90.0,
    );

    const scheduler = Sm2Scheduler();
    final initialState = (await cardRepo.getCardState(items.first.id))!;
    final nextState = scheduler.review(initialState, ReviewRating.good, fixedNow);
    await cardRepo.recordReview(
      updatedState: nextState,
      previousState: initialState,
      event: ReviewEvent(
        id: 0,
        itemId: items.first.id,
        deckId: deck.id,
        timestamp: fixedNow,
        mode: ReviewMode.flashcard,
        rating: ReviewRating.good.value,
        wasCorrect: true,
        timeMs: 1300,
        intervalBefore: 0,
        intervalAfter: 1,
      ),
    );

    await statsRepo.saveQuizSession(
      QuizSession(
        id: 0,
        deckId: deck.id,
        type: 'mcqForward',
        startedAt: fixedNow,
        finishedAt: fixedNow.add(const Duration(minutes: 2)),
        totalQuestions: 5,
        correctAnswers: 4,
      ),
    );

    await settingsRepo.saveSettings(
      const AppSettings(
        reminderTime: '20:15',
        reminderEnabled: true,
        darkMode: 'dark',
        showLocalPronunciation: false,
        autoPlayAudio: true,
        ttsRate: 0.65,
        dailyNewLimit: 30,
      ),
    );

    // 1. Export
    final exportedJson = await backupService.exportToJson();
    final preview = backupService.previewBackup(exportedJson);
    expect(preview.backupVersion, BackupService.currentBackupVersion);
    expect(preview.deckCount, 2);
    expect(preview.topicCount, 41);
    expect(preview.itemCount, 3518);
    expect(preview.reviewCount, 1);
    expect(preview.quizSessionCount, 1);

    // 2. Wipe database
    await backupService.wipeAllTables();
    expect(await deckRepo.getAllDecks(), isEmpty);
    expect(await cardRepo.getAllReviewLogs(), isEmpty);
    expect(await statsRepo.getAllQuizSessions(), isEmpty);

    // 3. Restore
    await backupService.restoreFromJson(exportedJson);

    // 4. Verify every single table matches!
    final reExportedJson = await backupService.exportToJson();
    expect(reExportedJson, exportedJson);
  });

  test('rejects unsupported backupVersion', () {
    expect(
      () => backupService.previewBackup('{"backupVersion": 999}'),
      throwsA(isA<FormatException>()),
    );
  });
}
