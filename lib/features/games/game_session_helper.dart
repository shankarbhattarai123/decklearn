import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../domain/models/models.dart';
import '../stats/stats_controller.dart';

class GamePoolData {
  const GamePoolData({
    required this.deck,
    required this.poolItems,
    required this.allDeckItems,
    required this.topicTitle,
  });

  final Deck deck;
  final List<Item> poolItems;
  final List<Item> allDeckItems;
  final String? topicTitle;
}

/// Loads deck items (optionally scoped to [topicId]) for any mini-game.
Future<GamePoolData?> loadGamePool(WidgetRef ref, int? topicId) async {
  final deckRepo = ref.read(deckRepositoryProvider);
  final selectedId = ref.read(selectedDeckIdProvider) ??
      ref.read(appSettingsProvider).value?.selectedDeckId ??
      (await ref.read(settingsRepositoryProvider).getSettings()).selectedDeckId;
  final decks = await deckRepo.getAllDecks();
  if (decks.isEmpty) return null;

  final deck = selectedId == null
      ? decks.first
      : decks.firstWhere((d) => d.id == selectedId, orElse: () => decks.first);
  final allItems = await deckRepo.getItemsForDeck(deck.id);

  if (topicId == null) {
    return GamePoolData(
      deck: deck,
      poolItems: allItems,
      allDeckItems: allItems,
      topicTitle: null,
    );
  }

  final topic = await deckRepo.getTopicById(topicId);
  final topicItems = await deckRepo.getItemsForTopic(topicId);
  return GamePoolData(
    deck: deck,
    poolItems: topicItems.isNotEmpty ? topicItems : allItems,
    allDeckItems: allItems,
    topicTitle: topic?.title,
  );
}

/// Persists a completed mini-game session and refreshes XP / Daily Quests / Stats.
Future<void> recordGameSession({
  required WidgetRef ref,
  required int deckId,
  required String gameType,
  required DateTime startedAt,
  required int totalQuestions,
  required int correctAnswers,
  int? topicId,
}) async {
  final now = ref.read(clockProvider)();
  await ref.read(statsRepositoryProvider).saveQuizSession(
        QuizSession(
          id: 0,
          deckId: deckId,
          type: gameType,
          startedAt: startedAt,
          finishedAt: now,
          totalQuestions: totalQuestions,
          correctAnswers: correctAnswers,
          topicId: topicId,
        ),
      );
  ref.invalidate(gamificationSummaryProvider(deckId));
  ref.invalidate(statsSnapshotProvider);
}
