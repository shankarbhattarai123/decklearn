class Item {
  const Item({
    required this.id,
    required this.deckId,
    required this.topicId,
    required this.sectionId,
    required this.orderIndex,
    required this.front,
    this.article,
    this.plural,
    this.pronunciation,
    this.pronunciationLocal,
    required this.back,
    this.extra = const {},
    this.sourcePage,
    this.confidence = 1.0,
    this.needsReview = false,
  });

  final int id;
  final int deckId;
  final int topicId;
  final int sectionId;
  final int orderIndex;

  /// Primary term without article (e.g. `Brot`, `Hallo`, `sprechen`).
  final String front;

  /// Optional grammatical article (e.g. `der`, `die`, `das`).
  final String? article;

  /// Optional plural form (e.g. `Brote`, `Äpfel`).
  final String? plural;

  /// Optional Latin-script pronunciation guide.
  final String? pronunciation;

  /// Optional local-script pronunciation guide (e.g. Devanagari / Nepali).
  final String? pronunciationLocal;

  /// Translation / meaning on the back of the card.
  final String back;

  /// Deck-specific extra key/value metadata.
  final Map<String, Object?> extra;

  final int? sourcePage;
  final double confidence;
  final bool needsReview;

  /// Display text combining [article] (when present) and [front].
  String get displayFront =>
      (article != null && article!.isNotEmpty) ? '$article $front' : front;
}
