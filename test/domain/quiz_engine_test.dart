import 'dart:math';

import 'package:decklearn/domain/models/models.dart';
import 'package:decklearn/domain/quiz/answer_checker.dart';
import 'package:decklearn/domain/quiz/question_generator.dart';
import 'package:flutter_test/flutter_test.dart';

const _schema = DeckSchema(
  hasArticle: true,
  hasPlural: true,
  hasPronunciation: true,
  hasLocalPronunciation: true,
  frontLabel: 'German',
  backLabel: 'English',
  ttsLocale: 'de-DE',
);

Item _item({
  required int id,
  int topicId = 1,
  int sectionId = 1,
  required String front,
  String? article,
  String? plural,
  required String back,
}) {
  return Item(
    id: id,
    deckId: 1,
    topicId: topicId,
    sectionId: sectionId,
    orderIndex: id,
    front: front,
    article: article,
    plural: plural,
    back: back,
  );
}

void main() {
  const checker = AnswerChecker();
  const generator = QuestionGenerator();

  group('AnswerChecker', () {
    test('umlaut-lenient matching accepts ae/oe/ue/ss for ä/ö/ü/ß', () {
      final item = _item(
        id: 1,
        front: 'Brötchen',
        article: 'das',
        back: 'Bread roll',
      );
      final res = checker.checkFrontAnswer(
        userInput: 'das Broetchen!',
        item: item,
      );
      expect(res.correct, isTrue);
      expect(res.almost, isFalse);

      final verb = _item(id: 2, front: 'heißen', back: 'To be called');
      final res2 = checker.checkFrontAnswer(userInput: 'heissen', item: verb);
      expect(res2.correct, isTrue);
    });

    test('article-only-wrong or missing article returns almost', () {
      final item = _item(id: 1, front: 'Brot', article: 'das', back: 'Bread');

      final wrongArticle = checker.checkFrontAnswer(
        userInput: 'der Brot',
        item: item,
      );
      expect(wrongArticle.correct, isFalse);
      expect(wrongArticle.almost, isTrue);

      final missingArticle = checker.checkFrontAnswer(
        userInput: 'Brot',
        item: item,
      );
      expect(missingArticle.correct, isFalse);
      expect(missingArticle.almost, isTrue);

      final lenient = checker.checkFrontAnswer(
        userInput: 'Brot',
        item: item,
        config: const AnswerCheckConfig(requireArticleForNouns: false),
      );
      expect(lenient.correct, isTrue);
    });

    test('accepts any one of multiple English meanings separated by / or ,',
        () {
      final r1 = checker.checkMeaningAnswer(
        userInput: 'luck',
        expectedBack: 'Happiness / Luck',
      );
      expect(r1.correct, isTrue);

      final r2 = checker.checkMeaningAnswer(
        userInput: 'Happiness',
        expectedBack: 'Happiness / Luck',
      );
      expect(r2.correct, isTrue);
    });
  });

  group('QuestionGenerator', () {
    test('distractors are unique and never share the same English meaning', () {
      final items = [
        _item(id: 1, front: 'Brot', article: 'das', back: 'Bread'),
        // Same English meaning as item 1 -> must never be a distractor for item 1
        _item(id: 2, front: 'Laib', article: 'der', back: 'Bread'),
        _item(id: 3, front: 'Reis', article: 'der', back: 'Rice'),
        _item(id: 4, front: 'Ei', article: 'das', back: 'Egg'),
        _item(id: 5, front: 'Fisch', article: 'der', back: 'Fish'),
      ];

      final questions = generator.generate(
        poolItems: [items.first],
        allDeckItems: items,
        statesByItemId: const {},
        schema: _schema,
        quizType: QuizType.mcqForward,
        count: 1,
        random: Random(7),
      );

      expect(questions.length, 1);
      final opts = questions.first.options;
      expect(opts.length, 4);
      expect(opts.toSet().length, 4);
      expect(opts, contains('Bread'));
      expect(opts.where((o) => o == 'Bread').length, 1);
    });

    test('falls back from small section to topic and deck for distractors', () {
      final items = [
        // Section 1 has only 2 items
        _item(id: 1, topicId: 1, sectionId: 1, front: 'Brot', article: 'das', back: 'Bread'),
        _item(id: 2, topicId: 1, sectionId: 1, front: 'Ei', article: 'das', back: 'Egg'),
        // Section 2 (same topic) has 1 item
        _item(id: 3, topicId: 1, sectionId: 2, front: 'Apfel', article: 'der', back: 'Apple'),
        // Topic 2 (different topic, same deck) has 2 items
        _item(id: 4, topicId: 2, sectionId: 3, front: 'Haus', article: 'das', back: 'House'),
        _item(id: 5, topicId: 2, sectionId: 3, front: 'Tisch', article: 'der', back: 'Table'),
      ];

      final questions = generator.generate(
        poolItems: [items.first],
        allDeckItems: items,
        statesByItemId: const {},
        schema: _schema,
        quizType: QuizType.mcqForward,
        count: 1,
        random: Random(12),
      );

      final opts = questions.first.options;
      expect(opts.length, 5);
      expect(opts, containsAll(['Bread', 'Egg', 'Apple', 'House', 'Table']));
    });

    test('generates 6 unique MCQ options when deck has 6+ distinct items', () {
      final items = List.generate(
        10,
        (i) => _item(
          id: i + 1,
          front: 'Wort$i',
          article: 'der',
          plural: 'Wörter$i',
          back: 'Meaning$i',
        ),
      );

      final questions = generator.generate(
        poolItems: items,
        allDeckItems: items,
        statesByItemId: const {},
        schema: _schema,
        quizType: QuizType.mcqForward,
        count: 5,
        random: Random(42),
      );

      expect(questions.length, 5);
      for (final q in questions) {
        expect(q.options.length, 6);
        expect(q.options.toSet().length, 6);
        expect(q.options, contains(q.correctAnswer));
      }
    });

    test('count: null (All) includes every item in the topic in random order',
        () {
      final topicItems = List.generate(
        15,
        (i) => _item(
          id: i + 1,
          topicId: 3,
          front: 'Wort$i',
          article: 'die',
          back: 'Meaning$i',
        ),
      );

      final run1 = generator.generate(
        poolItems: topicItems,
        allDeckItems: topicItems,
        statesByItemId: const {},
        schema: _schema,
        quizType: QuizType.mcqForward,
        count: null,
        random: Random(1),
      );
      final run2 = generator.generate(
        poolItems: topicItems,
        allDeckItems: topicItems,
        statesByItemId: const {},
        schema: _schema,
        quizType: QuizType.mcqForward,
        count: null,
        random: Random(2),
      );

      expect(run1.length, 15);
      expect(run2.length, 15);
      expect(
        run1.map((q) => q.item.id).toSet(),
        topicItems.map((i) => i.id).toSet(),
      );
      expect(
        run1.map((q) => q.item.id).toList(),
        isNot(equals(run2.map((q) => q.item.id).toList())),
      );
    });

    test('falls back to typing when deck has fewer than 4 items', () {
      final smallDeck = [
        _item(id: 1, front: 'Hallo', back: 'Hello'),
        _item(id: 2, front: 'Tschüss', back: 'Bye'),
        _item(id: 3, front: 'Danke', back: 'Thanks'),
      ];

      final questions = generator.generate(
        poolItems: smallDeck,
        allDeckItems: smallDeck,
        statesByItemId: const {},
        schema: _schema,
        quizType: QuizType.mcqForward,
        count: 3,
        random: Random(1),
      );

      expect(questions.length, 3);
      expect(questions.every((q) => q.isTyping), isTrue);
      expect(questions.every((q) => q.type == QuizType.typing), isTrue);
    });

    test('deterministic output with a fixed seed', () {
      final items = List.generate(
        10,
        (i) => _item(
          id: i + 1,
          front: 'Wort$i',
          article: i.isEven ? 'der' : 'die',
          plural: 'Wörter$i',
          back: 'Word$i',
        ),
      );

      final q1 = generator.generate(
        poolItems: items,
        allDeckItems: items,
        statesByItemId: const {},
        schema: _schema,
        quizType: QuizType.mixedTest,
        count: 8,
        random: Random(99),
      );
      final q2 = generator.generate(
        poolItems: items,
        allDeckItems: items,
        statesByItemId: const {},
        schema: _schema,
        quizType: QuizType.mixedTest,
        count: 8,
        random: Random(99),
      );

      expect(q1.map((q) => q.item.id).toList(), q2.map((q) => q.item.id).toList());
      expect(q1.map((q) => q.type).toList(), q2.map((q) => q.type).toList());
      for (var i = 0; i < q1.length; i++) {
        expect(q1[i].options, q2[i].options);
      }
    });
  });
}
