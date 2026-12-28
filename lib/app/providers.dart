import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/clock.dart';
import '../data/backup/backup_service.dart';
import '../data/db/app_database.dart';
import '../data/grammar/grammar_repository.dart';
import '../data/repositories/card_repository.dart';
import '../data/repositories/deck_repository.dart';
import '../data/repositories/plan_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../data/repositories/stats_repository.dart';
import '../data/seed/seed_loader.dart';
import '../data/services/audio_pack_manager.dart';
import '../data/services/reminder_service.dart';
import '../data/services/sound_effects_service.dart';
import '../data/services/tts_service.dart';
import '../domain/games/game_generators.dart';
import '../domain/gamification/gamification_engine.dart';
import '../domain/models/models.dart';
import '../domain/plan/study_plan_generator.dart';
import '../domain/quiz/answer_checker.dart';
import '../domain/quiz/question_generator.dart';
import '../domain/scheduler/sm2_scheduler.dart';
import '../domain/stats/stats_calculator.dart';

/// Injectable clock provider; override in tests for deterministic time.
final clockProvider = Provider<Clock>((ref) => systemClock);

/// Injectable random provider for deterministic fuzz and quiz generation.
final randomProvider = Provider<Random>((ref) => Random());

final schedulerProvider = Provider<Sm2Scheduler>((ref) => const Sm2Scheduler());

final questionGeneratorProvider = Provider<QuestionGenerator>(
  (ref) => const QuestionGenerator(),
);

final answerCheckerProvider = Provider<AnswerChecker>(
  (ref) => const AnswerChecker(),
);

final statsCalculatorProvider = Provider<StatsCalculator>(
  (ref) => const StatsCalculator(),
);

final gameGeneratorsProvider = Provider<GameGenerators>(
  (ref) => const GameGenerators(),
);

final gamificationEngineProvider = Provider<GamificationEngine>(
  (ref) => const GamificationEngine(),
);

final grammarRepositoryProvider = Provider<GrammarRepository>(
  (ref) => GrammarRepository(),
);

final grammarChaptersProvider = FutureProvider<List<GrammarChapter>>((ref) {
  return ref.watch(grammarRepositoryProvider).getChapters();
});

final grammarChapterProvider =
    FutureProvider.family<GrammarChapter?, String>((ref, chapterId) {
  return ref.watch(grammarRepositoryProvider).getChapterById(chapterId);
});

final studyPlanGeneratorProvider = Provider<StudyPlanGenerator>(
  (ref) => const StudyPlanGenerator(),
);

final backupServiceProvider = Provider<BackupService>((ref) {
  return BackupService(
    ref.watch(databaseProvider),
    ref.watch(clockProvider),
  );
});

final ttsServiceProvider = Provider<TtsService>((ref) {
  final service = HybridGermanAudioService();
  ref.onDispose(service.dispose);
  return service;
});

final audioPackManagerProvider = Provider<AudioPackManager>((ref) {
  final tts = ref.watch(ttsServiceProvider);
  final manager = R2AudioPackManager(onPackChanged: tts.reloadPack);
  ref.onDispose(manager.dispose);
  return manager;
});

final soundEffectsServiceProvider = Provider<SoundEffectsService>((ref) {
  final service = AudioPlayersSoundEffectsService();
  ref.onDispose(service.dispose);
  return service;
});

final reminderServiceProvider = Provider<ReminderService>(
  (ref) => LocalReminderService(),
);

final appSettingsProvider = StreamProvider<AppSettings>((ref) {
  return ref.watch(settingsRepositoryProvider).watchSettings();
});

final planRepositoryProvider = Provider<PlanRepository>((ref) {
  return PlanRepository(
    ref.watch(databaseProvider),
    ref.watch(deckRepositoryProvider),
    ref.watch(cardRepositoryProvider),
    ref.watch(studyPlanGeneratorProvider),
    ref.watch(clockProvider),
  );
});

final studyPlanDaysProvider =
    FutureProvider.family<List<StudyPlanDay>, int>((ref, deckId) {
  return ref.watch(planRepositoryProvider).ensurePlanExists(deckId);
});

final todayPlanDayProvider =
    FutureProvider.family<StudyPlanDay?, int>((ref, deckId) async {
  final days = await ref.watch(studyPlanDaysProvider(deckId).future);
  if (days.isEmpty) return null;
  for (final d in days) {
    if (d.completedAt == null) return d;
  }
  return days.last;
});

/// Optional one-shot list of items (e.g. weak words) to auto-start a quiz with.
class PracticeItemsNotifier extends Notifier<List<Item>?> {
  @override
  List<Item>? build() => null;

  void setItems(List<Item>? items) => state = items;
}

final practiceItemsOverrideProvider =
    NotifierProvider<PracticeItemsNotifier, List<Item>?>(
  PracticeItemsNotifier.new,
);

/// Primary Drift database provider; override in tests with an in-memory DB.
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final deckRepositoryProvider = Provider<DeckRepository>((ref) {
  return DeckRepository(ref.watch(databaseProvider), ref.watch(clockProvider));
});

final cardRepositoryProvider = Provider<CardRepository>((ref) {
  return CardRepository(ref.watch(databaseProvider));
});

final statsRepositoryProvider = Provider<StatsRepository>((ref) {
  return StatsRepository(ref.watch(databaseProvider));
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepository(ref.watch(databaseProvider));
});

final seedLoaderProvider = Provider<SeedLoader>((ref) {
  return SeedLoader(ref.watch(deckRepositoryProvider));
});

/// Ensures the bundled sample deck is loaded on first launch.
final seedInitProvider = FutureProvider<void>((ref) async {
  await ref.watch(seedLoaderProvider).ensureSeeded();
});

/// Watches all decks in the local database.
final decksProvider = StreamProvider<List<Deck>>((ref) {
  return ref.watch(deckRepositoryProvider).watchAllDecks();
});

class SelectedDeckIdNotifier extends Notifier<int?> {
  @override
  int? build() => null;

  void select(int? deckId) {
    state = deckId;
    if (deckId != null) {
      ref.read(settingsRepositoryProvider).saveSelectedDeckId(deckId);
    }
  }
}

final selectedDeckIdProvider =
    NotifierProvider<SelectedDeckIdNotifier, int?>(SelectedDeckIdNotifier.new);

/// Resolves the currently active deck (in-memory selection, persisted setting,
/// or first deck available).
final activeDeckProvider = Provider<AsyncValue<Deck?>>((ref) {
  final decksAsync = ref.watch(decksProvider);
  final selectedId = ref.watch(selectedDeckIdProvider) ??
      ref.watch(appSettingsProvider).value?.selectedDeckId;

  return decksAsync.whenData((decks) {
    if (decks.isEmpty) return null;
    if (selectedId != null) {
      for (final d in decks) {
        if (d.id == selectedId) return d;
      }
    }
    return decks.first;
  });
});

final topicSummariesProvider =
    FutureProvider.family<List<TopicSummary>, int>((ref, deckId) {
  return ref.watch(deckRepositoryProvider).getTopicSummariesForDeck(deckId);
});

class TodayQueueSummary {
  const TodayQueueSummary({
    required this.dueCount,
    required this.newCount,
    required this.totalCount,
  });

  final int dueCount;
  final int newCount;
  final int totalCount;
}

final todayQueueSummaryProvider =
    FutureProvider.family<TodayQueueSummary, int>((ref, deckId) async {
  final deckRepo = ref.watch(deckRepositoryProvider);
  final cardRepo = ref.watch(cardRepositoryProvider);
  final settingsRepo = ref.watch(settingsRepositoryProvider);
  final scheduler = ref.watch(schedulerProvider);
  final now = ref.watch(clockProvider)();

  final items = await deckRepo.getItemsForDeck(deckId);
  final states = await cardRepo.getCardStatesForDeck(deckId);
  final settings = await settingsRepo.getSettings();
  final stateMap = {for (final s in states) s.itemId: s};

  final queue = scheduler.buildTodayQueue(
    allItems: items,
    statesByItemId: stateMap,
    now: now,
    dailyNewLimit: settings.dailyNewLimit,
  );

  var newCount = 0;
  var dueCount = 0;
  for (final item in queue) {
    final s = stateMap[item.id] ?? CardState.initial(item.id);
    if (s.status == CardStatus.newCard) {
      newCount++;
    } else {
      dueCount++;
    }
  }

  return TodayQueueSummary(
    dueCount: dueCount,
    newCount: newCount,
    totalCount: queue.length,
  );
});

class TopicDetailData {
  const TopicDetailData({
    required this.topic,
    required this.schema,
    required this.sections,
  });

  final Topic topic;
  final DeckSchema schema;
  final List<SectionWithItems> sections;
}

final topicDetailProvider =
    FutureProvider.family<TopicDetailData?, int>((ref, topicId) async {
  final repo = ref.watch(deckRepositoryProvider);
  final topic = await repo.getTopicById(topicId);
  if (topic == null) return null;
  final deck = await repo.getDeckById(topic.deckId);
  if (deck == null) return null;
  final sections = await repo.getSectionsWithItemsForTopic(topicId);
  return TopicDetailData(
    topic: topic,
    schema: deck.schema,
    sections: sections,
  );
});

final gamificationSummaryProvider =
    FutureProvider.family<GamificationSummary, int>((ref, deckId) async {
  final statsRepo = ref.watch(statsRepositoryProvider);
  final engine = ref.watch(gamificationEngineProvider);
  final now = ref.watch(clockProvider)();

  final dailyStats = await statsRepo.getDailyStatsForDeck(deckId);
  final quizSessions = await statsRepo.getQuizSessionsForDeck(deckId);
  final todayKey =
      '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

  return engine.compute(
    allDailyStats: dailyStats,
    allQuizSessions: quizSessions,
    todayDateKey: todayKey,
  );
});

/// Controls light / dark / system theme mode.
class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.system;

  void setThemeMode(ThemeMode mode) => state = mode;
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

/// Optional override for onboarding completion (useful in widget tests).
final onboardingOverrideProvider = Provider<bool?>((ref) => null);

/// In-memory override for instant UI transition when completing or replaying onboarding.
class OnboardingSessionNotifier extends Notifier<bool?> {
  @override
  bool? build() => null;

  Future<void> complete() async {
    state = true;
    await ref.read(settingsRepositoryProvider).saveOnboardingCompleted(true);
  }

  Future<void> replay() async {
    state = false;
    await ref.read(settingsRepositoryProvider).saveOnboardingCompleted(false);
  }
}

final onboardingSessionProvider =
    NotifierProvider<OnboardingSessionNotifier, bool?>(
  OnboardingSessionNotifier.new,
);
