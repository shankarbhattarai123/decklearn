import 'package:drift/drift.dart';

import 'app_database.dart';
import 'tables.dart';

part 'deck_dao.g.dart';

@DriftAccessor(tables: [Decks, Topics, Sections, Items, CardStates])
class DeckDao extends DatabaseAccessor<AppDatabase> with _$DeckDaoMixin {
  DeckDao(super.db);

  Future<List<DeckRow>> getAllDecks() {
    return (select(decks)..orderBy([(t) => OrderingTerm.asc(t.id)])).get();
  }

  Stream<List<DeckRow>> watchAllDecks() {
    return (select(decks)..orderBy([(t) => OrderingTerm.asc(t.id)])).watch();
  }

  Future<DeckRow?> getDeckById(int deckId) {
    return (select(decks)..where((t) => t.id.equals(deckId))).getSingleOrNull();
  }

  Future<int> insertDeck(DecksCompanion entry) => into(decks).insert(entry);

  Future<int> deleteDeck(int deckId) {
    return (delete(decks)..where((t) => t.id.equals(deckId))).go();
  }

  Future<int> insertTopic(TopicsCompanion entry) => into(topics).insert(entry);

  Future<List<TopicRow>> getTopicsForDeck(int deckId) {
    return (select(topics)
          ..where((t) => t.deckId.equals(deckId))
          ..orderBy([(t) => OrderingTerm.asc(t.orderIndex)]))
        .get();
  }

  Future<List<TopicRow>> getAllTopics() {
    return (select(topics)
          ..orderBy([
            (t) => OrderingTerm.asc(t.deckId),
            (t) => OrderingTerm.asc(t.orderIndex),
          ]))
        .get();
  }

  Stream<List<TopicRow>> watchTopicsForDeck(int deckId) {
    return (select(topics)
          ..where((t) => t.deckId.equals(deckId))
          ..orderBy([(t) => OrderingTerm.asc(t.orderIndex)]))
        .watch();
  }

  Future<TopicRow?> getTopicById(int topicId) {
    return (select(topics)..where((t) => t.id.equals(topicId)))
        .getSingleOrNull();
  }

  Future<int> insertSection(SectionsCompanion entry) =>
      into(sections).insert(entry);

  Future<List<SectionRow>> getSectionsForTopic(int topicId) {
    return (select(sections)
          ..where((t) => t.topicId.equals(topicId))
          ..orderBy([(t) => OrderingTerm.asc(t.orderIndex)]))
        .get();
  }

  Future<int> insertItem(ItemsCompanion entry) => into(items).insert(entry);

  Future<List<ItemRow>> getItemsForDeck(int deckId) {
    return (select(items)
          ..where((t) => t.deckId.equals(deckId))
          ..orderBy([
            (t) => OrderingTerm.asc(t.topicId),
            (t) => OrderingTerm.asc(t.sectionId),
            (t) => OrderingTerm.asc(t.orderIndex),
          ]))
        .get();
  }

  Future<List<ItemRow>> getAllItems() {
    return (select(items)
          ..orderBy([
            (t) => OrderingTerm.asc(t.deckId),
            (t) => OrderingTerm.asc(t.topicId),
            (t) => OrderingTerm.asc(t.sectionId),
            (t) => OrderingTerm.asc(t.orderIndex),
          ]))
        .get();
  }

  Future<List<ItemRow>> getItemsForTopic(int topicId) {
    return (select(items)
          ..where((t) => t.topicId.equals(topicId))
          ..orderBy([
            (t) => OrderingTerm.asc(t.sectionId),
            (t) => OrderingTerm.asc(t.orderIndex),
          ]))
        .get();
  }

  Future<List<ItemRow>> getItemsForSection(int sectionId) {
    return (select(items)
          ..where((t) => t.sectionId.equals(sectionId))
          ..orderBy([(t) => OrderingTerm.asc(t.orderIndex)]))
        .get();
  }

  Future<void> insertCardStatesBatch(List<CardStatesCompanion> entries) {
    return batch((b) {
      b.insertAll(cardStates, entries);
    });
  }
}
