enum ReviewMode {
  flashcard('flashcard'),
  mcqForward('mcqForward'),
  mcqReverse('mcqReverse'),
  typing('typing'),
  article('article'),
  plural('plural'),
  mixedTest('mixedTest');

  const ReviewMode(this.wireValue);

  final String wireValue;

  static ReviewMode fromWireValue(String value) {
    return ReviewMode.values.firstWhere(
      (m) => m.wireValue == value,
      orElse: () => ReviewMode.flashcard,
    );
  }
}

class ReviewEvent {
  const ReviewEvent({
    required this.id,
    required this.itemId,
    required this.deckId,
    required this.timestamp,
    required this.mode,
    this.rating,
    required this.wasCorrect,
    required this.timeMs,
    this.quizSessionId,
    required this.intervalBefore,
    required this.intervalAfter,
  });

  final int id;
  final int itemId;
  final int deckId;
  final DateTime timestamp;
  final ReviewMode mode;

  /// Nullable 0–3 for flashcards (`0=again, 1=hard, 2=good, 3=easy`).
  final int? rating;

  final bool wasCorrect;
  final int timeMs;
  final int? quizSessionId;
  final int intervalBefore;
  final int intervalAfter;
}
