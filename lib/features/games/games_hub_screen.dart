import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/theme.dart';
import '../../domain/models/models.dart';
import '../common/shimmer_loading.dart';

class GamesHubScreen extends ConsumerStatefulWidget {
  const GamesHubScreen({super.key, this.initialTopicId});

  final int? initialTopicId;

  @override
  ConsumerState<GamesHubScreen> createState() => _GamesHubScreenState();
}

class _GamesHubScreenState extends ConsumerState<GamesHubScreen> {
  int? _selectedTopicId;

  @override
  void initState() {
    super.initState();
    _selectedTopicId = widget.initialTopicId;
  }

  @override
  Widget build(BuildContext context) {
    final activeDeckAsync = ref.watch(activeDeckProvider);
    final brand = Theme.of(context).extension<DeckBrandColors>() ??
        DeckBrandColors.light;
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Play & Practice')),
      body: activeDeckAsync.when(
        loading: () => const CardListShimmer(showHeader: false, cardHeight: 112),
        error: (err, _) => Center(child: Text('Error: $err')),
        data: (deck) {
          if (deck == null) {
            return const Center(child: Text('No deck available.'));
          }

          final topicsAsync = ref.watch(topicSummariesProvider(deck.id));
          final topics = topicsAsync.value?.map((s) => s.topic).toList() ??
              const <Topic>[];
          final effectiveTopicId = _selectedTopicId != null &&
                  topics.any((t) => t.id == _selectedTopicId)
              ? _selectedTopicId
              : null;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Learn German by playing',
                style: textTheme.headlineSmall,
              ),
              const SizedBox(height: 4),
              Text(
                topics.isEmpty
                    ? 'Pick a topic and jump into a 1-minute game.'
                    : 'Pick a topic (or all ${topics.length}) and jump into a 1-minute game.',
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 14),
              if (topics.isNotEmpty)
                DropdownButtonFormField<int?>(
                  initialValue: effectiveTopicId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Topic',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    DropdownMenuItem<int?>(
                      value: null,
                      child: Text('All ${topics.length} topics'),
                    ),
                    for (final t in topics)
                      DropdownMenuItem<int?>(
                        value: t.id,
                        child: Text(t.title, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (val) => setState(() => _selectedTopicId = val),
                ),
              const SizedBox(height: 18),
              _GameCard(
                title: 'Sentence Builder',
                subtitle: 'Tap scrambled German words into the right order',
                badge: 'Unlimited fresh',
                icon: Icons.extension_rounded,
                color: brand.heroPurple,
                onTap: () => context
                    .push(AppRoutes.gameSentenceBuilder(effectiveTopicId)),
              ),
              const SizedBox(height: 12),
              _GameCard(
                title: 'Match Pairs',
                subtitle: 'Connect German & English pairs against the clock',
                badge: 'Combo speed',
                icon: Icons.grid_view_rounded,
                color: brand.tileGreen,
                onTap: () =>
                    context.push(AppRoutes.gameMatchPairs(effectiveTopicId)),
              ),
              const SizedBox(height: 12),
              _GameCard(
                title: 'Article Rush',
                subtitle: '60-second der / die / das gender sprint',
                badge: '60s arcade',
                icon: Icons.bolt_rounded,
                color: brand.tileCoral,
                onTap: () =>
                    context.push(AppRoutes.gameArticleRush(effectiveTopicId)),
              ),
              const SizedBox(height: 12),
              _GameCard(
                title: 'Fill in the Blank',
                subtitle: 'Complete real German sentences in context',
                badge: 'Context',
                icon: Icons.edit_note_rounded,
                color: brand.tileYellow,
                onTap: () =>
                    context.push(AppRoutes.gameFillBlank(effectiveTopicId)),
              ),
              const SizedBox(height: 12),
              _GameCard(
                title: 'Listen & Pick',
                subtitle: 'Hear German spoken aloud and pick the meaning',
                badge: 'Listening',
                icon: Icons.headphones_rounded,
                color: const Color(0xFF3A6EA5),
                onTap: () =>
                    context.push(AppRoutes.gameListenPick(effectiveTopicId)),
              ),
              const SizedBox(height: 12),
              _GameCard(
                title: 'Audio Shadowing',
                subtitle: 'Hands-free German → repeat → English audio loop',
                badge: 'Hands-free',
                icon: Icons.record_voice_over_rounded,
                color: const Color(0xFF4D6B5D),
                onTap: () =>
                    context.push(AppRoutes.gameShadowing(effectiveTopicId)),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _GameCard extends StatelessWidget {
  const _GameCard({
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String badge;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: color,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: Colors.white, size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: textTheme.titleLarge?.copyWith(
                              color: Colors.white,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            badge,
                            style: textTheme.labelSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                color: Colors.white,
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
