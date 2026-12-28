import 'package:drift/drift.dart';

import 'app_database.dart';
import 'tables.dart';

part 'card_dao.g.dart';

@DriftAccessor(tables: [CardStates, Items, ReviewLogs])
class CardDao extends DatabaseAccessor<AppDatabase> with _$CardDaoMixin {
  CardDao(super.db);

  Future<CardStateRow?> getCardState(int itemId) {
    return (select(cardStates)..where((t) => t.itemId.equals(itemId)))
        .getSingleOrNull();
  }

  Future<List<CardStateRow>> getCardStatesForDeck(int deckId) async {
    final query = select(cardStates).join([
      innerJoin(items, items.id.equalsExp(cardStates.itemId)),
    ])
      ..where(items.deckId.equals(deckId));
    final rows = await query.get();
    return rows.map((r) => r.readTable(cardStates)).toList();
  }

  Future<List<CardStateRow>> getCardStatesForTopic(int topicId) async {
    final query = select(cardStates).join([
      innerJoin(items, items.id.equalsExp(cardStates.itemId)),
    ])
      ..where(items.topicId.equals(topicId));
    final rows = await query.get();
    return rows.map((r) => r.readTable(cardStates)).toList();
  }

  Future<void> upsertCardState(CardStatesCompanion entry) {
    return into(cardStates).insertOnConflictUpdate(entry);
  }

  Future<int> insertReviewLog(ReviewLogsCompanion entry) {
    return into(reviewLogs).insert(entry);
  }

  Future<int> deleteReviewLog(int id) {
    return (delete(reviewLogs)..where((t) => t.id.equals(id))).go();
  }

  Future<List<CardStateRow>> getAllCardStates() => select(cardStates).get();

  Future<List<ReviewLogRow>> getReviewLogsForDeck(int deckId) {
    return (select(reviewLogs)
          ..where((t) => t.deckId.equals(deckId))
          ..orderBy([(t) => OrderingTerm.asc(t.timestamp)]))
        .get();
  }

  Future<List<ReviewLogRow>> getAllReviewLogs() {
    return (select(reviewLogs)..orderBy([(t) => OrderingTerm.asc(t.timestamp)]))
        .get();
  }
}
