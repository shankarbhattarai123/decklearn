class Topic {
  const Topic({
    required this.id,
    required this.deckId,
    required this.orderIndex,
    required this.title,
    this.subtitle,
    this.sourceLabel,
    this.firstPage,
    this.lastPage,
    this.notes,
  });

  final int id;
  final int deckId;
  final int orderIndex;
  final String title;
  final String? subtitle;
  final String? sourceLabel;
  final int? firstPage;
  final int? lastPage;
  final String? notes;
}
