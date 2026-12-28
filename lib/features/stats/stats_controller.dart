import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../domain/stats/stats_calculator.dart';

enum StatsDeckScope { thisDeck, allDecks }

class StatsFilter {
  const StatsFilter({
    this.scope = StatsDeckScope.thisDeck,
    this.range = StatsRange.allTime,
  });

  final StatsDeckScope scope;
  final StatsRange range;

  StatsFilter copyWith({StatsDeckScope? scope, StatsRange? range}) {
    return StatsFilter(
      scope: scope ?? this.scope,
      range: range ?? this.range,
    );
  }
}

class StatsFilterNotifier extends Notifier<StatsFilter> {
  @override
  StatsFilter build() => const StatsFilter();

  void setScope(StatsDeckScope scope) => state = state.copyWith(scope: scope);

  void setRange(StatsRange range) => state = state.copyWith(range: range);
}

final statsFilterProvider =
    NotifierProvider<StatsFilterNotifier, StatsFilter>(StatsFilterNotifier.new);

final statsSnapshotProvider = FutureProvider<StatsSnapshot?>((ref) async {
  final filter = ref.watch(statsFilterProvider);
  final deckRepo = ref.watch(deckRepositoryProvider);
  final cardRepo = ref.watch(cardRepositoryProvider);
  final statsRepo = ref.watch(statsRepositoryProvider);
  final calculator = ref.watch(statsCalculatorProvider);
  final now = ref.watch(clockProvider)();
  final selectedDeckId = ref.watch(selectedDeckIdProvider);

  final decks = await deckRepo.getAllDecks();
  if (decks.isEmpty) return null;

  if (filter.scope == StatsDeckScope.allDecks) {
    final topics = await deckRepo.getAllTopics();
    final items = await deckRepo.getAllItems();
    final states = await cardRepo.getAllCardStates();
    final logs = await cardRepo.getAllReviewLogs();
    final sessions = await statsRepo.getAllQuizSessions();
    return calculator.compute(
      topics: topics,
      items: items,
      cardStates: states,
      reviewLogs: logs,
      quizSessions: sessions,
      now: now,
      range: filter.range,
    );
  }

  final deck = selectedDeckId == null
      ? decks.first
      : decks.firstWhere(
          (d) => d.id == selectedDeckId,
          orElse: () => decks.first,
        );
  final topics = await deckRepo.getTopicsForDeck(deck.id);
  final items = await deckRepo.getItemsForDeck(deck.id);
  final states = await cardRepo.getCardStatesForDeck(deck.id);
  final logs = await cardRepo.getReviewLogsForDeck(deck.id);
  final sessions = await statsRepo.getQuizSessionsForDeck(deck.id);

  return calculator.compute(
    topics: topics,
    items: items,
    cardStates: states,
    reviewLogs: logs,
    quizSessions: sessions,
    now: now,
    range: filter.range,
  );
});
