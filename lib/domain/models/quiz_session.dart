class QuizSession {
  const QuizSession({
    required this.id,
    required this.deckId,
    required this.type,
    required this.startedAt,
    required this.finishedAt,
    required this.totalQuestions,
    required this.correctAnswers,
    this.topicId,
  });

  final int id;
  final int deckId;
  final String type;
  final DateTime startedAt;
  final DateTime finishedAt;
  final int totalQuestions;
  final int correctAnswers;
  final int? topicId;
}
