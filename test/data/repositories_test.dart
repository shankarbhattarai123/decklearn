import 'dart:io';

import 'package:decklearn/data/db/app_database.dart';
import 'package:decklearn/data/repositories/card_repository.dart';
import 'package:decklearn/data/repositories/deck_repository.dart';
import 'package:decklearn/data/repositories/settings_repository.dart';
import 'package:decklearn/data/repositories/stats_repository.dart';
import 'package:decklearn/data/seed/seed_loader.dart';
import 'package:decklearn/domain/models/models.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late DeckRepository deckRepo;
  late CardRepository cardRepo;
  late StatsRepository statsRepo;
  late SettingsRepository settingsRepo;
  final fixedNow = DateTime(2026, 12, 21, 10, 0);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    deckRepo = DeckRepository(db, () => fixedNow);
    cardRepo = CardRepository(db);
    statsRepo = StatsRepository(db);
    settingsRepo = SettingsRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('SeedLoader and DeckRepository', () {
    test('loads sample_deck.json once with 20 topics, 2166 items, and card_state',
        () async {
      final loader = SeedLoader(
        deckRepo,
        assetLoader: (path) => File(path).readAsString(),
      );

      final seeded = await loader.ensureSeeded();
      expect(seeded, isNotNull);
      expect(seeded!.createdAt, fixedNow);
      expect(seeded.schema.frontLabel, 'German');
      expect(seeded.schema.backLabel, 'English');
      expect(seeded.schema.hasArticle, isTrue);
      expect(seeded.schema.hasPlural, isTrue);
      expect(seeded.schema.hasLocalPronunciation, isFalse);

      // Calling ensureSeeded again is a no-op; both A1 and A2 decks exist.
      final secondRun = await loader.ensureSeeded();
      expect(secondRun, isNull);
      final allDecks = await deckRepo.getAllDecks();
      expect(allDecks.length, 2);

      final a2Deck = allDecks.firstWhere((d) => d.name == 'German A2 Vocabulary');
      expect((await deckRepo.getTopicsForDeck(a2Deck.id)).length, 21);
      expect((await deckRepo.getItemsForDeck(a2Deck.id)).length, 1352);

      // Lazily seed B1–C2 on demand.
      final expectedCounts = {
        'B1': (15, 903),
        'B2': (15, 848),
        'C1': (12, 752),
        'C2': (10, 694),
      };
      for (final entry in expectedCounts.entries) {
        final deck = await loader.ensureLevelSeeded(entry.key);
        expect(deck, isNotNull, reason: 'Failed to seed ${entry.key}');
        expect(
          (await deckRepo.getTopicsForDeck(deck!.id)).length,
          entry.value.$1,
        );
        expect(
          (await deckRepo.getItemsForDeck(deck.id)).length,
          entry.value.$2,
        );
      }
      expect((await deckRepo.getAllDecks()).length, 6);

      final topics = await deckRepo.getTopicsForDeck(seeded.id);
      expect(topics.length, 20);

      final items = await deckRepo.getItemsForDeck(seeded.id);
      expect(items.length, 2166);

      // Verify article-less items, plurals, no-plural nouns, and no local pronunciation.
      expect(items.any((i) => i.article == null), isTrue);
      expect(items.any((i) => i.article == 'der'), isTrue);
      expect(items.any((i) => i.article == 'die'), isTrue);
      expect(items.any((i) => i.article == 'das'), isTrue);
      expect(items.any((i) => i.plural == 'Brote'), isTrue);
      expect(items.any((i) => i.plural == 'Äpfel'), isTrue);
      expect(items.any((i) => i.front == 'Reis' && i.plural == null), isTrue);
      expect(
        items.every((i) => i.pronunciationLocal == null),
        isTrue,
      );

      // Every item gets an initial card_state row with status == new.
      final states = await cardRepo.getCardStatesForDeck(seeded.id);
      expect(states.length, 2166);
      expect(states.every((s) => s.status == CardStatus.newCard), isTrue);

      // Sections with items query returns grouped data.
      final foodTopic = topics[3];
      final sections = await deckRepo.getSectionsWithItemsForTopic(foodTopic.id);
      expect(sections.length, 11);
      expect(sections.first.section.title, '1. Food Vocabulary');
      expect(sections.first.items.length, 10);
      expect(sections.last.section.title.endsWith('Example Sentences'), isTrue);
      expect(sections.last.items, isNotEmpty);
    });

    test('deleting a deck cascades to topics, sections, items, and card_state',
        () async {
      final loader = SeedLoader(
        deckRepo,
        assetLoader: (path) => File(path).readAsString(),
      );
      final seeded = (await loader.ensureSeeded())!;

      await deckRepo.deleteDeck(seeded.id);

      expect((await deckRepo.getAllDecks()).length, 1);
      expect(await deckRepo.getTopicsForDeck(seeded.id), isEmpty);
      expect(await deckRepo.getItemsForDeck(seeded.id), isEmpty);
      expect(await cardRepo.getCardStatesForDeck(seeded.id), isEmpty);
    });
  });

  group('CardRepository', () {
    test('recordReview updates card_state and logs review atomically', () async {
      final loader = SeedLoader(
        deckRepo,
        assetLoader: (path) => File(path).readAsString(),
      );
      final seeded = (await loader.ensureSeeded())!;
      final firstItem = (await deckRepo.getItemsForDeck(seeded.id)).first;

      final updated = CardState(
        itemId: firstItem.id,
        status: CardStatus.learning,
        ease: 2.5,
        intervalDays: 1,
        repetitions: 1,
        lapses: 0,
        dueAt: DateTime(2026, 12, 22),
        lastReviewedAt: fixedNow,
        introducedOnDay: 1,
      );

      final logId = await cardRepo.recordReview(
        updatedState: updated,
        event: ReviewEvent(
          id: 0,
          itemId: firstItem.id,
          deckId: seeded.id,
          timestamp: fixedNow,
          mode: ReviewMode.flashcard,
          rating: 2,
          wasCorrect: true,
          timeMs: 1450,
          intervalBefore: 0,
          intervalAfter: 1,
        ),
      );

      expect(logId, greaterThan(0));
      final storedState = await cardRepo.getCardState(firstItem.id);
      expect(storedState?.status, CardStatus.learning);
      expect(storedState?.intervalDays, 1);

      final logs = await cardRepo.getReviewLogsForDeck(seeded.id);
      expect(logs.length, 1);
      expect(logs.first.mode, ReviewMode.flashcard);
      expect(logs.first.wasCorrect, isTrue);

      final summaries = await deckRepo.getTopicSummariesForDeck(seeded.id);
      expect(summaries.first.learningCount, 1);
    });
  });

  group('StatsRepository', () {
    test('persists daily stats and quiz sessions', () async {
      final loader = SeedLoader(
        deckRepo,
        assetLoader: (path) => File(path).readAsString(),
      );
      final seeded = (await loader.ensureSeeded())!;

      await statsRepo.saveDailyStats(
        DailyStats(
          date: '2026-12-21',
          deckId: seeded.id,
          newLearned: 10,
          reviewsDone: 25,
          quizzesTaken: 1,
          mcqAnswered: 10,
          correct: 9,
          minutesStudied: 15,
        ),
      );

      final daily = await statsRepo.getDailyStats('2026-12-21', seeded.id);
      expect(daily, isNotNull);
      expect(daily!.newLearned, 10);
      expect(daily.correct, 9);

      await statsRepo.saveQuizSession(
        QuizSession(
          id: 0,
          deckId: seeded.id,
          type: 'mcqForward',
          startedAt: fixedNow,
          finishedAt: fixedNow.add(const Duration(minutes: 3)),
          totalQuestions: 10,
          correctAnswers: 9,
        ),
      );

      final sessions = await statsRepo.getQuizSessionsForDeck(seeded.id);
      expect(sessions.length, 1);
      expect(sessions.first.correctAnswers, 9);
    });
  });

  group('SettingsRepository', () {
    test('returns defaults and round-trips saved settings', () async {
      final initial = await settingsRepo.getSettings();
      expect(initial.dailyNewLimit, 20);
      expect(initial.showLocalPronunciation, isTrue);

      final updated = initial.copyWith(
        reminderEnabled: true,
        reminderTime: '20:30',
        darkMode: 'dark',
        showLocalPronunciation: false,
        ttsRate: 0.75,
        dailyNewLimit: 35,
      );
      await settingsRepo.saveSettings(updated);

      final loaded = await settingsRepo.getSettings();
      expect(loaded.reminderEnabled, isTrue);
      expect(loaded.reminderTime, '20:30');
      expect(loaded.darkMode, 'dark');
      expect(loaded.showLocalPronunciation, isFalse);
      expect(loaded.ttsRate, 0.75);
      expect(loaded.dailyNewLimit, 35);
    });
  });
}
