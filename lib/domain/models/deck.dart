import 'dart:convert';

/// Describes which columns a deck provides so UI and quizzes adapt generically.
class DeckSchema {
  const DeckSchema({
    required this.hasArticle,
    required this.hasPlural,
    required this.hasPronunciation,
    required this.hasLocalPronunciation,
    required this.frontLabel,
    required this.backLabel,
    this.ttsLocale,
  });

  final bool hasArticle;
  final bool hasPlural;
  final bool hasPronunciation;
  final bool hasLocalPronunciation;
  final String frontLabel;
  final String backLabel;
  final String? ttsLocale;

  Map<String, Object?> toJson() => {
        'hasArticle': hasArticle,
        'hasPlural': hasPlural,
        'hasPronunciation': hasPronunciation,
        'hasLocalPronunciation': hasLocalPronunciation,
        'frontLabel': frontLabel,
        'backLabel': backLabel,
        'ttsLocale': ttsLocale,
      };

  String toJsonString() => jsonEncode(toJson());

  factory DeckSchema.fromJson(Map<String, dynamic> json) {
    return DeckSchema(
      hasArticle: json['hasArticle'] as bool? ?? false,
      hasPlural: json['hasPlural'] as bool? ?? false,
      hasPronunciation: json['hasPronunciation'] as bool? ?? false,
      hasLocalPronunciation: json['hasLocalPronunciation'] as bool? ?? false,
      frontLabel: json['frontLabel'] as String? ?? 'Front',
      backLabel: json['backLabel'] as String? ?? 'Back',
      ttsLocale: json['ttsLocale'] as String?,
    );
  }

  factory DeckSchema.fromJsonString(String raw) {
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return DeckSchema.fromJson(decoded);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DeckSchema &&
          hasArticle == other.hasArticle &&
          hasPlural == other.hasPlural &&
          hasPronunciation == other.hasPronunciation &&
          hasLocalPronunciation == other.hasLocalPronunciation &&
          frontLabel == other.frontLabel &&
          backLabel == other.backLabel &&
          ttsLocale == other.ttsLocale;

  @override
  int get hashCode => Object.hash(
        hasArticle,
        hasPlural,
        hasPronunciation,
        hasLocalPronunciation,
        frontLabel,
        backLabel,
        ttsLocale,
      );
}

class Deck {
  const Deck({
    required this.id,
    required this.name,
    required this.sourceFileName,
    required this.sourcePageCount,
    required this.createdAt,
    required this.schema,
    required this.targetDays,
    required this.dailyNewLimit,
    this.startedAt,
  });

  final int id;
  final String name;
  final String sourceFileName;
  final int sourcePageCount;
  final DateTime createdAt;
  final DeckSchema schema;
  final int targetDays;
  final int dailyNewLimit;
  final DateTime? startedAt;

  Deck copyWith({
    int? id,
    String? name,
    String? sourceFileName,
    int? sourcePageCount,
    DateTime? createdAt,
    DeckSchema? schema,
    int? targetDays,
    int? dailyNewLimit,
    DateTime? startedAt,
  }) {
    return Deck(
      id: id ?? this.id,
      name: name ?? this.name,
      sourceFileName: sourceFileName ?? this.sourceFileName,
      sourcePageCount: sourcePageCount ?? this.sourcePageCount,
      createdAt: createdAt ?? this.createdAt,
      schema: schema ?? this.schema,
      targetDays: targetDays ?? this.targetDays,
      dailyNewLimit: dailyNewLimit ?? this.dailyNewLimit,
      startedAt: startedAt ?? this.startedAt,
    );
  }
}
