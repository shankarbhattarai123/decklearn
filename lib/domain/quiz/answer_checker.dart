import '../models/models.dart';

class AnswerCheckConfig {
  const AnswerCheckConfig({
    this.requireArticleForNouns = true,
    this.allowUmlautFallback = true,
  });

  final bool requireArticleForNouns;
  final bool allowUmlautFallback;
}

class AnswerCheckResult {
  const AnswerCheckResult({
    required this.correct,
    required this.almost,
    required this.expected,
    required this.feedback,
  });

  final bool correct;
  final bool almost;
  final String expected;
  final String feedback;
}

class AnswerChecker {
  const AnswerChecker();

  static final _trailingPunctuation = RegExp(r'[.!?,;:]+$');
  static final _multiSpace = RegExp(r'\s+');

  /// Checks a typed answer for the front/target term (e.g. German noun or verb).
  AnswerCheckResult checkFrontAnswer({
    required String userInput,
    required Item item,
    AnswerCheckConfig config = const AnswerCheckConfig(),
  }) {
    final expectedDisplay = item.displayFront;
    final normInput = _normalize(
      userInput,
      umlautFallback: config.allowUmlautFallback,
    );
    if (normInput.isEmpty) {
      return AnswerCheckResult(
        correct: false,
        almost: false,
        expected: expectedDisplay,
        feedback: 'Expected: $expectedDisplay',
      );
    }

    final normFront = _normalize(
      item.front,
      umlautFallback: config.allowUmlautFallback,
    );
    final article = item.article?.trim();
    final hasArticle = article != null && article.isNotEmpty;

    if (!hasArticle) {
      if (normInput == normFront) {
        return AnswerCheckResult(
          correct: true,
          almost: false,
          expected: expectedDisplay,
          feedback: 'Correct!',
        );
      }
      return AnswerCheckResult(
        correct: false,
        almost: false,
        expected: expectedDisplay,
        feedback: 'Expected: $expectedDisplay',
      );
    }

    final normArticle = _normalize(
      article,
      umlautFallback: config.allowUmlautFallback,
    );
    final normFull = '$normArticle $normFront';

    if (normInput == normFull) {
      return AnswerCheckResult(
        correct: true,
        almost: false,
        expected: expectedDisplay,
        feedback: 'Correct!',
      );
    }

    // Check if user omitted the article.
    if (normInput == normFront) {
      if (!config.requireArticleForNouns) {
        return AnswerCheckResult(
          correct: true,
          almost: false,
          expected: expectedDisplay,
          feedback: 'Correct!',
        );
      }
      return AnswerCheckResult(
        correct: false,
        almost: true,
        expected: expectedDisplay,
        feedback: "Almost! Include the article: '$expectedDisplay'.",
      );
    }

    // Check if user typed a different leading word (wrong article) + right noun.
    final parts = normInput.split(' ');
    if (parts.length >= 2) {
      final typedRest = parts.sublist(1).join(' ');
      if (typedRest == normFront) {
        return AnswerCheckResult(
          correct: false,
          almost: true,
          expected: expectedDisplay,
          feedback: "Almost! The article is '$article' ($expectedDisplay).",
        );
      }
    }

    return AnswerCheckResult(
      correct: false,
      almost: false,
      expected: expectedDisplay,
      feedback: 'Expected: $expectedDisplay',
    );
  }

  /// Checks a typed plural answer (accepts with or without a leading plural article like `die`).
  AnswerCheckResult checkPluralAnswer({
    required String userInput,
    required Item item,
    AnswerCheckConfig config = const AnswerCheckConfig(),
  }) {
    final expectedPlural = (item.plural ?? '').trim();
    final normInput = _normalize(
      userInput,
      umlautFallback: config.allowUmlautFallback,
    );
    final normExpected = _normalize(
      expectedPlural,
      umlautFallback: config.allowUmlautFallback,
    );

    if (normInput.isNotEmpty &&
        (normInput == normExpected ||
            _stripLeadingDie(normInput) == _stripLeadingDie(normExpected))) {
      return AnswerCheckResult(
        correct: true,
        almost: false,
        expected: expectedPlural,
        feedback: 'Correct!',
      );
    }
    return AnswerCheckResult(
      correct: false,
      almost: false,
      expected: expectedPlural,
      feedback: 'Expected: $expectedPlural',
    );
  }

  /// Checks a typed back/meaning answer where multiple meanings may be
  /// separated by `/` or `,` (e.g. `"Happiness / Luck"`).
  AnswerCheckResult checkMeaningAnswer({
    required String userInput,
    required String expectedBack,
    AnswerCheckConfig config = const AnswerCheckConfig(),
  }) {
    final normInput = _normalize(
      userInput,
      umlautFallback: config.allowUmlautFallback,
    );
    final normFull = _normalize(
      expectedBack,
      umlautFallback: config.allowUmlautFallback,
    );

    if (normInput.isEmpty) {
      return AnswerCheckResult(
        correct: false,
        almost: false,
        expected: expectedBack,
        feedback: 'Expected: $expectedBack',
      );
    }

    if (normInput == normFull) {
      return AnswerCheckResult(
        correct: true,
        almost: false,
        expected: expectedBack,
        feedback: 'Correct!',
      );
    }

    final variants = expectedBack
        .split(RegExp(r'[/,]'))
        .map((v) => _normalize(v, umlautFallback: config.allowUmlautFallback))
        .where((v) => v.isNotEmpty);

    if (variants.contains(normInput)) {
      return AnswerCheckResult(
        correct: true,
        almost: false,
        expected: expectedBack,
        feedback: 'Correct!',
      );
    }

    return AnswerCheckResult(
      correct: false,
      almost: false,
      expected: expectedBack,
      feedback: 'Expected: $expectedBack',
    );
  }

  String _stripLeadingDie(String s) {
    if (s.startsWith('die ')) {
      return s.substring(4).trim();
    }
    return s;
  }

  String _normalize(String raw, {required bool umlautFallback}) {
    var text = raw.trim().toLowerCase();
    text = text.replaceAll(_trailingPunctuation, '').trim();
    text = text.replaceAll(_multiSpace, ' ');
    if (umlautFallback) {
      text = text
          .replaceAll('ä', 'ae')
          .replaceAll('ö', 'oe')
          .replaceAll('ü', 'ue')
          .replaceAll('ß', 'ss');
    }
    return text;
  }
}
