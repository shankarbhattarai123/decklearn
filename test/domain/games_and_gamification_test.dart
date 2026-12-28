import 'dart:math';

import 'package:decklearn/domain/games/game_generators.dart';
import 'package:decklearn/domain/gamification/gamification_engine.dart';
import 'package:decklearn/domain/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const generators = GameGenerators();
  const engine = GamificationEngine();

  final sampleItems = <Item>[
    const Item(
      id: 1,
      sectionId: 1,
      topicId: 1,
      deckId: 1,
      orderIndex: 0,
      front: 'Brot',
      article: 'das',
      plural: 'Brote',
      back: 'Bread',
    ),
    const Item(
      id: 2,
      sectionId: 1,
      topicId: 1,
      deckId: 1,
      orderIndex: 1,
      front: 'Apfel',
      article: 'der',
      plural: 'Äpfel',
      back: 'Apple',
    ),
    const Item(
      id: 3,
      sectionId: 1,
      topicId: 1,
      deckId: 1,
      orderIndex: 2,
      front: 'Milch',
      article: 'die',
      back: 'Milk',
    ),
    const Item(
      id: 4,
      sectionId: 1,
      topicId: 1,
      deckId: 1,
      orderIndex: 3,
      front: 'Wasser',
      article: 'das',
      back: 'Water',
    ),
    const Item(
      id: 5,
      sectionId: 1,
      topicId: 1,
      deckId: 1,
      orderIndex: 4,
      front: 'Kaffee',
      article: 'der',
      back: 'Coffee',
    ),
    const Item(
      id: 6,
      sectionId: 2,
      topicId: 1,
      deckId: 1,
      orderIndex: 5,
      front: 'Ich esse jeden Morgen frisches Brot.',
      back: 'I eat fresh bread every morning.',
    ),
    const Item(
      id: 7,
      sectionId: 2,
      topicId: 1,
      deckId: 1,
      orderIndex: 6,
      front: 'Wir trinken zusammen heißen Kaffee.',
      back: 'We drink hot coffee together.',
    ),
    const Item(
      id: 8,
      sectionId: 2,
      topicId: 1,
      deckId: 1,
      orderIndex: 7,
      front: 'Meine Mutter kocht heute leckere Suppe.',
      back: 'My mother is cooking delicious soup today.',
    ),
  ];

  group('GameGenerators', () {
    test('SentenceBuilder produces shuffled puzzles that verify solved order',
        () {
      final puzzles = generators.generateSentencePuzzles(
        poolItems: sampleItems,
        allDeckItems: sampleItems,
        count: 5,
        random: Random(7),
      );

      expect(puzzles.length, 5);
      for (final p in puzzles) {
        expect(p.correctTokens.length, greaterThanOrEqualTo(3));
        expect(p.shuffledTokens.length, p.correctTokens.length);
        expect(p.isSolved(p.correctTokens), isTrue);
        expect(p.isSolved(p.shuffledTokens), isFalse);
      }
    });

    test('MatchPairs creates unique 5-pair rounds', () {
      final rounds = generators.generateMatchRounds(
        poolItems: sampleItems,
        allDeckItems: sampleItems,
        rounds: 2,
        pairsPerRound: 5,
        random: Random(7),
      );

      expect(rounds.length, 2);
      expect(rounds.first.leftOrder.length, 5);
      expect(rounds.first.rightOrder.length, 5);
    });

    test('ArticleRush only includes der/die/das nouns', () {
      final qs = generators.generateArticleRush(
        poolItems: sampleItems,
        allDeckItems: sampleItems,
        count: 10,
        random: Random(7),
      );

      expect(qs.length, 5);
      expect(
        qs.every((q) => {'der', 'die', 'das'}.contains(q.article)),
        isTrue,
      );
    });

    test('FillBlank masks a word and provides 4 unique options', () {
      final qs = generators.generateFillBlankQuestions(
        poolItems: sampleItems,
        allDeckItems: sampleItems,
        count: 5,
        random: Random(7),
      );

      expect(qs, isNotEmpty);
      for (final q in qs) {
        expect(q.maskedSentence, contains('____'));
        expect(q.options.length, 4);
        expect(q.options, contains(q.missingWord));
      }
    });

    test('ListenPick creates 4-option audio questions', () {
      final qs = generators.generateListenPickQuestions(
        poolItems: sampleItems,
        allDeckItems: sampleItems,
        count: 5,
        random: Random(7),
      );

      expect(qs.length, 5);
      for (final q in qs) {
        expect(q.options.length, 4);
        expect(q.options, contains(q.correctAnswer));
      }
    });
  });

  group('GamificationEngine', () {
    test('computes XP, level, and daily quests from stats and game sessions',
        () {
      final summary = engine.compute(
        allDailyStats: const [
          DailyStats(
            date: '2026-12-22',
            deckId: 1,
            newLearned: 5,
            reviewsDone: 10,
            quizzesTaken: 1,
            mcqAnswered: 10,
            correct: 8,
            minutesStudied: 6,
          ),
        ],
        allQuizSessions: [
          QuizSession(
            id: 1,
            deckId: 1,
            type: 'sentenceBuilder',
            startedAt: DateTime(2026, 12, 22, 9, 0),
            finishedAt: DateTime(2026, 12, 22, 9, 3),
            totalQuestions: 8,
            correctAnswers: 7,
          ),
        ],
        todayDateKey: '2026-12-22',
      );

      expect(summary.completedQuestsCount, 3);
      expect(summary.totalXp, greaterThan(300));
      expect(summary.level, greaterThanOrEqualTo(2));
    });

    test('awards Bronze, Silver, and Gold topic crowns based on mastery', () {
      expect(
        engine.crownForTopic(totalItems: 100, learnedCount: 0, matureCount: 0),
        TopicCrown.none,
      );
      expect(
        engine.crownForTopic(totalItems: 100, learnedCount: 20, matureCount: 0),
        TopicCrown.bronze,
      );
      expect(
        engine.crownForTopic(totalItems: 100, learnedCount: 55, matureCount: 10),
        TopicCrown.silver,
      );
      expect(
        engine.crownForTopic(totalItems: 100, learnedCount: 85, matureCount: 45),
        TopicCrown.gold,
      );
    });
  });
}
