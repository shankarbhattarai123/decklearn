enum CardStatus {
  newCard('new'),
  learning('learning'),
  mature('mature'),
  suspended('suspended');

  const CardStatus(this.wireValue);

  final String wireValue;

  static CardStatus fromWireValue(String value) {
    return CardStatus.values.firstWhere(
      (s) => s.wireValue == value,
      orElse: () => CardStatus.newCard,
    );
  }
}

class CardState {
  const CardState({
    required this.itemId,
    required this.status,
    required this.ease,
    required this.intervalDays,
    required this.repetitions,
    required this.lapses,
    this.dueAt,
    this.lastReviewedAt,
    this.introducedOnDay,
  });

  factory CardState.initial(int itemId) => CardState(
        itemId: itemId,
        status: CardStatus.newCard,
        ease: 2.5,
        intervalDays: 0,
        repetitions: 0,
        lapses: 0,
      );

  final int itemId;
  final CardStatus status;
  final double ease;
  final int intervalDays;
  final int repetitions;
  final int lapses;
  final DateTime? dueAt;
  final DateTime? lastReviewedAt;
  final int? introducedOnDay;

  CardState copyWith({
    CardStatus? status,
    double? ease,
    int? intervalDays,
    int? repetitions,
    int? lapses,
    DateTime? dueAt,
    bool clearDueAt = false,
    DateTime? lastReviewedAt,
    int? introducedOnDay,
  }) {
    return CardState(
      itemId: itemId,
      status: status ?? this.status,
      ease: ease ?? this.ease,
      intervalDays: intervalDays ?? this.intervalDays,
      repetitions: repetitions ?? this.repetitions,
      lapses: lapses ?? this.lapses,
      dueAt: clearDueAt ? null : (dueAt ?? this.dueAt),
      lastReviewedAt: lastReviewedAt ?? this.lastReviewedAt,
      introducedOnDay: introducedOnDay ?? this.introducedOnDay,
    );
  }
}
