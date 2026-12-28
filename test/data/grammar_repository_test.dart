import 'dart:io';

import 'package:decklearn/data/grammar/grammar_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('loads all 69 German A1–C2 Grammar chapters with valid quizzes',
      () async {
    final repo = GrammarRepository(
      assetLoader: (path) => File(path).readAsString(),
    );

    final chapters = await repo.getChapters();
    expect(chapters.length, 69);
    expect(chapters.where((c) => c.level == 'A1').length, 17);
    expect(chapters.where((c) => c.level == 'A2').length, 12);
    expect(chapters.where((c) => c.level == 'B1').length, 10);
    expect(chapters.where((c) => c.level == 'B2').length, 10);
    expect(chapters.where((c) => c.level == 'C1').length, 10);
    expect(chapters.where((c) => c.level == 'C2').length, 10);

    var totalQuizQuestions = 0;
    for (final c in chapters) {
      expect(c.id, isNotEmpty);
      expect(c.title, isNotEmpty);
      expect(c.sections, isNotEmpty);
      expect(c.quiz.length, greaterThanOrEqualTo(6));
      for (final q in c.quiz) {
        expect(q.options.length, 4);
        expect(q.correctIndex, inInclusiveRange(0, q.options.length - 1));
        expect(q.explanation, isNotEmpty);
        totalQuizQuestions++;
      }
    }
    expect(totalQuizQuestions, 414);

    final prep = await repo.getChapterById('prepositions');
    expect(prep, isNotNull);
    expect(prep!.title, contains('Prepositions'));
    expect(prep.level, 'A1');

    final c2Chapter = chapters.firstWhere((c) => c.level == 'C2');
    expect(c2Chapter.sections, isNotEmpty);
  });
}
