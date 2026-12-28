import 'dart:convert';

import 'package:flutter/services.dart';

import '../../domain/models/models.dart';
import '../repositories/deck_repository.dart';

typedef AssetStringLoader = Future<String> Function(String key);

/// Metadata for each bundled CEFR German level deck.
class CefrLevelSpec {
  const CefrLevelSpec({
    required this.code,
    required this.deckName,
    required this.subtitle,
    required this.assetPath,
    required this.minItemCount,
    this.seedOnStartup = false,
  });

  final String code;
  final String deckName;
  final String subtitle;
  final String assetPath;
  final int minItemCount;
  final bool seedOnStartup;
}

/// Loads bundled German A1–C2 decks into SQLite.
/// A1 & A2 are seeded on first launch; B1–C2 are lazily seeded on first tap
/// so app startup stays fast even with 6 full CEFR levels.
class SeedLoader {
  SeedLoader(
    this._deckRepository, {
    AssetStringLoader? assetLoader,
    this.assetPath = 'assets/seed/sample_deck.json',
    this.a2AssetPath = 'assets/seed/german_a2_deck.json',
  }) : _assetLoader = assetLoader ?? rootBundle.loadString;

  final DeckRepository _deckRepository;
  final AssetStringLoader _assetLoader;
  final String assetPath;
  final String a2AssetPath;

  /// Minimum item count expected in the latest bundled German A1 deck.
  static const int currentBundledItemCount = 2166;

  /// Minimum item count expected in the latest bundled German A2 deck.
  static const int currentA2ItemCount = 1352;

  static const List<CefrLevelSpec> allLevels = [
    CefrLevelSpec(
      code: 'A1',
      deckName: 'German A1 Vocabulary',
      subtitle: 'Beginner',
      assetPath: 'assets/seed/sample_deck.json',
      minItemCount: currentBundledItemCount,
      seedOnStartup: true,
    ),
    CefrLevelSpec(
      code: 'A2',
      deckName: 'German A2 Vocabulary',
      subtitle: 'Elementary',
      assetPath: 'assets/seed/german_a2_deck.json',
      minItemCount: currentA2ItemCount,
      seedOnStartup: true,
    ),
    CefrLevelSpec(
      code: 'B1',
      deckName: 'German B1 Vocabulary',
      subtitle: 'Intermediate',
      assetPath: 'assets/seed/german_b1_deck.json',
      minItemCount: 500,
    ),
    CefrLevelSpec(
      code: 'B2',
      deckName: 'German B2 Vocabulary',
      subtitle: 'Upper-Int',
      assetPath: 'assets/seed/german_b2_deck.json',
      minItemCount: 500,
    ),
    CefrLevelSpec(
      code: 'C1',
      deckName: 'German C1 Vocabulary',
      subtitle: 'Advanced',
      assetPath: 'assets/seed/german_c1_deck.json',
      minItemCount: 400,
    ),
    CefrLevelSpec(
      code: 'C2',
      deckName: 'German C2 Vocabulary',
      subtitle: 'Mastery',
      assetPath: 'assets/seed/german_c2_deck.json',
      minItemCount: 400,
    ),
  ];

  static CefrLevelSpec? specForCode(String code) {
    final upper = code.toUpperCase();
    for (final spec in allLevels) {
      if (spec.code == upper) return spec;
    }
    return null;
  }

  static String levelCodeForDeck(Deck? deck) {
    if (deck == null) return 'A1';
    final upper = deck.name.toUpperCase();
    for (final spec in allLevels) {
      if (upper.contains(spec.code)) return spec.code;
    }
    return 'A1';
  }

  /// Ensures startup decks (A1 & A2) exist and are upgraded to latest counts.
  Future<Deck?> ensureSeeded() async {
    final existing = await _deckRepository.getAllDecks();

    // Remove legacy 3-topic starter sample if still present.
    for (final deck in existing) {
      if (deck.name == 'German A1 Starter (Sample)') {
        await _deckRepository.deleteDeck(deck.id);
      }
    }

    Deck? firstCreated;
    for (final spec in allLevels.where((l) => l.seedOnStartup)) {
      final path = switch (spec.code) {
        'A1' => assetPath,
        'A2' => a2AssetPath,
        _ => spec.assetPath,
      };
      final created = await _ensureSingleLevel(spec, pathOverride: path);
      if (created != null) {
        firstCreated ??= created;
      }
    }
    return firstCreated;
  }

  /// Lazily ensures [levelCode] (A1–C2) exists in SQLite and returns its [Deck].
  Future<Deck?> ensureLevelSeeded(String levelCode) async {
    final spec = specForCode(levelCode);
    if (spec == null) return null;

    final existing = await _deckRepository.getAllDecks();
    final found = _findByName(existing, spec.deckName);
    if (found != null) {
      final count = (await _deckRepository.getItemsForDeck(found.id)).length;
      if (count >= spec.minItemCount) {
        return found;
      }
    }

    final path = switch (spec.code) {
      'A1' => assetPath,
      'A2' => a2AssetPath,
      _ => spec.assetPath,
    };
    return _ensureSingleLevel(spec, pathOverride: path);
  }

  Future<Deck?> _ensureSingleLevel(
    CefrLevelSpec spec, {
    required String pathOverride,
  }) async {
    final existing = await _deckRepository.getAllDecks();
    final found = _findByName(existing, spec.deckName);
    if (found != null) {
      final count = (await _deckRepository.getItemsForDeck(found.id)).length;
      if (count >= spec.minItemCount) {
        return null;
      }
      await _deckRepository.deleteDeck(found.id);
    }

    final rawJson = await _assetLoader(pathOverride);
    final input = parseSeedJson(rawJson);
    return _deckRepository.createDeck(input);
  }

  Deck? _findByName(List<Deck> decks, String name) {
    for (final d in decks) {
      if (d.name == name) return d;
    }
    return null;
  }

  /// Parses a seed deck JSON payload into a [NewDeckInput].
  static NewDeckInput parseSeedJson(String rawJson) {
    final data = jsonDecode(rawJson) as Map<String, dynamic>;
    final schemaMap = data['schema'] as Map<String, dynamic>;
    final topicsList = data['topics'] as List<dynamic>;

    final topics = topicsList.map((rawTopic) {
      final t = rawTopic as Map<String, dynamic>;
      final sectionsList = t['sections'] as List<dynamic>;
      final sections = sectionsList.map((rawSection) {
        final s = rawSection as Map<String, dynamic>;
        final itemsList = s['items'] as List<dynamic>;
        final items = itemsList.map((rawItem) {
          final item = rawItem as Map<String, dynamic>;
          return NewItemInput(
            orderIndex: item['orderIndex'] as int,
            front: item['front'] as String,
            article: item['article'] as String?,
            plural: item['plural'] as String?,
            pronunciation: item['pronunciation'] as String?,
            pronunciationLocal: item['pronunciationLocal'] as String?,
            back: item['back'] as String,
            sourcePage: item['sourcePage'] as int?,
          );
        }).toList();
        return NewSectionInput(
          orderIndex: s['orderIndex'] as int,
          title: s['title'] as String,
          items: items,
        );
      }).toList();

      return NewTopicInput(
        orderIndex: t['orderIndex'] as int,
        title: t['title'] as String,
        subtitle: t['subtitle'] as String?,
        sourceLabel: t['sourceLabel'] as String?,
        firstPage: t['firstPage'] as int?,
        lastPage: t['lastPage'] as int?,
        notes: t['notes'] as String?,
        sections: sections,
      );
    }).toList();

    return NewDeckInput(
      name: data['name'] as String,
      sourceFileName: data['sourceFileName'] as String,
      sourcePageCount: data['sourcePageCount'] as int,
      schema: DeckSchema.fromJson(schemaMap),
      targetDays: data['targetDays'] as int? ?? 30,
      dailyNewLimit: data['dailyNewLimit'] as int? ?? 20,
      topics: topics,
    );
  }
}
