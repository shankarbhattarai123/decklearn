import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../data/seed/seed_loader.dart';
import '../../domain/models/models.dart';

/// Colorful, tactile 6-level CEFR switcher (`A1`–`C2`).
/// Switching levels lazily seeds B1–C2 on first tap, persists the selection
/// across restarts, and updates Home, Course, Grammar, Plan, Flashcards,
/// Quizzes, and Mini-Games immediately.
class LevelSwitcher extends ConsumerStatefulWidget {
  const LevelSwitcher({super.key});

  static Color accentColorFor(String code, DeckBrandColors brand, bool isDark) {
    return switch (code.toUpperCase()) {
      'A1' => brand.tileGreen,
      'A2' => brand.heroPurple,
      'B1' => brand.tileYellow,
      'B2' => brand.tileCoral,
      'C1' => isDark ? const Color(0xFF5FA2FF) : const Color(0xFF3A86FF),
      'C2' => isDark ? const Color(0xFF2EC4B6) : const Color(0xFF1B8A7A),
      _ => brand.heroPurple,
    };
  }

  static String shortBadgeFor(Deck deck) => SeedLoader.levelCodeForDeck(deck);

  static String labelFor(Deck deck) => 'German ${shortBadgeFor(deck)}';

  @override
  ConsumerState<LevelSwitcher> createState() => _LevelSwitcherState();
}

class _LevelSwitcherState extends ConsumerState<LevelSwitcher> {
  String? _loadingCode;

  Future<void> _selectLevel(CefrLevelSpec spec, List<Deck> decks) async {
    if (_loadingCode != null) return;
    unawaited(HapticFeedback.selectionClick());

    for (final deck in decks) {
      if (deck.name == spec.deckName) {
        ref.read(selectedDeckIdProvider.notifier).select(deck.id);
        return;
      }
    }

    setState(() => _loadingCode = spec.code);
    try {
      final created =
          await ref.read(seedLoaderProvider).ensureLevelSeeded(spec.code);
      if (created != null && mounted) {
        ref.read(selectedDeckIdProvider.notifier).select(created.id);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not load ${spec.code}: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _loadingCode = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final decks = ref.watch(decksProvider).value;
    final activeDeck = ref.watch(activeDeckProvider).value;
    if (decks == null || decks.isEmpty) {
      return const SizedBox.shrink();
    }

    final activeCode = SeedLoader.levelCodeForDeck(activeDeck);
    final brand = Theme.of(context).extension<DeckBrandColors>() ??
        DeckBrandColors.light;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: brand.cardSurface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colorScheme.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.24 : 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (var i = 0; i < SeedLoader.allLevels.length; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              _CefrPill(
                key: Key('level_pill_${SeedLoader.allLevels[i].code}'),
                spec: SeedLoader.allLevels[i],
                accentColor: LevelSwitcher.accentColorFor(
                  SeedLoader.allLevels[i].code,
                  brand,
                  isDark,
                ),
                selected: activeCode == SeedLoader.allLevels[i].code,
                loading: _loadingCode == SeedLoader.allLevels[i].code,
                isDark: isDark,
                brand: brand,
                textTheme: textTheme,
                onTap: () => _selectLevel(SeedLoader.allLevels[i], decks),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CefrPill extends StatelessWidget {
  const _CefrPill({
    super.key,
    required this.spec,
    required this.accentColor,
    required this.selected,
    required this.loading,
    required this.isDark,
    required this.brand,
    required this.textTheme,
    required this.onTap,
  });

  final CefrLevelSpec spec;
  final Color accentColor;
  final bool selected;
  final bool loading;
  final bool isDark;
  final DeckBrandColors brand;
  final TextTheme textTheme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final gradientEnd = Color.lerp(
      accentColor,
      isDark ? Colors.white : Colors.black,
      0.16,
    )!;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(17),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            gradient: selected
                ? LinearGradient(
                    colors: [accentColor, gradientEnd],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            color: selected
                ? null
                : accentColor.withValues(alpha: isDark ? 0.12 : 0.08),
            borderRadius: BorderRadius.circular(17),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: accentColor.withValues(alpha: 0.34),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (loading)
                SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: selected ? Colors.white : accentColor,
                  ),
                )
              else
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'German ${spec.code}',
                      maxLines: 1,
                      style: textTheme.labelLarge?.copyWith(
                        color: selected ? Colors.white : brand.ink,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      spec.subtitle,
                      maxLines: 1,
                      style: textTheme.labelSmall?.copyWith(
                        color: selected
                            ? Colors.white.withValues(alpha: 0.88)
                            : brand.mutedText,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
