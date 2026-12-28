// Pure-Dart domain models for the offline German A1 Grammar Guide.

class GrammarTable {
  const GrammarTable({
    this.caption,
    required this.headers,
    required this.rows,
  });

  final String? caption;
  final List<String> headers;
  final List<List<String>> rows;

  factory GrammarTable.fromJson(Map<String, dynamic> json) {
    return GrammarTable(
      caption: json['caption'] as String?,
      headers: (json['headers'] as List<dynamic>).cast<String>(),
      rows: (json['rows'] as List<dynamic>)
          .map((r) => (r as List<dynamic>).cast<String>())
          .toList(),
    );
  }
}

class GrammarExample {
  const GrammarExample({
    required this.german,
    required this.english,
    this.pronunciation,
    this.pronunciationLocal,
    this.note,
  });

  final String german;
  final String english;
  final String? pronunciation;
  final String? pronunciationLocal;
  final String? note;

  factory GrammarExample.fromJson(Map<String, dynamic> json) {
    return GrammarExample(
      german: json['german'] as String,
      english: json['english'] as String,
      pronunciation: json['pronunciation'] as String?,
      pronunciationLocal: json['pronunciationLocal'] as String?,
      note: json['note'] as String?,
    );
  }
}

class GrammarSection {
  const GrammarSection({
    required this.heading,
    this.explanation,
    this.bullets = const [],
    this.tables = const [],
    this.examples = const [],
    this.tip,
  });

  final String heading;
  final String? explanation;
  final List<String> bullets;
  final List<GrammarTable> tables;
  final List<GrammarExample> examples;
  final String? tip;

  factory GrammarSection.fromJson(Map<String, dynamic> json) {
    return GrammarSection(
      heading: json['heading'] as String,
      explanation: json['explanation'] as String?,
      bullets: (json['bullets'] as List<dynamic>? ?? const []).cast<String>(),
      tables: (json['tables'] as List<dynamic>? ?? const [])
          .map((t) => GrammarTable.fromJson(t as Map<String, dynamic>))
          .toList(),
      examples: (json['examples'] as List<dynamic>? ?? const [])
          .map((e) => GrammarExample.fromJson(e as Map<String, dynamic>))
          .toList(),
      tip: json['tip'] as String?,
    );
  }
}

class GrammarQuizQuestion {
  const GrammarQuizQuestion({
    required this.prompt,
    required this.options,
    required this.correctIndex,
    required this.explanation,
  });

  final String prompt;
  final List<String> options;
  final int correctIndex;
  final String explanation;

  String get correctAnswer => options[correctIndex];

  factory GrammarQuizQuestion.fromJson(Map<String, dynamic> json) {
    return GrammarQuizQuestion(
      prompt: json['prompt'] as String,
      options: (json['options'] as List<dynamic>).cast<String>(),
      correctIndex: json['correctIndex'] as int,
      explanation: json['explanation'] as String,
    );
  }
}

class GrammarChapter {
  const GrammarChapter({
    required this.id,
    this.level = 'A1',
    required this.number,
    required this.title,
    required this.subtitle,
    required this.summary,
    required this.pages,
    required this.sections,
    required this.quiz,
  });

  final String id;
  final String level;
  final int number;
  final String title;
  final String subtitle;
  final String summary;
  final String pages;
  final List<GrammarSection> sections;
  final List<GrammarQuizQuestion> quiz;

  factory GrammarChapter.fromJson(Map<String, dynamic> json) {
    return GrammarChapter(
      id: json['id'] as String,
      level: json['level'] as String? ?? 'A1',
      number: json['number'] as int,
      title: json['title'] as String,
      subtitle: json['subtitle'] as String,
      summary: json['summary'] as String,
      pages: json['pages'] as String,
      sections: (json['sections'] as List<dynamic>)
          .map((s) => GrammarSection.fromJson(s as Map<String, dynamic>))
          .toList(),
      quiz: (json['quiz'] as List<dynamic>? ?? const [])
          .map((q) => GrammarQuizQuestion.fromJson(q as Map<String, dynamic>))
          .toList(),
    );
  }
}
