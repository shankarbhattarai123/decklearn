import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/seed/seed_loader.dart';
import '../../domain/models/models.dart';
import '../../domain/quiz/answer_checker.dart';
import '../../domain/quiz/question_generator.dart';
import '../../domain/scheduler/sm2_scheduler.dart';
import '../stats/stats_controller.dart';

enum QuizPhase { setup, playing, summary }

class QuizMistake {
  const QuizMistake({
    required this.question,
    required this.userAnswer,
    required this.expectedAnswer,
  });

  final QuizQuestion question;
  final String userAnswer;
  final String expectedAnswer;
}

class QuizState {
  /// Sentinel value for [selectedLength] meaning "all questions in scope".
  static const int lengthAll = 0;

  const QuizState({
    required this.deckId,
    this.levelCode = 'A1',
    required this.schema,
    required this.topics,
    required this.phase,
    required this.selectedType,
    required this.selectedTopicId,
    required this.selectedLength,
    required this.questions,
    required this.currentIndex,
    required this.correctCount,
    required this.mistakes,
    this.lastResult,
    this.selectedOption,
    this.startedAt,
    this.finishedAt,
    this.errorMessage,
    this.isBusy = false,
  });

  final int deckId;
  final String levelCode;
  final DeckSchema schema;
  final List<Topic> topics;
  final QuizPhase phase;
  final QuizType selectedType;
  final int? selectedTopicId;
  final int selectedLength;
  final List<QuizQuestion> questions;
  final int currentIndex;
  final int correctCount;
  final List<QuizMistake> mistakes;
  final AnswerCheckResult? lastResult;
  final String? selectedOption;
  final DateTime? startedAt;
  final DateTime? finishedAt;
  final String? errorMessage;
  final bool isBusy;

  QuizQuestion? get currentQuestion =>
      currentIndex < questions.length ? questions[currentIndex] : null;

  bool get hasAnsweredCurrent => lastResult != null;

  Duration get elapsed =>
      (startedAt != null && finishedAt != null)
          ? finishedAt!.difference(startedAt!)
          : Duration.zero;

  QuizState copyWith({
    QuizPhase? phase,
    QuizType? selectedType,
    int? selectedTopicId,
    bool clearSelectedTopic = false,
    int? selectedLength,
    List<QuizQuestion>? questions,
    int? currentIndex,
    int? correctCount,
    List<QuizMistake>? mistakes,
    AnswerCheckResult? lastResult,
    bool clearLastResult = false,
    String? selectedOption,
    bool clearSelectedOption = false,
    DateTime? startedAt,
    DateTime? finishedAt,
    String? errorMessage,
    bool clearErrorMessage = false,
    bool? isBusy,
  }) {
    return QuizState(
      deckId: deckId,
      levelCode: levelCode,
      schema: schema,
      topics: topics,
      phase: phase ?? this.phase,
      selectedType: selectedType ?? this.selectedType,
      selectedTopicId: clearSelectedTopic
          ? null
          : (selectedTopicId ?? this.selectedTopicId),
      selectedLength: selectedLength ?? this.selectedLength,
      questions: questions ?? this.questions,
      currentIndex: currentIndex ?? this.currentIndex,
      correctCount: correctCount ?? this.correctCount,
      mistakes: mistakes ?? this.mistakes,
      lastResult: clearLastResult ? null : (lastResult ?? this.lastResult),
      selectedOption: clearSelectedOption
          ? null
          : (selectedOption ?? this.selectedOption),
      startedAt: startedAt ?? this.startedAt,
      finishedAt: finishedAt ?? this.finishedAt,
      errorMessage:
          clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
      isBusy: isBusy ?? this.isBusy,
    );
  }
}

class QuizNotifier extends AsyncNotifier<QuizState?> {
  QuizNotifier(this.initialTopicId);

  final int? initialTopicId;
  DateTime? _questionShownAt;

  @override
  Future<QuizState?> build() async {
    final deckRepo = ref.watch(deckRepositoryProvider);
    final selectedId = ref.watch(selectedDeckIdProvider) ??
        ref.watch(appSettingsProvider).value?.selectedDeckId ??
        (await ref.read(settingsRepositoryProvider).getSettings())
            .selectedDeckId;
    final practiceOverride = ref.read(practiceItemsOverrideProvider);

    final decks = await deckRepo.getAllDecks();
    if (decks.isEmpty) return null;
    final deck = selectedId == null
        ? decks.first
        : decks.firstWhere((d) => d.id == selectedId, orElse: () => decks.first);
    final topics = await deckRepo.getTopicsForDeck(deck.id);

    if (practiceOverride != null && practiceOverride.isNotEmpty) {
      unawaited(
        Future.microtask(
          () => ref.read(practiceItemsOverrideProvider.notifier).setItems(null),
        ),
      );
      final cardRepo = ref.read(cardRepositoryProvider);
      final generator = ref.read(questionGeneratorProvider);
      final random = ref.read(randomProvider);
      final now = ref.read(clockProvider)();
      final allDeckItems = await deckRepo.getItemsForDeck(deck.id);
      final states = await cardRepo.getCardStatesForDeck(deck.id);
      final stateMap = {for (final s in states) s.itemId: s};

      final questions = generator.generate(
        poolItems: practiceOverride,
        allDeckItems: allDeckItems,
        statesByItemId: stateMap,
        schema: deck.schema,
        quizType: QuizType.mixedTest,
        count: practiceOverride.length,
        random: random,
      );

      if (questions.isNotEmpty) {
        _questionShownAt = now;
        return QuizState(
          deckId: deck.id,
          levelCode: SeedLoader.levelCodeForDeck(deck),
          schema: deck.schema,
          topics: topics,
          phase: QuizPhase.playing,
          selectedType: QuizType.mixedTest,
          selectedTopicId: null,
          selectedLength: questions.length,
          questions: questions,
          currentIndex: 0,
          correctCount: 0,
          mistakes: const [],
          startedAt: now,
        );
      }
    }

    final validInitialTopicId = initialTopicId != null &&
            topics.any((t) => t.id == initialTopicId)
        ? initialTopicId
        : null;

    return QuizState(
      deckId: deck.id,
      levelCode: SeedLoader.levelCodeForDeck(deck),
      schema: deck.schema,
      topics: topics,
      phase: QuizPhase.setup,
      selectedType: QuizType.mcqForward,
      selectedTopicId: validInitialTopicId,
      selectedLength: 10,
      questions: const [],
      currentIndex: 0,
      correctCount: 0,
      mistakes: const [],
    );
  }

  void setQuizType(QuizType type) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(selectedType: type, clearErrorMessage: true),
    );
  }

  void setTopicId(int? topicId) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(
        selectedTopicId: topicId,
        clearSelectedTopic: topicId == null,
        clearErrorMessage: true,
      ),
    );
  }

  void setLength(int length) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(selectedLength: length, clearErrorMessage: true),
    );
  }

  Future<void> startQuiz({List<Item>? overrideItems}) async {
    final current = state.value;
    if (current == null || current.isBusy) return;

    state = AsyncData(
      current.copyWith(isBusy: true, clearErrorMessage: true),
    );

    final deckRepo = ref.read(deckRepositoryProvider);
    final cardRepo = ref.read(cardRepositoryProvider);
    final generator = ref.read(questionGeneratorProvider);
    final random = ref.read(randomProvider);
    final now = ref.read(clockProvider)();

    final allDeckItems = await deckRepo.getItemsForDeck(current.deckId);
    final poolItems = overrideItems ??
        (current.selectedTopicId == null
            ? allDeckItems
            : await deckRepo.getItemsForTopic(current.selectedTopicId!));
    final states = await cardRepo.getCardStatesForDeck(current.deckId);
    final stateMap = {for (final s in states) s.itemId: s};

    final int? targetCount = overrideItems != null
        ? overrideItems.length
        : (current.selectedLength == QuizState.lengthAll
            ? null
            : current.selectedLength);

    final questions = generator.generate(
      poolItems: poolItems,
      allDeckItems: allDeckItems,
      statesByItemId: stateMap,
      schema: current.schema,
      quizType: current.selectedType,
      count: targetCount,
      levelCode: current.levelCode,
      random: random,
    );

    if (questions.isEmpty) {
      state = AsyncData(
        current.copyWith(
          isBusy: false,
          errorMessage: 'No eligible items for this quiz type and topic.',
        ),
      );
      return;
    }

    _questionShownAt = now;
    state = AsyncData(
      current.copyWith(
        phase: QuizPhase.playing,
        questions: questions,
        currentIndex: 0,
        correctCount: 0,
        mistakes: const [],
        clearLastResult: true,
        clearSelectedOption: true,
        startedAt: now,
        isBusy: false,
      ),
    );
  }

  Future<void> submitAnswer(String rawAnswer) async {
    final current = state.value;
    if (current == null ||
        current.phase != QuizPhase.playing ||
        current.hasAnsweredCurrent ||
        current.isBusy) {
      return;
    }

    final question = current.currentQuestion!;
    final clock = ref.read(clockProvider);
    final now = clock();
    final elapsedMs = _questionShownAt == null
        ? 0
        : max(0, now.difference(_questionShownAt!).inMilliseconds);

    final checker = ref.read(answerCheckerProvider);
    final AnswerCheckResult result;
    if (question.isTyping) {
      result = question.type == QuizType.plural
          ? checker.checkPluralAnswer(userInput: rawAnswer, item: question.item)
          : checker.checkFrontAnswer(userInput: rawAnswer, item: question.item);
    } else {
      final isCorrect =
          rawAnswer.trim().toLowerCase() ==
          question.correctAnswer.trim().toLowerCase();
      result = AnswerCheckResult(
        correct: isCorrect,
        almost: false,
        expected: question.correctAnswer,
        feedback: isCorrect
            ? 'Correct!'
            : 'Correct answer: ${question.correctAnswer}',
      );
    }

    final sfx = ref.read(soundEffectsServiceProvider);
    unawaited(result.correct ? sfx.playCorrect() : sfx.playWrong());

    state = AsyncData(current.copyWith(isBusy: true));

    // Update SM-2 scheduler + log review atomically for persisted deck items.
    // Dynamically generated sentences use negative synthetic IDs and are
    // tracked in QuizSession + DailyStats without foreign-key item_id writes.
    if (question.item.id > 0) {
      final cardRepo = ref.read(cardRepositoryProvider);
      final scheduler = ref.read(schedulerProvider);
      final random = ref.read(randomProvider);
      final previousState =
          await cardRepo.getCardState(question.item.id) ??
          CardState.initial(question.item.id);
      final rating = result.correct ? ReviewRating.good : ReviewRating.again;
      final updatedState = scheduler.review(
        previousState,
        rating,
        now,
        random: random,
      );

      await cardRepo.recordReview(
        updatedState: updatedState,
        previousState: previousState,
        event: ReviewEvent(
          id: 0,
          itemId: question.item.id,
          deckId: current.deckId,
          timestamp: now,
          mode: question.type.toReviewMode(),
          wasCorrect: result.correct,
          timeMs: elapsedMs,
          intervalBefore: previousState.intervalDays,
          intervalAfter: updatedState.intervalDays,
        ),
      );
    }

    final nextMistakes = List<QuizMistake>.of(current.mistakes);
    if (!result.correct) {
      nextMistakes.add(
        QuizMistake(
          question: question,
          userAnswer: rawAnswer.trim(),
          expectedAnswer: question.correctAnswer,
        ),
      );
    }

    state = AsyncData(
      current.copyWith(
        lastResult: result,
        selectedOption: rawAnswer,
        correctCount: current.correctCount + (result.correct ? 1 : 0),
        mistakes: nextMistakes,
        isBusy: false,
      ),
    );

    ref.invalidate(todayQueueSummaryProvider(current.deckId));
    ref.invalidate(topicSummariesProvider(current.deckId));
    ref.invalidate(gamificationSummaryProvider(current.deckId));
    ref.invalidate(statsSnapshotProvider);
  }

  Future<void> nextQuestion() async {
    final current = state.value;
    if (current == null || !current.hasAnsweredCurrent || current.isBusy) {
      return;
    }

    final nextIndex = current.currentIndex + 1;
    final now = ref.read(clockProvider)();

    if (nextIndex >= current.questions.length) {
      state = AsyncData(current.copyWith(isBusy: true));
      await ref.read(statsRepositoryProvider).saveQuizSession(
            QuizSession(
              id: 0,
              deckId: current.deckId,
              type: current.selectedType.wireValue,
              startedAt: current.startedAt ?? now,
              finishedAt: now,
              totalQuestions: current.questions.length,
              correctAnswers: current.correctCount,
              topicId: current.selectedTopicId,
            ),
          );
      state = AsyncData(
        current.copyWith(
          phase: QuizPhase.summary,
          finishedAt: now,
          clearLastResult: true,
          clearSelectedOption: true,
          isBusy: false,
        ),
      );
      return;
    }

    _questionShownAt = now;
    state = AsyncData(
      current.copyWith(
        currentIndex: nextIndex,
        clearLastResult: true,
        clearSelectedOption: true,
      ),
    );
  }

  Future<void> retryMistakes() async {
    final current = state.value;
    if (current == null || current.mistakes.isEmpty) return;
    if (current.selectedType == QuizType.dynamicSentences) {
      final now = ref.read(clockProvider)();
      final retryQuestions =
          current.mistakes.map((m) => m.question).toList()
            ..shuffle(ref.read(randomProvider));
      _questionShownAt = now;
      state = AsyncData(
        current.copyWith(
          phase: QuizPhase.playing,
          questions: retryQuestions,
          currentIndex: 0,
          correctCount: 0,
          mistakes: const [],
          clearLastResult: true,
          clearSelectedOption: true,
          startedAt: now,
          isBusy: false,
        ),
      );
      return;
    }
    final missedItems = current.mistakes.map((m) => m.question.item).toList();
    await startQuiz(overrideItems: missedItems);
  }

  void resetToSetup() {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(
        phase: QuizPhase.setup,
        questions: const [],
        currentIndex: 0,
        correctCount: 0,
        mistakes: const [],
        clearLastResult: true,
        clearSelectedOption: true,
        clearErrorMessage: true,
      ),
    );
  }
}

final quizProvider =
    AsyncNotifierProvider.autoDispose.family<QuizNotifier, QuizState?, int?>(
  QuizNotifier.new,
);
