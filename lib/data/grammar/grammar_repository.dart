import 'dart:convert';

import 'package:flutter/services.dart';

import '../../domain/models/grammar.dart';

typedef GrammarAssetLoader = Future<String> Function(String key);

/// Loads and caches the bundled offline German A1 Grammar Guide.
class GrammarRepository {
  GrammarRepository({
    GrammarAssetLoader? assetLoader,
    this.assetPath = 'assets/seed/grammar_guide.json',
  }) : _assetLoader = assetLoader ?? rootBundle.loadString;

  final GrammarAssetLoader _assetLoader;
  final String assetPath;

  List<GrammarChapter>? _cache;

  Future<List<GrammarChapter>> getChapters() async {
    if (_cache != null) return _cache!;
    final raw = await _assetLoader(assetPath);
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final list = decoded['chapters'] as List<dynamic>;
    _cache = list
        .map((c) => GrammarChapter.fromJson(c as Map<String, dynamic>))
        .toList();
    return _cache!;
  }

  Future<GrammarChapter?> getChapterById(String id) async {
    final chapters = await getChapters();
    for (final c in chapters) {
      if (c.id == id) return c;
    }
    return null;
  }
}
