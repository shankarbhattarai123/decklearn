class DailyStats {
  const DailyStats({
    required this.date,
    required this.deckId,
    required this.newLearned,
    required this.reviewsDone,
    required this.quizzesTaken,
    required this.mcqAnswered,
    required this.correct,
    required this.minutesStudied,
  });

  /// Formatted as `yyyy-MM-dd`.
  final String date;
  final int deckId;
  final int newLearned;
  final int reviewsDone;
  final int quizzesTaken;
  final int mcqAnswered;
  final int correct;
  final int minutesStudied;
}
