import 'dart:math';

import '../games/german_sentence_generator.dart';
import '../models/models.dart';

enum QuizType {
  mcqForward('mcqForward', 'MCQ (Front → Back)'),
  mcqReverse('mcqReverse', 'MCQ (Back → Front)'),
  typing('typing', 'Typing'),
  article('article', 'Article'),
  plural('plural', 'Plural'),
  mixedTest('mixedTest', 'Mixed Test'),
  dynamicSentences('dynamicSentences', 'Dynamic Sentences');

  const QuizType(this.wireValue, this.displayName);

  final String wireValue;
  final String displayName;

  ReviewMode toReviewMode() => switch (this) {
        QuizType.mcqForward => ReviewMode.mcqForward,
        QuizType.mcqReverse => ReviewMode.mcqReverse,
        QuizType.typing => ReviewMode.typing,
        QuizType.article => ReviewMode.article,
        QuizType.plural => ReviewMode.plural,
        QuizType.mixedTest => ReviewMode.mixedTest,
        QuizType.dynamicSentences => ReviewMode.mcqForward,
      };
}

class QuizQuestion {
  const QuizQuestion({
    required this.item,
    required this.type,
    required this.prompt,
    this.promptSubtitle,
    required this.correctAnswer,
    required this.options,
    required this.isTyping,
    this.ruleTitle,
    this.structure,
    this.explanation,
  });

  final Item item;

  /// Concrete question type (`mcqForward`, `mcqReverse`, `typing`, `article`, `plural`).
  final QuizType type;

  final String prompt;
  final String? promptSubtitle;
  final String correctAnswer;
  final List<String> options;
  final bool isTyping;
  final String? ruleTitle;
  final String? structure;
  final String? explanation;
}

class QuestionGenerator {
  const QuestionGenerator();

  /// Target number of choices for MCQ questions (1 correct + 5 distractors).
  static const int mcqOptionCount = 6;
  static const int _targetDistractors = mcqOptionCount - 1;
  static const _sentenceGenerator = GermanSentenceGenerator();

  /// Generates up to [count] quiz questions from [poolItems], using
  /// [allDeckItems] as the fallback distractor pool.
  /// When [count] is `null`, includes all eligible items in random order.
  List<QuizQuestion> generate({
    required List<Item> poolItems,
    required List<Item> allDeckItems,
    required Map<int, CardState> statesByItemId,
    required DeckSchema schema,
    required QuizType quizType,
    int? count = 20,
    String levelCode = 'A1',
    required Random random,
  }) {
    if (quizType == QuizType.dynamicSentences) {
      return _generateDynamicSentenceQuiz(
        nounsPool: poolItems.isNotEmpty ? poolItems : allDeckItems,
        levelCode: levelCode,
        count: count ?? 25,
        random: random,
      );
    }

    if (poolItems.isEmpty || (count != null && count <= 0)) return const [];

    final canUseMcq = allDeckItems.length >= 4;
    final effectiveType = (!canUseMcq &&
            (quizType == QuizType.mcqForward ||
                quizType == QuizType.mcqReverse))
        ? QuizType.typing
        : quizType;

    // Filter eligible items for article/plural quizzes.
    final eligible = switch (effectiveType) {
      QuizType.article => poolItems
          .where((i) => i.article != null && i.article!.trim().isNotEmpty)
          .toList(),
      QuizType.plural => poolItems
          .where((i) => i.plural != null && i.plural!.trim().isNotEmpty)
          .toList(),
      _ => List<Item>.of(poolItems),
    };

    if (eligible.isEmpty) return const [];

    // When `count` is null ("All"), include every eligible item in random order.
    // Otherwise mixedTest weights toward weak items and other types shuffle.
    final List<Item> selectedItems;
    if (count == null) {
      selectedItems = _sampleShuffled(eligible, eligible.length, random);
    } else if (effectiveType == QuizType.mixedTest) {
      selectedItems =
          _sampleWeightedWeak(eligible, statesByItemId, count, random);
    } else {
      selectedItems = _sampleShuffled(eligible, count, random);
    }

    final distinctArticles = allDeckItems
        .map((i) => i.article?.trim())
        .whereType<String>()
        .where((a) => a.isNotEmpty)
        .toSet()
        .toList()
      ..sort();

    final questions = <QuizQuestion>[];
    for (final item in selectedItems) {
      final concreteType = effectiveType == QuizType.mixedTest
          ? _pickMixedTypeForItem(
              item: item,
              schema: schema,
              canUseMcq: canUseMcq,
              articleChoicesCount: distinctArticles.length,
              random: random,
            )
          : effectiveType;

      questions.add(
        _buildQuestion(
          item: item,
          type: concreteType,
          allDeckItems: allDeckItems,
          distinctArticles: distinctArticles,
          canUseMcq: canUseMcq,
          random: random,
        ),
      );
    }

    return questions;
  }

  List<QuizQuestion> _generateDynamicSentenceQuiz({
    required List<Item> nounsPool,
    required String levelCode,
    required int count,
    required Random random,
  }) {
    if (count <= 0) return const [];
    final generated = _sentenceGenerator.generate(
      nounsPool: nounsPool,
      levelCode: levelCode,
      count: count + _targetDistractors + 6,
      random: random,
    );
    if (generated.length < 2) return const [];

    final allEnglish = generated.map((s) => s.english).toList();
    final questions = <QuizQuestion>[];
    final target = min(count, generated.length);

    for (var i = 0; i < target; i++) {
      final sentence = generated[i];
      final distractors = <String>[];
      final seen = <String>{sentence.english.toLowerCase()};

      // Prioritize minimal-pair confusable distractors first so learners
      // must actually check subject, verb, tense, time, and articles.
      final minimalPairs = List<String>.of(sentence.distractors)
        ..shuffle(random);
      for (final en in minimalPairs) {
        if (distractors.length >= _targetDistractors) break;
        if (seen.add(en.toLowerCase())) {
          distractors.add(en);
        }
      }

      // Fall back to other generated sentences only if fewer than 5 exist.
      if (distractors.length < _targetDistractors) {
        final pool = List<String>.of(allEnglish)..shuffle(random);
        for (final en in pool) {
          if (distractors.length >= _targetDistractors) break;
          if (seen.add(en.toLowerCase())) {
            distractors.add(en);
          }
        }
      }

      final options = <String>[sentence.english, ...distractors]
        ..shuffle(random);
      questions.add(
        QuizQuestion(
          item: GermanSentenceGenerator.toSyntheticItem(sentence, i),
          type: QuizType.dynamicSentences,
          prompt: sentence.german,
          correctAnswer: sentence.english,
          options: options,
          isTyping: false,
          ruleTitle: sentence.ruleTitle,
          structure: sentence.structure,
          explanation: sentence.explanation,
        ),
      );
    }
    return questions;
  }

  List<Item> _sampleShuffled(List<Item> items, int count, Random random) {
    final copy = List<Item>.of(items);
    copy.shuffle(random);
    return copy.take(count).toList();
  }

  /// Samples up to [count] items without replacement, weighting weaker items
  /// (more lapses, lower ease, not mature) higher.
  List<Item> _sampleWeightedWeak(
    List<Item> items,
    Map<int, CardState> statesByItemId,
    int count,
    Random random,
  ) {
    final remaining = List<Item>.of(items);
    final selected = <Item>[];
    final target = min(count, remaining.length);

    for (var i = 0; i < target; i++) {
      final weights = remaining.map((item) {
        final s = statesByItemId[item.id] ?? CardState.initial(item.id);
        var w = 1.0 + (s.lapses * 2.5);
        if (s.ease < 2.5) {
          w += (2.5 - s.ease) * 3.0;
        }
        if (s.status == CardStatus.mature) {
          w *= 0.5;
        }
        return max(0.2, w);
      }).toList();

      final totalWeight = weights.fold<double>(0, (a, b) => a + b);
      var pick = random.nextDouble() * totalWeight;
      var chosenIdx = remaining.length - 1;
      for (var j = 0; j < weights.length; j++) {
        pick -= weights[j];
        if (pick <= 0) {
          chosenIdx = j;
          break;
        }
      }
      selected.add(remaining.removeAt(chosenIdx));
    }

    return selected;
  }

  QuizType _pickMixedTypeForItem({
    required Item item,
    required DeckSchema schema,
    required bool canUseMcq,
    required int articleChoicesCount,
    required Random random,
  }) {
    final candidates = <QuizType>[QuizType.typing];
    if (canUseMcq) {
      candidates.add(QuizType.mcqForward);
      candidates.add(QuizType.mcqReverse);
    }
    if (schema.hasArticle &&
        item.article != null &&
        item.article!.trim().isNotEmpty &&
        articleChoicesCount >= 2) {
      candidates.add(QuizType.article);
    }
    if (schema.hasPlural &&
        item.plural != null &&
        item.plural!.trim().isNotEmpty) {
      candidates.add(QuizType.plural);
    }
    return candidates[random.nextInt(candidates.length)];
  }

  QuizQuestion _buildQuestion({
    required Item item,
    required QuizType type,
    required List<Item> allDeckItems,
    required List<String> distinctArticles,
    required bool canUseMcq,
    required Random random,
  }) {
    switch (type) {
      case QuizType.mcqForward:
      case QuizType.dynamicSentences:
        final distractors = _pickDistractors(
          target: item,
          allDeckItems: allDeckItems,
          valueOf: (i) => i.back.trim(),
          random: random,
        );
        if (distractors.length < 3) {
          return _buildTypingQuestion(item);
        }
        final options = [item.back.trim(), ...distractors]..shuffle(random);
        return QuizQuestion(
          item: item,
          type: QuizType.mcqForward,
          prompt: item.displayFront,
          promptSubtitle: item.pronunciation,
          correctAnswer: item.back.trim(),
          options: options,
          isTyping: false,
        );

      case QuizType.mcqReverse:
        final distractors = _pickDistractors(
          target: item,
          allDeckItems: allDeckItems,
          valueOf: (i) => i.displayFront.trim(),
          random: random,
        );
        if (distractors.length < 3) {
          return _buildTypingQuestion(item);
        }
        final options = [item.displayFront.trim(), ...distractors]
          ..shuffle(random);
        return QuizQuestion(
          item: item,
          type: QuizType.mcqReverse,
          prompt: item.back.trim(),
          correctAnswer: item.displayFront.trim(),
          options: options,
          isTyping: false,
        );

      case QuizType.typing:
        return _buildTypingQuestion(item);

      case QuizType.article:
        final options = distinctArticles.length >= 2
            ? List<String>.of(distinctArticles)
            : ['der', 'die', 'das'];
        return QuizQuestion(
          item: item,
          type: QuizType.article,
          prompt: item.front,
          promptSubtitle: item.back,
          correctAnswer: item.article!.trim(),
          options: options,
          isTyping: false,
        );

      case QuizType.plural:
        final pluralPool = allDeckItems
            .where((i) => i.plural != null && i.plural!.trim().isNotEmpty)
            .toList();
        if (canUseMcq && pluralPool.length >= 4) {
          final distractors = _pickDistractors(
            target: item,
            allDeckItems: pluralPool,
            valueOf: (i) => i.plural!.trim(),
            random: random,
          );
          if (distractors.length >= 3) {
            final options = [item.plural!.trim(), ...distractors]
              ..shuffle(random);
            return QuizQuestion(
              item: item,
              type: QuizType.plural,
              prompt: item.displayFront,
              promptSubtitle: item.back,
              correctAnswer: item.plural!.trim(),
              options: options,
              isTyping: false,
            );
          }
        }
        return QuizQuestion(
          item: item,
          type: QuizType.plural,
          prompt: item.displayFront,
          promptSubtitle: item.back,
          correctAnswer: item.plural!.trim(),
          options: const [],
          isTyping: true,
        );

      case QuizType.mixedTest:
        return _buildTypingQuestion(item);
    }
  }

  QuizQuestion _buildTypingQuestion(Item item) {
    return QuizQuestion(
      item: item,
      type: QuizType.typing,
      prompt: item.back.trim(),
      correctAnswer: item.displayFront.trim(),
      options: const [],
      isTyping: true,
    );
  }

  /// Picks up to 5 unique distractors (for 6 total options) obeying §5 rules:
  /// 1. Same section -> same topic -> same deck.
  /// 2. Prefer same article (for nouns) and similar length.
  /// 3. Never include duplicates or an item whose English meaning equals [target.back].
  List<String> _pickDistractors({
    required Item target,
    required List<Item> allDeckItems,
    required String Function(Item) valueOf,
    required Random random,
  }) {
    final targetValue = valueOf(target).toLowerCase();
    final targetBack = target.back.trim().toLowerCase();
    final seenValues = <String>{targetValue};
    final result = <String>[];

    final sameSection = <Item>[];
    final sameTopic = <Item>[];
    final restOfDeck = <Item>[];

    for (final candidate in allDeckItems) {
      if (candidate.id == target.id) continue;
      if (candidate.back.trim().toLowerCase() == targetBack) continue;

      if (candidate.sectionId == target.sectionId) {
        sameSection.add(candidate);
      } else if (candidate.topicId == target.topicId) {
        sameTopic.add(candidate);
      } else {
        restOfDeck.add(candidate);
      }
    }

    for (final tier in [sameSection, sameTopic, restOfDeck]) {
      if (result.length >= _targetDistractors) break;
      final sortedTier = _rankTier(tier, target, random);
      for (final candidate in sortedTier) {
        if (result.length >= _targetDistractors) break;
        final val = valueOf(candidate);
        final key = val.toLowerCase();
        if (val.isEmpty || !seenValues.add(key)) continue;
        result.add(val);
      }
    }

    return result;
  }

  List<Item> _rankTier(List<Item> tier, Item target, Random random) {
    final copy = List<Item>.of(tier);
    // Shuffle first so ties are broken deterministically by seeded Random.
    copy.shuffle(random);

    final targetHasArticle =
        target.article != null && target.article!.trim().isNotEmpty;
    final targetWords = target.front.trim().split(RegExp(r'\s+')).length;
    final targetBackWords = target.back.trim().split(RegExp(r'\s+')).length;
    final targetFrontLower = target.front.trim().toLowerCase();
    final targetBackLower = target.back.trim().toLowerCase();

    int score(Item cand) {
      var s = 0;
      final candHasArticle =
          cand.article != null && cand.article!.trim().isNotEmpty;
      // Same grammatical shape (noun with article vs. verb/phrase)
      if (candHasArticle == targetHasArticle) s += 24;
      // Same German gender (der / die / das)
      if (targetHasArticle &&
          cand.article?.trim().toLowerCase() ==
              target.article?.trim().toLowerCase()) {
        s += 18;
      }
      // Similar word count on German & English sides (avoid mixing words with sentences)
      final candWords = cand.front.trim().split(RegExp(r'\s+')).length;
      final candBackWords = cand.back.trim().split(RegExp(r'\s+')).length;
      if ((candWords - targetWords).abs() == 0) {
        s += 16;
      } else if ((candWords - targetWords).abs() == 1) {
        s += 8;
      }
      if ((candBackWords - targetBackWords).abs() == 0) {
        s += 10;
      }
      // Confusable lookalike bonus (shared first letter / 2-letter prefix)
      final cf = cand.front.trim().toLowerCase();
      final cb = cand.back.trim().toLowerCase();
      if (cf.isNotEmpty &&
          targetFrontLower.isNotEmpty &&
          cf[0] == targetFrontLower[0]) {
        s += 10;
        if (cf.length >= 2 &&
            targetFrontLower.length >= 2 &&
            cf.substring(0, 2) == targetFrontLower.substring(0, 2)) {
          s += 8;
        }
      }
      if (cb.isNotEmpty &&
          targetBackLower.isNotEmpty &&
          cb[0] == targetBackLower[0]) {
        s += 6;
      }
      // Penalize large length differences
      final lenDiff = (cand.front.length - target.front.length).abs() +
          (cand.back.length - target.back.length).abs();
      s -= lenDiff;
      return s;
    }

    copy.sort((a, b) => score(b).compareTo(score(a)));
    return copy;
  }
}
