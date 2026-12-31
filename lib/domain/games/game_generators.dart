import 'dart:math';

import '../models/models.dart';
import 'german_sentence_generator.dart';

/// A single scrambled-sentence puzzle built from an example sentence item.
class SentencePuzzle {
  const SentencePuzzle({
    required this.item,
    required this.correctTokens,
    required this.shuffledTokens,
    this.ruleTitle,
    this.structure,
    this.explanation,
  });

  final Item item;
  final List<String> correctTokens;
  final List<String> shuffledTokens;
  final String? ruleTitle;
  final String? structure;
  final String? explanation;

  bool isSolved(List<String> selected) {
    if (selected.length != correctTokens.length) return false;
    for (var i = 0; i < correctTokens.length; i++) {
      if (selected[i] != correctTokens[i]) return false;
    }
    return true;
  }
}

/// A single pair in a Match Pairs round.
class MatchPair {
  const MatchPair({
    required this.item,
    required this.german,
    required this.english,
  });

  final Item item;
  final String german;
  final String english;
}

/// One board of 4–5 pairs with independently shuffled left and right columns.
class MatchRound {
  const MatchRound({
    required this.leftOrder,
    required this.rightOrder,
  });

  final List<MatchPair> leftOrder;
  final List<MatchPair> rightOrder;
}

/// A single Article Rush question (`der` / `die` / `das`).
class ArticleRushQuestion {
  const ArticleRushQuestion({
    required this.item,
    required this.article,
    required this.noun,
    required this.english,
    this.pronunciation,
    this.pronunciationLocal,
  });

  final Item item;
  final String article;
  final String noun;
  final String english;
  final String? pronunciation;
  final String? pronunciationLocal;
}

/// A contextual Fill-in-the-Blank question built from a multi-word sentence.
class FillBlankQuestion {
  const FillBlankQuestion({
    required this.item,
    required this.maskedSentence,
    required this.missingWord,
    required this.options,
    required this.english,
  });

  final Item item;
  final String maskedSentence;
  final String missingWord;
  final List<String> options;
  final String english;
}

/// An audio-first Listen & Pick question.
class ListenPickQuestion {
  const ListenPickQuestion({
    required this.item,
    required this.spokenText,
    required this.correctAnswer,
    required this.options,
    this.pronunciation,
    this.pronunciationLocal,
  });

  final Item item;
  final String spokenText;
  final String correctAnswer;
  final List<String> options;
  final String? pronunciation;
  final String? pronunciationLocal;
}

/// Pure-Dart generators for all interactive learning mini-games.
class GameGenerators {
  const GameGenerators();

  /// Identifies sentence-like items (multi-word expressions/sentences with >= 3 words).
  static bool isSentenceItem(Item item) {
    final tokens = tokenizeSentence(item.front);
    return tokens.length >= 3;
  }

  /// Splits a German sentence into clean word tokens, preserving natural punctuation.
  static List<String> tokenizeSentence(String sentence) {
    return sentence
        .trim()
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toList();
  }

  static const _sentenceGenerator = GermanSentenceGenerator();

  /// Generates [count] Sentence Builder puzzles mixing freshly generated
  /// grammatically valid German sentences (unlimited variety on the fly!)
  /// with curated deck example sentences.
  List<SentencePuzzle> generateSentencePuzzles({
    required List<Item> poolItems,
    required List<Item> allDeckItems,
    int count = 8,
    String levelCode = 'A1',
    bool includeDynamic = true,
    Random? random,
  }) {
    final rng = random ?? Random();
    final selected = <(Item item, SentenceBreakdown breakdown)>[];

    // Generate ~65% brand-new valid German sentences on the fly each round.
    if (includeDynamic) {
      final dynamicTarget = max(1, (count * 0.65).round());
      final nounsPool = poolItems.isNotEmpty ? poolItems : allDeckItems;
      final generated = _sentenceGenerator.generate(
        nounsPool: nounsPool,
        levelCode: levelCode,
        count: dynamicTarget,
        random: rng,
      );
      for (var i = 0; i < generated.length; i++) {
        final s = generated[i];
        selected.add((
          GermanSentenceGenerator.toSyntheticItem(s, i),
          SentenceBreakdown(
            ruleTitle: s.ruleTitle,
            structure: s.structure,
            explanation: s.explanation,
          ),
        ));
      }
    }

    // Fill remaining slots with curated deck example sentences.
    final primary = poolItems.where(isSentenceItem).toList()..shuffle(rng);
    for (final item in primary) {
      if (selected.length >= count) break;
      selected.add((item, GermanSentenceGenerator.explainSentence(item.front)));
    }

    if (selected.length < count) {
      final usedIds = selected.map((e) => e.$1.id).toSet();
      final fallback = allDeckItems
          .where((i) => !usedIds.contains(i.id) && isSentenceItem(i))
          .toList()
        ..shuffle(rng);
      for (final item in fallback.take(count - selected.length)) {
        selected.add(
          (item, GermanSentenceGenerator.explainSentence(item.front)),
        );
      }
    }

    // If still short (e.g. vocab-only topic), top up with more generated sentences.
    if (selected.length < count && includeDynamic) {
      final extra = _sentenceGenerator.generate(
        nounsPool: allDeckItems,
        levelCode: levelCode,
        count: count - selected.length,
        random: rng,
      );
      for (var i = 0; i < extra.length; i++) {
        final s = extra[i];
        selected.add((
          GermanSentenceGenerator.toSyntheticItem(s, 1000 + i),
          SentenceBreakdown(
            ruleTitle: s.ruleTitle,
            structure: s.structure,
            explanation: s.explanation,
          ),
        ));
      }
    }

    selected.shuffle(rng);

    final puzzles = <SentencePuzzle>[];
    for (final (item, breakdown) in selected.take(count)) {
      final tokens = tokenizeSentence(item.front);
      if (tokens.length < 2) continue;
      final shuffled = List<String>.of(tokens);
      for (var attempt = 0; attempt < 6; attempt++) {
        shuffled.shuffle(rng);
        if (!_listEquals(shuffled, tokens)) break;
      }
      if (_listEquals(shuffled, tokens) && shuffled.length >= 2) {
        final first = shuffled.removeAt(0);
        shuffled.add(first);
      }
      puzzles.add(
        SentencePuzzle(
          item: item,
          correctTokens: tokens,
          shuffledTokens: shuffled,
          ruleTitle: breakdown.ruleTitle,
          structure: breakdown.structure,
          explanation: breakdown.explanation,
        ),
      );
    }
    return puzzles;
  }

  /// Generates [rounds] boards of [pairsPerRound] Match Pairs.
  List<MatchRound> generateMatchRounds({
    required List<Item> poolItems,
    required List<Item> allDeckItems,
    int rounds = 3,
    int pairsPerRound = 5,
    Random? random,
  }) {
    final rng = random ?? Random();
    final candidates = List<Item>.of(poolItems)..shuffle(rng);
    if (candidates.length < pairsPerRound) {
      final usedIds = candidates.map((i) => i.id).toSet();
      final extra = allDeckItems.where((i) => !usedIds.contains(i.id)).toList()
        ..shuffle(rng);
      candidates.addAll(extra);
    }

    final result = <MatchRound>[];
    var cursor = 0;
    for (var r = 0; r < rounds; r++) {
      final roundPairs = <MatchPair>[];
      final seenGerman = <String>{};
      final seenEnglish = <String>{};

      var checked = 0;
      while (roundPairs.length < pairsPerRound &&
          candidates.isNotEmpty &&
          checked < candidates.length * 2) {
        final item = candidates[cursor % candidates.length];
        cursor++;
        checked++;
        final german = item.displayFront.trim();
        final english = item.back.trim();
        if (german.isEmpty || english.isEmpty) continue;
        // Prefer concise vocab for Match Pairs tiles (<= 40 chars).
        if (german.length > 42 || english.length > 48) continue;
        if (!seenGerman.add(german.toLowerCase())) continue;
        if (!seenEnglish.add(english.toLowerCase())) continue;
        roundPairs.add(MatchPair(item: item, german: german, english: english));
      }

      if (roundPairs.length >= 2) {
        final left = List<MatchPair>.of(roundPairs)..shuffle(rng);
        final right = List<MatchPair>.of(roundPairs)..shuffle(rng);
        result.add(MatchRound(leftOrder: left, rightOrder: right));
      }
    }
    return result;
  }

  /// Generates shuffled nouns with `der`, `die`, or `das` for Article Rush.
  List<ArticleRushQuestion> generateArticleRush({
    required List<Item> poolItems,
    required List<Item> allDeckItems,
    int count = 30,
    Random? random,
  }) {
    final rng = random ?? Random();
    bool isArticleItem(Item item) {
      final a = item.article?.trim().toLowerCase();
      return a == 'der' || a == 'die' || a == 'das';
    }

    final primary = poolItems.where(isArticleItem).toList()..shuffle(rng);
    final selected = <Item>[...primary];

    if (selected.length < count) {
      final usedIds = selected.map((i) => i.id).toSet();
      final fallback = allDeckItems
          .where((i) => !usedIds.contains(i.id) && isArticleItem(i))
          .toList()
        ..shuffle(rng);
      selected.addAll(fallback.take(count - selected.length));
    }

    return selected.take(count).map((item) {
      return ArticleRushQuestion(
        item: item,
        article: item.article!.trim().toLowerCase(),
        noun: item.front.trim(),
        english: item.back.trim(),
        pronunciation: item.pronunciation,
        pronunciationLocal: item.pronunciationLocal,
      );
    }).toList();
  }

  /// Generates Fill-in-the-Blank questions mixing freshly generated German
  /// sentences with curated deck example sentences.
  List<FillBlankQuestion> generateFillBlankQuestions({
    required List<Item> poolItems,
    required List<Item> allDeckItems,
    int count = 8,
    String levelCode = 'A1',
    bool includeDynamic = true,
    Random? random,
  }) {
    final rng = random ?? Random();
    final selected = <Item>[];

    if (includeDynamic) {
      final dynamicTarget = max(1, (count * 0.65).round());
      final nounsPool = poolItems.isNotEmpty ? poolItems : allDeckItems;
      final generated = _sentenceGenerator.generate(
        nounsPool: nounsPool,
        levelCode: levelCode,
        count: dynamicTarget,
        random: rng,
      );
      for (var i = 0; i < generated.length; i++) {
        selected.add(GermanSentenceGenerator.toSyntheticItem(generated[i], i));
      }
    }

    final primary = poolItems.where(isSentenceItem).toList()..shuffle(rng);
    for (final item in primary) {
      if (selected.length >= count) break;
      selected.add(item);
    }

    if (selected.length < count) {
      final usedIds = selected.map((i) => i.id).toSet();
      final fallback = allDeckItems
          .where((i) => !usedIds.contains(i.id) && isSentenceItem(i))
          .toList()
        ..shuffle(rng);
      selected.addAll(fallback.take(count - selected.length));
    }

    selected.shuffle(rng);

    // Build a clean distractor vocabulary pool of single German words.
    final wordPool = <String>{};
    for (final item in allDeckItems) {
      for (final token in tokenizeSentence(item.front)) {
        final cleaned = _stripPunctuation(token);
        if (cleaned.length >= 3 && !_stopWords.contains(cleaned.toLowerCase())) {
          wordPool.add(cleaned);
        }
      }
    }
    final wordPoolList = wordPool.toList();

    final questions = <FillBlankQuestion>[];
    for (final item in selected) {
      if (questions.length >= count) break;
      final tokens = tokenizeSentence(item.front);
      if (tokens.length < 3) continue;

      // Pick the best target word (prefer longer content word).
      var bestIdx = -1;
      var bestScore = -1;
      for (var i = 0; i < tokens.length; i++) {
        final cleaned = _stripPunctuation(tokens[i]);
        if (cleaned.length < 3) continue;
        final isStop = _stopWords.contains(cleaned.toLowerCase());
        final score = cleaned.length + (isStop ? 0 : 10);
        if (score > bestScore) {
          bestScore = score;
          bestIdx = i;
        }
      }
      if (bestIdx == -1) continue;

      final rawToken = tokens[bestIdx];
      final missingWord = _stripPunctuation(rawToken);
      final trailingPunct = rawToken.substring(missingWord.length);
      final maskedTokens = List<String>.of(tokens);
      maskedTokens[bestIdx] = '____$trailingPunct';

      final distractors = <String>[];
      final seenLower = <String>{missingWord.toLowerCase()};
      final isCapitalized = missingWord.isNotEmpty &&
          missingWord[0] == missingWord[0].toUpperCase() &&
          missingWord[0] != missingWord[0].toLowerCase();

      // Prefer distractors with matching capitalization (nouns vs verbs/adjectives).
      final preferred = wordPoolList
          .where(
            (w) =>
                !seenLower.contains(w.toLowerCase()) &&
                (w[0] == w[0].toUpperCase()) == isCapitalized,
          )
          .toList()
        ..shuffle(rng);

      for (final w in preferred) {
        if (distractors.length >= 3) break;
        if (seenLower.add(w.toLowerCase())) {
          distractors.add(w);
        }
      }

      if (distractors.length < 3) {
        final any = List<String>.of(wordPoolList)..shuffle(rng);
        for (final w in any) {
          if (distractors.length >= 3) break;
          if (seenLower.add(w.toLowerCase())) {
            distractors.add(w);
          }
        }
      }

      if (distractors.length < 3) continue;

      final options = <String>[missingWord, ...distractors]..shuffle(rng);
      questions.add(
        FillBlankQuestion(
          item: item,
          maskedSentence: maskedTokens.join(' '),
          missingWord: missingWord,
          options: options,
          english: item.back,
        ),
      );
    }
    return questions;
  }

  /// Generates Listen & Pick questions (TTS speaks German, user picks English).
  List<ListenPickQuestion> generateListenPickQuestions({
    required List<Item> poolItems,
    required List<Item> allDeckItems,
    int count = 10,
    Random? random,
  }) {
    final rng = random ?? Random();
    final primary = List<Item>.of(poolItems)..shuffle(rng);
    final selected = <Item>[...primary];

    if (selected.length < count) {
      final usedIds = selected.map((i) => i.id).toSet();
      final fallback = allDeckItems
          .where((i) => !usedIds.contains(i.id))
          .toList()
        ..shuffle(rng);
      selected.addAll(fallback.take(count - selected.length));
    }

    final allBacks = allDeckItems
        .map((i) => i.back.trim())
        .where((b) => b.isNotEmpty)
        .toSet()
        .toList();

    final questions = <ListenPickQuestion>[];
    for (final item in selected) {
      if (questions.length >= count) break;
      final spoken = item.displayFront.trim();
      final answer = item.back.trim();
      if (spoken.isEmpty || answer.isEmpty) continue;

      final distractors = allBacks
          .where((b) => b.toLowerCase() != answer.toLowerCase())
          .toList()
        ..shuffle(rng);
      if (distractors.length < 3) continue;

      final options = <String>[answer, ...distractors.take(3)]..shuffle(rng);
      questions.add(
        ListenPickQuestion(
          item: item,
          spokenText: spoken,
          correctAnswer: answer,
          options: options,
          pronunciation: item.pronunciation,
          pronunciationLocal: item.pronunciationLocal,
        ),
      );
    }
    return questions;
  }

  static String _stripPunctuation(String token) {
    return token.replaceAll(RegExp(r'[.,!?;:„"“”()]+$'), '');
  }

  static bool _listEquals(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  static const Set<String> _stopWords = {
    'ich',
    'du',
    'er',
    'sie',
    'es',
    'wir',
    'ihr',
    'der',
    'die',
    'das',
    'den',
    'dem',
    'ein',
    'eine',
    'einen',
    'einem',
    'und',
    'oder',
    'aber',
    'ist',
    'bin',
    'sind',
    'hat',
    'in',
    'im',
    'am',
    'um',
    'zu',
    'mit',
    'von',
    'aus',
    'auf',
    'für',
  };
}
