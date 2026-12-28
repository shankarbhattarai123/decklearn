import 'dart:math';

import 'package:decklearn/domain/games/german_sentence_generator.dart';
import 'package:decklearn/domain/models/models.dart';
import 'package:decklearn/domain/quiz/question_generator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const generator = GermanSentenceGenerator();

  final sampleNouns = [
    const Item(
      id: 1,
      deckId: 1,
      topicId: 1,
      sectionId: 1,
      orderIndex: 0,
      article: 'der',
      front: 'Vertrag',
      back: 'Contract',
    ),
    const Item(
      id: 2,
      deckId: 1,
      topicId: 1,
      sectionId: 1,
      orderIndex: 1,
      article: 'die',
      front: 'Lösung',
      back: 'Solution',
    ),
    const Item(
      id: 3,
      deckId: 1,
      topicId: 1,
      sectionId: 1,
      orderIndex: 2,
      article: 'das',
      front: 'Projekt',
      back: 'Project',
    ),
    const Item(
      id: 4,
      deckId: 1,
      topicId: 1,
      sectionId: 1,
      orderIndex: 3,
      article: 'der',
      front: 'Apfel',
      back: 'Apple',
    ),
  ];

  test('declines German articles accurately across Nominativ, Akkusativ, Dativ',
      () {
    expect(GermanSentenceGenerator.definiteArticle('der', 'nom'), 'der');
    expect(GermanSentenceGenerator.definiteArticle('der', 'akk'), 'den');
    expect(GermanSentenceGenerator.definiteArticle('der', 'dat'), 'dem');
    expect(GermanSentenceGenerator.definiteArticle('die', 'akk'), 'die');
    expect(GermanSentenceGenerator.definiteArticle('die', 'dat'), 'der');
    expect(GermanSentenceGenerator.definiteArticle('das', 'akk'), 'das');
    expect(GermanSentenceGenerator.definiteArticle('das', 'dat'), 'dem');

    expect(GermanSentenceGenerator.indefiniteArticle('der', 'akk'), 'einen');
    expect(GermanSentenceGenerator.indefiniteArticle('die', 'akk'), 'eine');
    expect(GermanSentenceGenerator.indefiniteArticle('das', 'akk'), 'ein');

    expect(GermanSentenceGenerator.englishIndefinite('Apple'), 'an apple');
    expect(GermanSentenceGenerator.englishIndefinite('Book'), 'a book');
    expect(
      GermanSentenceGenerator.englishIndefinite('University'),
      'a university',
    );
  });

  test('generates unique, valid German <-> English sentences across A1–C2', () {
    for (final level in const ['A1', 'A2', 'B1', 'B2', 'C1', 'C2']) {
      final sentences = generator.generate(
        nounsPool: sampleNouns,
        levelCode: level,
        count: 25,
        random: Random(100 + level.codeUnitAt(0) + level.codeUnitAt(1)),
      );
      expect(sentences.length, 25, reason: 'Expected 25 sentences for $level');
      final uniqueGerman = sentences.map((s) => s.german.toLowerCase()).toSet();
      expect(uniqueGerman.length, 25);

      for (final s in sentences) {
        expect(s.german.trim(), isNotEmpty);
        expect(s.english.trim(), isNotEmpty);
        expect(
          s.german.endsWith('.') || s.german.endsWith('?'),
          isTrue,
          reason: 'Missing ending punctuation: ${s.german}',
        );
        expect(s.german.split(' ').length, greaterThanOrEqualTo(3));
      }
    }
  });

  test('QuestionGenerator.dynamicSentences produces 6-option fresh MCQs', () {
    const qg = QuestionGenerator();
    const schema = DeckSchema(
      frontLabel: 'German',
      backLabel: 'English',
      hasArticle: true,
      hasPlural: true,
      hasPronunciation: true,
      hasLocalPronunciation: false,
      ttsLocale: 'de-DE',
    );

    final questions = qg.generate(
      poolItems: sampleNouns,
      allDeckItems: sampleNouns,
      statesByItemId: const {},
      schema: schema,
      quizType: QuizType.dynamicSentences,
      count: 10,
      levelCode: 'B2',
      random: Random(99),
    );

    expect(questions.length, 10);
    for (final q in questions) {
      expect(q.options.length, QuestionGenerator.mcqOptionCount);
      expect(q.options, contains(q.correctAnswer));
      expect(q.item.id, lessThan(0));
      expect(q.prompt, isNotEmpty);
    }
  });
}
