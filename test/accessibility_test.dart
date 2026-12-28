import 'dart:io';
import 'dart:math';

import 'package:decklearn/app/app.dart';
import 'package:decklearn/app/providers.dart';
import 'package:decklearn/data/db/app_database.dart';
import 'package:decklearn/data/grammar/grammar_repository.dart';
import 'package:decklearn/data/seed/seed_loader.dart';
import 'package:decklearn/data/services/audio_pack_manager.dart';
import 'package:decklearn/data/services/sound_effects_service.dart';
import 'package:decklearn/data/services/tts_service.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

final _grammarJson = File('assets/seed/grammar_guide.json').readAsStringSync();

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  final viewports = <(String, Size, double)>[
    ('Compact phone 320x568 @ 1.0x', const Size(320, 568), 1.0),
    ('Standard phone 412x915 @ 2.0x', const Size(412, 915), 2.0),
    ('Landscape phone 844x390 @ 1.0x', const Size(844, 390), 1.0),
    ('Tablet 900x1200 @ 1.0x', const Size(900, 1200), 1.0),
  ];

  for (final (label, size, scale) in viewports) {
    testWidgets('Key screens render without overflow on $label', (
      tester,
    ) async {
      final db = AppDatabase(NativeDatabase.memory());
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(scale),
          ),
          child: ProviderScope(
            overrides: [
              databaseProvider.overrideWithValue(db),
              clockProvider.overrideWithValue(
                () => DateTime(2026, 12, 21, 10, 0),
              ),
              randomProvider.overrideWithValue(Random(42)),
              onboardingOverrideProvider.overrideWithValue(true),
              ttsServiceProvider.overrideWithValue(NoopTtsService()),
              audioPackManagerProvider.overrideWithValue(
                NoopAudioPackManager(),
              ),
              soundEffectsServiceProvider.overrideWithValue(
                const NoopSoundEffectsService(),
              ),
              seedLoaderProvider.overrideWith(
                (ref) => SeedLoader(
                  ref.watch(deckRepositoryProvider),
                  assetLoader: (path) async => File(path).readAsStringSync(),
                ),
              ),
              grammarRepositoryProvider.overrideWithValue(
                GrammarRepository(assetLoader: (_) async => _grammarJson),
              ),
            ],
            child: const DeckLearnApp(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify initial Home screen renders cleanly without overflow.
      expect(tester.takeException(), isNull, reason: 'Overflow on initial Home ($label)');

      // Verify all 5 main tabs render cleanly without overflow.
      for (final tab in ['Course', 'Grammar', 'Plan', 'Settings', 'Home']) {
        await tester.tap(
          find.descendant(
            of: find.byKey(const Key('bottom_nav_bar')),
            matching: find.text(tab),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'Overflow on tab $tab ($label)');
      }

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
      await tester.runAsync(db.close);
    });
  }

  for (final (label, size, scale) in viewports) {
    testWidgets('Onboarding 3 slides render without overflow on $label', (
      tester,
    ) async {
      final db = AppDatabase(NativeDatabase.memory());
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(scale),
          ),
          child: ProviderScope(
            overrides: [
              databaseProvider.overrideWithValue(db),
              clockProvider.overrideWithValue(
                () => DateTime(2026, 12, 21, 10, 0),
              ),
              randomProvider.overrideWithValue(Random(42)),
              ttsServiceProvider.overrideWithValue(NoopTtsService()),
              audioPackManagerProvider.overrideWithValue(
                NoopAudioPackManager(),
              ),
              soundEffectsServiceProvider.overrideWithValue(
                const NoopSoundEffectsService(),
              ),
              seedLoaderProvider.overrideWith(
                (ref) => SeedLoader(
                  ref.watch(deckRepositoryProvider),
                  assetLoader: (path) async => File(path).readAsStringSync(),
                ),
              ),
              grammarRepositoryProvider.overrideWithValue(
                GrammarRepository(assetLoader: (_) async => _grammarJson),
              ),
            ],
            child: const DeckLearnApp(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('onboarding_screen')), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'Slide 1 overflow ($label)');

      await tester.tap(find.byKey(const Key('onboarding_next_btn')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Slide 2 overflow ($label)');

      await tester.tap(find.byKey(const Key('onboarding_next_btn')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Slide 3 overflow ($label)');

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
      await tester.runAsync(db.close);
    });
  }
}
