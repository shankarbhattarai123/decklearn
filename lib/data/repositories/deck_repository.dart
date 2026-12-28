import 'dart:convert';

import 'package:drift/drift.dart';

import '../../core/clock.dart';
import '../../domain/models/models.dart';
import '../db/app_database.dart';

/// Input payload for creating a full deck inside a single transaction.
class NewDeckInput {
  const NewDeckInput({
    required this.name,
    required this.sourceFileName,
    required this.sourcePageCount,
    required this.schema,
    this.targetDays = 30,
    this.dailyNewLimit = 20,
    required this.topics,
  });

  final String name;
  final String sourceFileName;
  final int sourcePageCount;
  final DeckSchema schema;
  final int targetDays;
  final int dailyNewLimit;
  final List<NewTopicInput> topics;
}

class NewTopicInput {
  const NewTopicInput({
    required this.orderIndex,
    required this.title,
    this.subtitle,
    this.sourceLabel,
    this.firstPage,
    this.lastPage,
    this.notes,
    required this.sections,
  });

  final int orderIndex;
  final String title;
  final String? subtitle;
  final String? sourceLabel;
  final int? firstPage;
  final int? lastPage;
  final String? notes;
  final List<NewSectionInput> sections;
}

class NewSectionInput {
  const NewSectionInput({
    required this.orderIndex,
    required this.title,
    required this.items,
  });

  final int orderIndex;
  final String title;
  final List<NewItemInput> items;
}

class NewItemInput {
  const NewItemInput({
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

  final int orderIndex;
  final String front;
  final String? article;
  final String? plural;
  final String? pronunciation;
  final String? pronunciationLocal;
  final String back;
  final Map<String, Object?> extra;
  final int? sourcePage;
  final double confidence;
  final bool needsReview;
}

class SectionWithItems {
  const SectionWithItems({required this.section, required this.items});

  final Section section;
  final List<ItemWithState> items;
}

class ItemWithState {
  const ItemWithState({required this.item, required this.cardState});

  final Item item;
  final CardState cardState;
}

class TopicSummary {
  const TopicSummary({
    required this.topic,
    required this.totalItems,
    required this.newCount,
    required this.learningCount,
    required this.matureCount,
  });

  final Topic topic;
  final int totalItems;
  final int newCount;
  final int learningCount;
  final int matureCount;

  int get learnedCount => learningCount + matureCount;
}

class DeckRepository {
  DeckRepository(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  Future<List<Deck>> getAllDecks() async {
    final rows = await _db.deckDao.getAllDecks();
    return rows.map(_mapDeck).toList();
  }

  Stream<List<Deck>> watchAllDecks() {
    return _db.deckDao.watchAllDecks().map((rows) => rows.map(_mapDeck).toList());
  }

  Future<Deck?> getDeckById(int deckId) async {
    final row = await _db.deckDao.getDeckById(deckId);
    return row == null ? null : _mapDeck(row);
  }

  /// Creates a deck along with all its topics, sections, items, and initial
  /// `card_state` rows in a single atomic transaction.
  Future<Deck> createDeck(NewDeckInput input) {
    return _db.transaction(() async {
      final now = _clock();
      final deckId = await _db.deckDao.insertDeck(
        DecksCompanion.insert(
          name: input.name,
          sourceFileName: input.sourceFileName,
          sourcePageCount: input.sourcePageCount,
          createdAt: now,
          schemaJson: input.schema.toJsonString(),
          targetDays: Value(input.targetDays),
          dailyNewLimit: Value(input.dailyNewLimit),
        ),
      );

      final cardStateEntries = <CardStatesCompanion>[];

      for (final topicInput in input.topics) {
        final topicId = await _db.deckDao.insertTopic(
          TopicsCompanion.insert(
            deckId: deckId,
            orderIndex: topicInput.orderIndex,
            title: topicInput.title,
            subtitle: Value(topicInput.subtitle),
            sourceLabel: Value(topicInput.sourceLabel),
            firstPage: Value(topicInput.firstPage),
            lastPage: Value(topicInput.lastPage),
            notes: Value(topicInput.notes),
          ),
        );

        for (final sectionInput in topicInput.sections) {
          final sectionId = await _db.deckDao.insertSection(
            SectionsCompanion.insert(
              topicId: topicId,
              orderIndex: sectionInput.orderIndex,
              title: sectionInput.title,
            ),
          );

          for (final itemInput in sectionInput.items) {
            final itemId = await _db.deckDao.insertItem(
              ItemsCompanion.insert(
                deckId: deckId,
                topicId: topicId,
                sectionId: sectionId,
                orderIndex: itemInput.orderIndex,
                front: itemInput.front,
                article: Value(itemInput.article),
                plural: Value(itemInput.plural),
                pronunciation: Value(itemInput.pronunciation),
                pronunciationLocal: Value(itemInput.pronunciationLocal),
                back: itemInput.back,
                extraJson: Value(jsonEncode(itemInput.extra)),
                sourcePage: Value(itemInput.sourcePage),
                confidence: Value(itemInput.confidence),
                needsReview: Value(itemInput.needsReview),
              ),
            );
            cardStateEntries.add(
              CardStatesCompanion.insert(itemId: Value(itemId)),
            );
          }
        }
      }

      if (cardStateEntries.isNotEmpty) {
        await _db.deckDao.insertCardStatesBatch(cardStateEntries);
      }

      final created = await _db.deckDao.getDeckById(deckId);
      return _mapDeck(created!);
    });
  }

  Future<void> deleteDeck(int deckId) async {
    await _db.deckDao.deleteDeck(deckId);
  }

  Future<List<Topic>> getTopicsForDeck(int deckId) async {
    final rows = await _db.deckDao.getTopicsForDeck(deckId);
    return rows.map(_mapTopic).toList();
  }

  Future<List<Topic>> getAllTopics() async {
    final rows = await _db.deckDao.getAllTopics();
    return rows.map(_mapTopic).toList();
  }

  Future<Topic?> getTopicById(int topicId) async {
    final row = await _db.deckDao.getTopicById(topicId);
    return row == null ? null : _mapTopic(row);
  }

  Future<List<TopicSummary>> getTopicSummariesForDeck(int deckId) async {
    final topicRows = await _db.deckDao.getTopicsForDeck(deckId);
    final itemRows = await _db.deckDao.getItemsForDeck(deckId);
    final stateRows = await _db.cardDao.getCardStatesForDeck(deckId);

    final stateByItemId = {for (final s in stateRows) s.itemId: s};
    final itemsByTopicId = <int, List<ItemRow>>{};
    for (final item in itemRows) {
      itemsByTopicId.putIfAbsent(item.topicId, () => []).add(item);
    }

    return topicRows.map((t) {
      final topicItems = itemsByTopicId[t.id] ?? const [];
      var newCount = 0;
      var learningCount = 0;
      var matureCount = 0;
      for (final item in topicItems) {
        final state = stateByItemId[item.id];
        final status = state == null
            ? CardStatus.newCard
            : CardStatus.fromWireValue(state.status);
        switch (status) {
          case CardStatus.newCard:
            newCount++;
          case CardStatus.learning:
            learningCount++;
          case CardStatus.mature:
            matureCount++;
          case CardStatus.suspended:
            break;
        }
      }
      return TopicSummary(
        topic: _mapTopic(t),
        totalItems: topicItems.length,
        newCount: newCount,
        learningCount: learningCount,
        matureCount: matureCount,
      );
    }).toList();
  }

  Future<List<Section>> getSectionsForTopic(int topicId) async {
    final rows = await _db.deckDao.getSectionsForTopic(topicId);
    return rows.map(_mapSection).toList();
  }

  Future<List<Item>> getItemsForDeck(int deckId) async {
    final rows = await _db.deckDao.getItemsForDeck(deckId);
    return rows.map(_mapItem).toList();
  }

  Future<List<Item>> getAllItems() async {
    final rows = await _db.deckDao.getAllItems();
    return rows.map(_mapItem).toList();
  }

  Future<List<Item>> getItemsForTopic(int topicId) async {
    final rows = await _db.deckDao.getItemsForTopic(topicId);
    return rows.map(_mapItem).toList();
  }

  Future<List<SectionWithItems>> getSectionsWithItemsForTopic(
    int topicId,
  ) async {
    final sectionRows = await _db.deckDao.getSectionsForTopic(topicId);
    final itemRows = await _db.deckDao.getItemsForTopic(topicId);
    final stateRows = await _db.cardDao.getCardStatesForTopic(topicId);

    final stateByItemId = {
      for (final s in stateRows) s.itemId: _mapCardState(s),
    };
    final itemsBySectionId = <int, List<ItemWithState>>{};
    for (final row in itemRows) {
      final item = _mapItem(row);
      final cardState = stateByItemId[item.id] ?? CardState.initial(item.id);
      itemsBySectionId
          .putIfAbsent(item.sectionId, () => [])
          .add(ItemWithState(item: item, cardState: cardState));
    }

    return sectionRows
        .map(
          (s) => SectionWithItems(
            section: _mapSection(s),
            items: itemsBySectionId[s.id] ?? const [],
          ),
        )
        .toList();
  }

  Deck _mapDeck(DeckRow row) => Deck(
        id: row.id,
        name: row.name,
        sourceFileName: row.sourceFileName,
        sourcePageCount: row.sourcePageCount,
        createdAt: row.createdAt,
        schema: DeckSchema.fromJsonString(row.schemaJson),
        targetDays: row.targetDays,
        dailyNewLimit: row.dailyNewLimit,
        startedAt: row.startedAt,
      );

  Topic _mapTopic(TopicRow row) => Topic(
        id: row.id,
        deckId: row.deckId,
        orderIndex: row.orderIndex,
        title: row.title,
        subtitle: row.subtitle,
        sourceLabel: row.sourceLabel,
        firstPage: row.firstPage,
        lastPage: row.lastPage,
        notes: row.notes,
      );

  Section _mapSection(SectionRow row) => Section(
        id: row.id,
        topicId: row.topicId,
        orderIndex: row.orderIndex,
        title: row.title,
      );

  Item _mapItem(ItemRow row) {
    final decodedExtra = jsonDecode(row.extraJson);
    final extraMap = decodedExtra is Map<String, dynamic>
        ? decodedExtra.cast<String, Object?>()
        : const <String, Object?>{};
    return Item(
      id: row.id,
      deckId: row.deckId,
      topicId: row.topicId,
      sectionId: row.sectionId,
      orderIndex: row.orderIndex,
      front: row.front,
      article: row.article,
      plural: row.plural,
      pronunciation: row.pronunciation,
      pronunciationLocal: row.pronunciationLocal,
      back: row.back,
      extra: extraMap,
      sourcePage: row.sourcePage,
      confidence: row.confidence,
      needsReview: row.needsReview,
    );
  }

  CardState _mapCardState(CardStateRow row) => CardState(
        itemId: row.itemId,
        status: CardStatus.fromWireValue(row.status),
        ease: row.ease,
        intervalDays: row.intervalDays,
        repetitions: row.repetitions,
        lapses: row.lapses,
        dueAt: row.dueAt,
        lastReviewedAt: row.lastReviewedAt,
        introducedOnDay: row.introducedOnDay,
      );
}
