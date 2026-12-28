import 'dart:io';
import 'dart:math';

import 'package:decklearn/app/app.dart';
import 'package:decklearn/app/providers.dart';
import 'package:decklearn/data/db/app_database.dart';
import 'package:decklearn/data/grammar/grammar_repository.dart';
import 'package:decklearn/data/seed/seed_loader.dart';
import 'package:decklearn/data/services/audio_pack_manager.dart';
import 'package:decklearn/data/services/sound_effects_service.dart';
import 'package:decklearn/data/services/tts_service.dart';
import 'package:decklearn/features/course/course_screen.dart';
import 'package:decklearn/features/course/topic_detail_screen.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

final _grammarJson = File('assets/seed/grammar_guide.json').readAsStringSync();

ProviderScope _buildTestApp(
  AppDatabase db, {
  bool? onboardingCompleted = true,
}) {
  return ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      clockProvider.overrideWithValue(() => DateTime(2026, 12, 21, 10, 0)),
      randomProvider.overrideWithValue(Random(42)),
      onboardingOverrideProvider.overrideWithValue(onboardingCompleted),
      ttsServiceProvider.overrideWithValue(NoopTtsService()),
      audioPackManagerProvider.overrideWithValue(NoopAudioPackManager()),
      soundEffectsServiceProvider.overrideWithValue(
        const NoopSoundEffectsService(),
      ),
      seedLoaderProvider.overrideWith(
        (ref) => SeedLoader(
          ref.watch(deckRepositoryProvider),
          assetLoader: (path) async => File(path).readAsStringSync(),
        ),
      ),
      grammarRepositoryProvider.overrideWithValue(
        GrammarRepository(assetLoader: (_) async => _grammarJson),
      ),
    ],
    child: const DeckLearnApp(),
  );
}

Future<void> _disposeTestApp(WidgetTester tester, AppDatabase db) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(Duration.zero);
  await tester.runAsync(db.close);
}

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  testWidgets('First launch loads seed deck and Course shows topics -> items', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());

    await tester.pumpWidget(_buildTestApp(db));
    await tester.pumpAndSettle();

    expect(find.text('DeckLearn'), findsOneWidget);
    expect(find.byKey(const Key('bottom_nav_bar')), findsOneWidget);

    await tester.tap(find.text('Course'));
    await tester.pumpAndSettle();

    expect(find.text('German A1 Vocabulary'), findsOneWidget);
    expect(find.text('20 topics · 2166 items'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Food & Drinks'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(CourseScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.ensureVisible(find.text('Food & Drinks'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Food & Drinks'));
    await tester.pumpAndSettle();

    final topicScrollable = find
        .descendant(
          of: find.byType(TopicDetailScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('1. Food Vocabulary'),
      150,
      scrollable: topicScrollable,
    );
    expect(find.text('1. Food Vocabulary'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Brot'),
      150,
      scrollable: topicScrollable,
    );
    expect(find.text('Brot'), findsOneWidget);
    expect(find.text('Bread'), findsOneWidget);

    await _disposeTestApp(tester, db);
  });

  testWidgets('Study screen flips cards, rates Good, and supports Undo', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());

    await tester.pumpWidget(_buildTestApp(db));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Start Flashcards'));
    await tester.pumpAndSettle();

    expect(find.text('Hallo'), findsOneWidget);

    // Flip to reveal back and rating buttons.
    await tester.tap(find.text('Show Answer'));
    await tester.pumpAndSettle();

    expect(find.text('Hello'), findsOneWidget);
    expect(find.text('Again'), findsOneWidget);
    expect(find.text('Hard'), findsOneWidget);
    expect(find.text('Good'), findsOneWidget);
    expect(find.text('Easy'), findsOneWidget);
    expect(find.text('10m'), findsOneWidget);

    // Rate Good -> moves to next card (Guten Morgen).
    await tester.tap(find.text('Good'));
    await tester.pumpAndSettle();

    expect(find.text('Guten Morgen'), findsOneWidget);
    expect(find.byTooltip('Undo last rating'), findsOneWidget);

    // Undo restores Hallo.
    await tester.tap(find.byTooltip('Undo last rating'));
    await tester.pumpAndSettle();

    expect(find.text('Hallo'), findsOneWidget);

    await _disposeTestApp(tester, db);
  });

  testWidgets('Card rated Again returns in the same study session', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());

    await tester.pumpWidget(_buildTestApp(db));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Start Flashcards'));
    await tester.pumpAndSettle();

    // Card 1 is Hallo -> rate Again (re-queued in same session).
    expect(find.text('Hallo'), findsOneWidget);
    await tester.tap(find.text('Show Answer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Again'));
    await tester.pumpAndSettle();

    // Advance through remaining cards until Hallo reappears in the same session.
    var sawHalloAgain = false;
    for (var i = 0; i < 15; i++) {
      if (find.text('Hallo').evaluate().isNotEmpty) {
        sawHalloAgain = true;
        break;
      }
      await tester.tap(find.text('Show Answer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Good'));
      await tester.pumpAndSettle();
    }

    expect(sawHalloAgain, isTrue);

    await _disposeTestApp(tester, db);
  });

  testWidgets('Plan screen displays 30-day plan and marks day 1 done', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());

    await tester.pumpWidget(_buildTestApp(db));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Plan'));
    await tester.pumpAndSettle();

    expect(find.text('0 / 30 days completed · 20 new/day'), findsOneWidget);
    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();

    expect(find.text('1 / 30 days completed · 20 new/day'), findsOneWidget);

    await _disposeTestApp(tester, db);
  });

  testWidgets('Full 5-question MCQ quiz logs review_log, quiz_sessions, and daily_stats', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());

    await tester.pumpWidget(_buildTestApp(db));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Quiz'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Quiz'));
    await tester.pumpAndSettle();

    // Select length 5 and start.
    await tester.tap(find.text('5'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start Quiz'));
    await tester.pumpAndSettle();

    for (var i = 0; i < 5; i++) {
      expect(find.text('Question ${i + 1} / 5'), findsOneWidget);
      // Tap the first MCQ option button.
      await tester.tap(find.byType(FilledButton).first);
      await tester.pumpAndSettle();

      final nextLabel = i == 4 ? 'Finish Quiz' : 'Next Question';
      await tester.tap(find.text(nextLabel));
      await tester.pumpAndSettle();
    }

    expect(find.text('Quiz Summary'), findsOneWidget);

    final logs = await db.cardDao.getReviewLogsForDeck(1);
    expect(logs.length, 5);
    expect(logs.every((l) => l.mode == 'mcqForward'), isTrue);

    final sessions = await db.statsDao.getQuizSessionsForDeck(1);
    expect(sessions.length, 1);
    expect(sessions.first.totalQuestions, 5);

    final daily = await db.statsDao.getDailyStats('2026-12-21', 1);
    expect(daily, isNotNull);
    expect(daily!.quizzesTaken, 1);
    expect(daily.reviewsDone, 5);
    expect(daily.mcqAnswered, 5);

    await _disposeTestApp(tester, db);
  });

  testWidgets('Topic detail launches Quiz pre-selected to that topic', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());

    await tester.pumpWidget(_buildTestApp(db));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Course'));
    await tester.pumpAndSettle();

    // Every topic card shows a direct Topic Quiz button.
    expect(find.text('Topic Quiz'), findsWidgets);

    await tester.scrollUntilVisible(
      find.text('Food & Drinks'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(CourseScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.ensureVisible(find.text('Food & Drinks'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Food & Drinks'));
    await tester.pumpAndSettle();

    expect(find.text('Topic Quiz'), findsOneWidget);
    await tester.tap(find.text('Topic Quiz'));
    await tester.pumpAndSettle();

    // Quiz setup is pre-selected to Food & Drinks.
    expect(find.text('Food & Drinks'), findsOneWidget);

    await tester.tap(find.text('5'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start Quiz'));
    await tester.pumpAndSettle();

    expect(find.text('Question 1 / 5'), findsOneWidget);

    await _disposeTestApp(tester, db);
  });

  testWidgets('Home shows Daily Quests and Play Mini-Games opens Games Hub', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());

    await tester.pumpWidget(_buildTestApp(db));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Daily Quests'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Daily Quests'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Play Mini-Games'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Play Mini-Games'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Play Mini-Games'));
    await tester.pumpAndSettle();

    expect(find.text('Play & Practice'), findsOneWidget);
    expect(find.text('Sentence Builder'), findsOneWidget);
    expect(find.text('Match Pairs'), findsOneWidget);
    expect(find.text('Article Rush'), findsOneWidget);

    // Launch Sentence Builder and verify puzzle loads.
    await tester.tap(find.text('Sentence Builder'));
    await tester.pumpAndSettle();

    expect(find.text('Translate into German:'), findsOneWidget);
    expect(find.text('Check Sentence'), findsOneWidget);

    await _disposeTestApp(tester, db);
  });

  testWidgets('German A1 & A2 Grammar hub opens chapters, A2 filter, and quiz',
      (tester) async {
    final db = AppDatabase(NativeDatabase.memory());

    await tester.pumpWidget(_buildTestApp(db));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('German A1–C2 Grammar'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('German A1–C2 Grammar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('German A1–C2 Grammar'));
    await tester.pumpAndSettle();

    expect(find.text('German A1 Grammar'), findsOneWidget);
    expect(find.text('Pronunciation & Verb Conjugation'), findsOneWidget);

    await tester.tap(find.text('Pronunciation & Verb Conjugation'));
    await tester.pumpAndSettle();

    expect(find.text('Practice Chapter Quiz (6 Qs)'), findsOneWidget);
    await tester.tap(find.text('Practice Chapter Quiz (6 Qs)'));
    await tester.pumpAndSettle();

    // Tap first answer option to reveal grammar explanation.
    await tester.tap(find.byType(FilledButton).first);
    await tester.pumpAndSettle();
    expect(find.text('Next Question'), findsOneWidget);

    await _disposeTestApp(tester, db);
  });

  testWidgets('Level switcher in Settings updates Course, Grammar & Plan and persists across restart', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());

    await tester.pumpWidget(_buildTestApp(db));
    await tester.pumpAndSettle();

    // Level switcher is only in Settings, not on Home.
    expect(find.byKey(const Key('level_pill_A2')), findsNothing);

    // Go to Settings and switch to German A2.
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('bottom_nav_bar')),
        matching: find.text('Settings'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('level_pill_A2')));
    await tester.pumpAndSettle();

    // Course reflects German A2 (and has no inline level switcher).
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('bottom_nav_bar')),
        matching: find.text('Course'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('German A2 Vocabulary'), findsOneWidget);
    expect(find.text('21 topics · 1352 items'), findsOneWidget);
    expect(
      find.text('Personal Information, Identity & Describing People'),
      findsOneWidget,
    );

    // Grammar reflects German A2.
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('bottom_nav_bar')),
        matching: find.text('Grammar'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('German A2 Grammar'), findsOneWidget);

    // Plan reflects German A2.
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('bottom_nav_bar')),
        matching: find.text('Plan'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('German A2 Vocabulary'), findsWidgets);

    // Simulate a full app restart with a fresh ProviderScope on the same DB.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
    await tester.pumpWidget(_buildTestApp(db));
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('bottom_nav_bar')),
        matching: find.text('Course'),
      ),
    );
    await tester.pumpAndSettle();

    // Still on German A2 after restart!
    expect(find.text('German A2 Vocabulary'), findsOneWidget);
    expect(find.text('21 topics · 1352 items'), findsOneWidget);

    await _disposeTestApp(tester, db);
  });

  testWidgets(
      'First launch shows 3-slide onboarding and persists completion', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());

    await tester.pumpWidget(_buildTestApp(db, onboardingCompleted: null));
    await tester.pumpAndSettle();

    // Slide 1 visible
    expect(find.byKey(const Key('onboarding_screen')), findsOneWidget);
    expect(find.text('Master German,\nStep by Step'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
    expect(find.byKey(const Key('onboarding_skip_btn')), findsOneWidget);

    // Advance to Slide 2
    await tester.tap(find.byKey(const Key('onboarding_next_btn')));
    await tester.pumpAndSettle();
    expect(find.text('Hear Every Word\nNaturally'), findsOneWidget);

    // Advance to Slide 3
    await tester.tap(find.byKey(const Key('onboarding_next_btn')));
    await tester.pumpAndSettle();
    expect(find.text('Play, Quiz &\nBuild Fluency'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);

    // Complete onboarding -> enters Home and persists flag in SQLite
    await tester.tap(find.byKey(const Key('onboarding_next_btn')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('onboarding_screen')), findsNothing);
    expect(find.byKey(const Key('bottom_nav_bar')), findsOneWidget);

    // Restart app with same DB -> onboarding should NOT appear again
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
    await tester.pumpWidget(_buildTestApp(db, onboardingCompleted: null));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('onboarding_screen')), findsNothing);
    expect(find.byKey(const Key('bottom_nav_bar')), findsOneWidget);

    await _disposeTestApp(tester, db);
  });
}
