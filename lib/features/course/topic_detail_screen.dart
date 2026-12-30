import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/theme.dart';
import '../../data/repositories/deck_repository.dart';
import '../../domain/models/models.dart';
import '../common/audio_play_button.dart';
import '../common/shimmer_loading.dart';

class TopicDetailScreen extends ConsumerStatefulWidget {
  const TopicDetailScreen({super.key, required this.topicId});

  final int topicId;

  @override
  ConsumerState<TopicDetailScreen> createState() => _TopicDetailScreenState();
}

class _TopicDetailScreenState extends ConsumerState<TopicDetailScreen> {
  String _query = '';
  CardStatus? _statusFilter;
  final Set<int> _hiddenSectionIds = <int>{};
  final Set<int> _revealedItemIds = <int>{};

  void _toggleSectionAnswers(SectionWithItems swi) {
    setState(() {
      final sectionId = swi.section.id;
      if (_hiddenSectionIds.contains(sectionId)) {
        _hiddenSectionIds.remove(sectionId);
      } else {
        _hiddenSectionIds.add(sectionId);
      }
      for (final entry in swi.items) {
        _revealedItemIds.remove(entry.item.id);
      }
    });
  }

  void _toggleItemReveal(int itemId) {
    setState(() {
      if (_revealedItemIds.contains(itemId)) {
        _revealedItemIds.remove(itemId);
      } else {
        _revealedItemIds.add(itemId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(topicDetailProvider(widget.topicId));
    final settings = ref.watch(appSettingsProvider).value;
    final ttsRate = settings?.ttsRate ?? 1.0;

    return detailAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Topic')),
        body: const TopicDetailShimmer(),
      ),
      error: (err, _) => Scaffold(
        appBar: AppBar(title: const Text('Topic')),
        body: Center(child: Text('Error loading topic: $err')),
      ),
      data: (detail) {
        if (detail == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Topic')),
            body: const Center(child: Text('Topic not found.')),
          );
        }

        final normalizedQuery = _query.trim().toLowerCase();
        final filteredSections = <SectionWithItems>[];
        for (final swi in detail.sections) {
          final matching = swi.items.where((entry) {
            if (_statusFilter != null &&
                entry.cardState.status != _statusFilter) {
              return false;
            }
            if (normalizedQuery.isEmpty) return true;
            final item = entry.item;
            return item.displayFront.toLowerCase().contains(normalizedQuery) ||
                item.back.toLowerCase().contains(normalizedQuery) ||
                (item.pronunciation?.toLowerCase().contains(normalizedQuery) ??
                    false);
          }).toList();
          if (matching.isNotEmpty) {
            filteredSections.add(
              SectionWithItems(section: swi.section, items: matching),
            );
          }
        }

        final flatRows = <Object>[];
        for (final swi in filteredSections) {
          flatRows.add(swi);
          for (final entry in swi.items) {
            flatRows.add((swi.section.id, entry));
          }
        }

        return Scaffold(
          appBar: AppBar(
            title: Text(detail.topic.title),
            actions: [
              IconButton(
                tooltip: 'Quiz this topic',
                icon: const Icon(Icons.quiz_outlined),
                onPressed: () =>
                    context.push(AppRoutes.topicQuiz(detail.topic.id)),
              ),
            ],
          ),
          body: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (detail.topic.subtitle != null &&
                          detail.topic.subtitle!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            detail.topic.subtitle!,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                          ),
                        ),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final stacked = constraints.maxWidth < 330;
                          final quizBtn = FilledButton.icon(
                            onPressed: () => context
                                .push(AppRoutes.topicQuiz(detail.topic.id)),
                            icon: const Icon(Icons.quiz_outlined),
                            label: const Text(
                              'Topic Quiz',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                          final gamesBtn = FilledButton.tonalIcon(
                            onPressed: () => context
                                .push(AppRoutes.topicGames(detail.topic.id)),
                            icon: const Icon(Icons.sports_esports_rounded),
                            label: const Text(
                              'Play Games',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                          if (stacked) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                quizBtn,
                                const SizedBox(height: 8),
                                gamesBtn,
                              ],
                            );
                          }
                          return Row(
                            children: [
                              Expanded(child: quizBtn),
                              const SizedBox(width: 10),
                              Expanded(child: gamesBtn),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.search),
                          hintText: 'Search words or meanings...',
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (value) => setState(() => _query = value),
                      ),
                      const SizedBox(height: 12),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _FilterChip(
                              label: 'All',
                              selected: _statusFilter == null,
                              onSelected: () =>
                                  setState(() => _statusFilter = null),
                            ),
                            const SizedBox(width: 8),
                            _FilterChip(
                              label: 'New',
                              selected: _statusFilter == CardStatus.newCard,
                              onSelected: () => setState(
                                () => _statusFilter = CardStatus.newCard,
                              ),
                            ),
                            const SizedBox(width: 8),
                            _FilterChip(
                              label: 'Learning',
                              selected: _statusFilter == CardStatus.learning,
                              onSelected: () => setState(
                                () => _statusFilter = CardStatus.learning,
                              ),
                            ),
                            const SizedBox(width: 8),
                            _FilterChip(
                              label: 'Mature',
                              selected: _statusFilter == CardStatus.mature,
                              onSelected: () => setState(
                                () => _statusFilter = CardStatus.mature,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (detail.topic.notes != null &&
                          detail.topic.notes!.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Card(
                          color: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest,
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Text(detail.topic.notes!),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
              if (flatRows.isEmpty)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(child: Text('No matching items.')),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  sliver: SliverList.builder(
                    itemCount: flatRows.length,
                    itemBuilder: (context, index) {
                      final row = flatRows[index];
                      if (row is SectionWithItems) {
                        final isHidden =
                            _hiddenSectionIds.contains(row.section.id);
                        return Padding(
                          padding: EdgeInsets.only(
                            top: index == 0 ? 4 : 14,
                            bottom: 8,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  row.section.title,
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                              ),
                              const SizedBox(width: 8),
                              TextButton.icon(
                                onPressed: () => _toggleSectionAnswers(row),
                                style: TextButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  backgroundColor: isHidden
                                      ? Theme.of(context).colorScheme.primary
                                      : Theme.of(context)
                                          .colorScheme
                                          .surfaceContainerHighest,
                                  foregroundColor: isHidden
                                      ? Theme.of(context).colorScheme.onPrimary
                                      : Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                ),
                                icon: Icon(
                                  isHidden
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  size: 16,
                                ),
                                label: Text(
                                  isHidden ? 'Show answers' : 'Hide answers',
                                ),
                              ),
                            ],
                          ),
                        );
                      }
                      final (sectionId, entry) =
                          row as (int, ItemWithState);
                      final sectionHidden =
                          _hiddenSectionIds.contains(sectionId);
                      final answerHidden = sectionHidden &&
                          !_revealedItemIds.contains(entry.item.id);
                      return _ItemTile(
                        entry: entry,
                        schema: detail.schema,
                        ttsRate: ttsRate,
                        answerHidden: answerHidden,
                        isPeeked: sectionHidden && !answerHidden,
                        onTap: () {
                          if (sectionHidden) {
                            _toggleItemReveal(entry.item.id);
                          } else {
                            _showItemSheet(
                              context,
                              entry.item,
                              entry.cardState,
                              detail.schema,
                              ttsRate,
                            );
                          }
                        },
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  void _showItemSheet(
    BuildContext context,
    Item item,
    CardState cardState,
    DeckSchema schema,
    double ttsRate,
  ) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        final textTheme = Theme.of(context).textTheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (item.article != null && item.article!.isNotEmpty) ...[
                      _ArticleBadge(article: item.article!),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: Text(item.front, style: textTheme.headlineSmall),
                    ),
                    AudioPlayButton(
                      text: item.displayFront,
                      locale: schema.ttsLocale,
                      rate: ttsRate,
                      filledTonal: true,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _DetailRow(label: schema.backLabel, value: item.back),
                if (item.plural != null && item.plural!.isNotEmpty)
                  _DetailRow(label: 'Plural', value: item.plural!),
                if (item.pronunciation != null &&
                    item.pronunciation!.isNotEmpty)
                  _DetailRow(
                    label: 'Pronunciation',
                    value: item.pronunciation!,
                  ),
                _DetailRow(
                  label: 'Status',
                  value: cardState.status.wireValue,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
    );
  }
}

class _ItemTile extends StatelessWidget {
  const _ItemTile({
    required this.entry,
    required this.schema,
    required this.ttsRate,
    required this.onTap,
    this.answerHidden = false,
    this.isPeeked = false,
  });

  final ItemWithState entry;
  final DeckSchema schema;
  final double ttsRate;
  final VoidCallback onTap;
  final bool answerHidden;
  final bool isPeeked;

  Widget _buildAnswerWidget(
    BuildContext context, {
    required TextAlign textAlign,
  }) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    if (answerHidden) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: colorScheme.outlineVariant,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.visibility_outlined,
              size: 13,
              color: colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 4),
            Text(
              'Show answer',
              style: textTheme.labelSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }
    return Text(
      entry.item.back,
      textAlign: textAlign,
      style: textTheme.bodyMedium?.copyWith(
        color: isPeeked ? colorScheme.primary : colorScheme.onSurfaceVariant,
        height: 1.35,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = entry.item;
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final isLongEntry = item.front.length > 22 ||
        item.back.length > 24 ||
        (item.front.contains(' ') && item.front.length > 16);

    final hasMeta = (item.plural != null && item.plural!.isNotEmpty) ||
        (item.pronunciation != null && item.pronunciation!.isNotEmpty);

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.fromLTRB(14, isLongEntry ? 12 : 10, 4, 12),
          child: Row(
            crossAxisAlignment: isLongEntry
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isLongEntry) ...[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (item.article != null &&
                              item.article!.isNotEmpty) ...[
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: _ArticleBadge(article: item.article!),
                            ),
                            const SizedBox(width: 8),
                          ],
                          Expanded(
                            child: Text(
                              item.front,
                              style: textTheme.titleMedium?.copyWith(
                                height: 1.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      _buildAnswerWidget(
                        context,
                        textAlign: TextAlign.start,
                      ),
                    ] else
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          if (item.article != null &&
                              item.article!.isNotEmpty) ...[
                            _ArticleBadge(article: item.article!),
                            const SizedBox(width: 8),
                          ],
                          Expanded(
                            child: Text(
                              item.front,
                              style: textTheme.titleMedium,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Flexible(
                            child: _buildAnswerWidget(
                              context,
                              textAlign: TextAlign.end,
                            ),
                          ),
                        ],
                      ),
                    if (hasMeta) ...[
                      SizedBox(height: isLongEntry ? 8 : 6),
                      if (isLongEntry)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (item.plural != null && item.plural!.isNotEmpty)
                              Text(
                                'pl. ${item.plural}',
                                style: textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            if (item.pronunciation != null &&
                                item.pronunciation!.isNotEmpty)
                              Text(
                                item.pronunciation!,
                                style: textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                  height: 1.35,
                                ),
                              ),
                          ],
                        )
                      else
                        Wrap(
                          spacing: 12,
                          runSpacing: 4,
                          children: [
                            if (item.plural != null && item.plural!.isNotEmpty)
                              Text(
                                'pl. ${item.plural}',
                                style: textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            if (item.pronunciation != null &&
                                item.pronunciation!.isNotEmpty)
                              Text(
                                item.pronunciation!,
                                style: textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                    ],
                  ],
                ),
              ),
              AudioPlayButton(
                text: item.displayFront,
                locale: schema.ttsLocale,
                rate: ttsRate,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ArticleBadge extends StatelessWidget {
  const _ArticleBadge({required this.article});

  final String article;

  @override
  Widget build(BuildContext context) {
    final articleColors = Theme.of(context).extension<DeckArticleColors>() ??
        DeckArticleColors.light;
    final lower = article.toLowerCase();
    final Color color = switch (lower) {
      'der' => articleColors.masculine,
      'die' => articleColors.feminine,
      'das' => articleColors.neuter,
      _ => Theme.of(context).colorScheme.primary,
    };

    return Semantics(
      label: 'Article $article',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: color.withValues(alpha: 0.5)),
        ),
        child: Text(
          article,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
