enum StudyPlanDayKind {
  learn('learn'),
  review('review'),
  finalReview('finalReview'),
  test('test');

  const StudyPlanDayKind(this.wireValue);

  final String wireValue;

  static StudyPlanDayKind fromWireValue(String value) {
    return StudyPlanDayKind.values.firstWhere(
      (k) => k.wireValue == value,
      orElse: () => StudyPlanDayKind.learn,
    );
  }
}

class StudyPlanDay {
  const StudyPlanDay({
    required this.id,
    required this.deckId,
    required this.dayNumber,
    required this.kind,
    required this.title,
    required this.topicIds,
    required this.itemIds,
    this.completedAt,
    this.recallPercent,
  });

  final int id;
  final int deckId;
  final int dayNumber;
  final StudyPlanDayKind kind;
  final String title;
  final List<int> topicIds;
  final List<int> itemIds;
  final DateTime? completedAt;
  final double? recallPercent;
}
