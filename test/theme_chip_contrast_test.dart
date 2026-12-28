import 'package:decklearn/app/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('ChoiceChip has high-contrast text in $mode', (tester) async {
      Color? selectedColor;
      Color? unselectedColor;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: mode,
          home: Scaffold(
            body: Row(
              children: [
                ChoiceChip(
                  selected: true,
                  onSelected: (_) {},
                  label: Builder(
                    builder: (ctx) {
                      selectedColor = DefaultTextStyle.of(ctx).style.color;
                      return const Text('Selected');
                    },
                  ),
                ),
                ChoiceChip(
                  selected: false,
                  onSelected: (_) {},
                  label: Builder(
                    builder: (ctx) {
                      unselectedColor = DefaultTextStyle.of(ctx).style.color;
                      return const Text('Unselected');
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      final brand =
          mode == ThemeMode.light ? DeckBrandColors.light : DeckBrandColors.dark;
      expect(selectedColor, brand.onInk);
      expect(unselectedColor, brand.ink);
    });
  }
}
