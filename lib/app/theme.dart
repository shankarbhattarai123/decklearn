import 'package:flutter/material.dart';

import '../core/constants.dart';

/// Semantic colour tokens for grammatical articles (der / die / das).
@immutable
class DeckArticleColors extends ThemeExtension<DeckArticleColors> {
  const DeckArticleColors({
    required this.masculine,
    required this.feminine,
    required this.neuter,
  });

  /// Masculine article colour (e.g. `der` -> blue).
  final Color masculine;

  /// Feminine article colour (e.g. `die` -> red).
  final Color feminine;

  /// Neuter article colour (e.g. `das` -> green).
  final Color neuter;

  static const light = DeckArticleColors(
    masculine: Color(0xFF1565C0),
    feminine: Color(0xFFD6453A),
    neuter: Color(0xFF2D6E52),
  );

  static const dark = DeckArticleColors(
    masculine: Color(0xFF64B5F6),
    feminine: Color(0xFFEF9A9A),
    neuter: Color(0xFF81C784),
  );

  @override
  DeckArticleColors copyWith({
    Color? masculine,
    Color? feminine,
    Color? neuter,
  }) {
    return DeckArticleColors(
      masculine: masculine ?? this.masculine,
      feminine: feminine ?? this.feminine,
      neuter: neuter ?? this.neuter,
    );
  }

  @override
  DeckArticleColors lerp(ThemeExtension<DeckArticleColors>? other, double t) {
    if (other is! DeckArticleColors) {
      return this;
    }
    return DeckArticleColors(
      masculine: Color.lerp(masculine, other.masculine, t) ?? masculine,
      feminine: Color.lerp(feminine, other.feminine, t) ?? feminine,
      neuter: Color.lerp(neuter, other.neuter, t) ?? neuter,
    );
  }
}

/// Brand palette inspired by warm editorial cream + bold ink + vibrant topic tiles.
@immutable
class DeckBrandColors extends ThemeExtension<DeckBrandColors> {
  const DeckBrandColors({
    required this.canvas,
    required this.cardSurface,
    required this.ink,
    required this.onInk,
    required this.heroPurple,
    required this.heroPurpleLight,
    required this.tileGreen,
    required this.tileYellow,
    required this.tileCoral,
    required this.tilePurple,
    required this.badgeGreen,
    required this.badgeOrange,
    required this.mutedText,
  });

  final Color canvas;
  final Color cardSurface;
  final Color ink;
  final Color onInk;
  final Color heroPurple;
  final Color heroPurpleLight;
  final Color tileGreen;
  final Color tileYellow;
  final Color tileCoral;
  final Color tilePurple;
  final Color badgeGreen;
  final Color badgeOrange;
  final Color mutedText;

  List<Color> get categoryTiles => [
        tileGreen,
        tileYellow,
        tileCoral,
        tilePurple,
      ];

  Color tileColorAt(int index) => categoryTiles[index % categoryTiles.length];

  static const light = DeckBrandColors(
    canvas: Color(0xFFF5F1E9),
    cardSurface: Color(0xFFFFFFFF),
    ink: Color(0xFF0E0E10),
    onInk: Color(0xFFFFFFFF),
    heroPurple: Color(0xFF7A63C9),
    heroPurpleLight: Color(0xFFA592E2),
    tileGreen: Color(0xFF2D6E52),
    tileYellow: Color(0xFFF7B93E),
    tileCoral: Color(0xFFEA4E3D),
    tilePurple: Color(0xFF6E63C7),
    badgeGreen: Color(0xFF67B95D),
    badgeOrange: Color(0xFFF2994A),
    mutedText: Color(0xFF6E6A63),
  );

  static const dark = DeckBrandColors(
    canvas: Color(0xFF141318),
    cardSurface: Color(0xFF1F1E26),
    ink: Color(0xFFF5F1E9),
    onInk: Color(0xFF141318),
    heroPurple: Color(0xFF7A63C9),
    heroPurpleLight: Color(0xFFA592E2),
    tileGreen: Color(0xFF2B7A58),
    tileYellow: Color(0xFFE5A932),
    tileCoral: Color(0xFFE05243),
    tilePurple: Color(0xFF786CD4),
    badgeGreen: Color(0xFF67B95D),
    badgeOrange: Color(0xFFF2994A),
    mutedText: Color(0xFFA7A29A),
  );

  @override
  DeckBrandColors copyWith({
    Color? canvas,
    Color? cardSurface,
    Color? ink,
    Color? onInk,
    Color? heroPurple,
    Color? heroPurpleLight,
    Color? tileGreen,
    Color? tileYellow,
    Color? tileCoral,
    Color? tilePurple,
    Color? badgeGreen,
    Color? badgeOrange,
    Color? mutedText,
  }) {
    return DeckBrandColors(
      canvas: canvas ?? this.canvas,
      cardSurface: cardSurface ?? this.cardSurface,
      ink: ink ?? this.ink,
      onInk: onInk ?? this.onInk,
      heroPurple: heroPurple ?? this.heroPurple,
      heroPurpleLight: heroPurpleLight ?? this.heroPurpleLight,
      tileGreen: tileGreen ?? this.tileGreen,
      tileYellow: tileYellow ?? this.tileYellow,
      tileCoral: tileCoral ?? this.tileCoral,
      tilePurple: tilePurple ?? this.tilePurple,
      badgeGreen: badgeGreen ?? this.badgeGreen,
      badgeOrange: badgeOrange ?? this.badgeOrange,
      mutedText: mutedText ?? this.mutedText,
    );
  }

  @override
  DeckBrandColors lerp(ThemeExtension<DeckBrandColors>? other, double t) {
    if (other is! DeckBrandColors) return this;
    return DeckBrandColors(
      canvas: Color.lerp(canvas, other.canvas, t) ?? canvas,
      cardSurface: Color.lerp(cardSurface, other.cardSurface, t) ?? cardSurface,
      ink: Color.lerp(ink, other.ink, t) ?? ink,
      onInk: Color.lerp(onInk, other.onInk, t) ?? onInk,
      heroPurple: Color.lerp(heroPurple, other.heroPurple, t) ?? heroPurple,
      heroPurpleLight:
          Color.lerp(heroPurpleLight, other.heroPurpleLight, t) ??
              heroPurpleLight,
      tileGreen: Color.lerp(tileGreen, other.tileGreen, t) ?? tileGreen,
      tileYellow: Color.lerp(tileYellow, other.tileYellow, t) ?? tileYellow,
      tileCoral: Color.lerp(tileCoral, other.tileCoral, t) ?? tileCoral,
      tilePurple: Color.lerp(tilePurple, other.tilePurple, t) ?? tilePurple,
      badgeGreen: Color.lerp(badgeGreen, other.badgeGreen, t) ?? badgeGreen,
      badgeOrange: Color.lerp(badgeOrange, other.badgeOrange, t) ?? badgeOrange,
      mutedText: Color.lerp(mutedText, other.mutedText, t) ?? mutedText,
    );
  }
}

class AppTheme {
  const AppTheme._();

  static const Color _seedColor = Color(0xFF7A63C9);

  static ThemeData light() => _build(Brightness.light);

  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isLight = brightness == Brightness.light;
    final brand = isLight ? DeckBrandColors.light : DeckBrandColors.dark;

    final baseScheme = ColorScheme.fromSeed(
      seedColor: _seedColor,
      brightness: brightness,
    );

    final colorScheme = baseScheme.copyWith(
      primary: brand.heroPurple,
      onPrimary: Colors.white,
      secondary: brand.tileGreen,
      onSecondary: Colors.white,
      tertiary: brand.tileYellow,
      surface: brand.canvas,
      surfaceContainerLowest: brand.cardSurface,
      surfaceContainerLow: brand.cardSurface,
      surfaceContainer: brand.cardSurface,
      surfaceContainerHigh:
          isLight ? const Color(0xFFEDE7DC) : const Color(0xFF282630),
      surfaceContainerHighest:
          isLight ? const Color(0xFFE5DFD3) : const Color(0xFF32303B),
      onSurface: brand.ink,
      onSurfaceVariant: brand.mutedText,
      outlineVariant:
          isLight ? const Color(0xFFE5DFD3) : const Color(0xFF33313D),
      error: brand.tileCoral,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: brand.canvas,
      fontFamily: kFontFamilyLatin,
    );

    final textTheme = base.textTheme.copyWith(
      headlineLarge: base.textTheme.headlineLarge?.copyWith(
        fontSize: 34,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.6,
      ),
      headlineMedium: base.textTheme.headlineMedium?.copyWith(
        fontSize: 30,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
      ),
      headlineSmall: base.textTheme.headlineSmall?.copyWith(
        fontSize: 26,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
      ),
      titleLarge: base.textTheme.titleLarge?.copyWith(
        fontSize: 24,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.3,
      ),
      titleMedium: base.textTheme.titleMedium?.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.w700,
      ),
      titleSmall: base.textTheme.titleSmall?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w700,
      ),
      bodyLarge: base.textTheme.bodyLarge?.copyWith(fontSize: 18),
      bodyMedium: base.textTheme.bodyMedium?.copyWith(fontSize: 16),
      bodySmall: base.textTheme.bodySmall?.copyWith(fontSize: 14),
      labelLarge: base.textTheme.labelLarge?.copyWith(fontSize: 16),
      labelMedium: base.textTheme.labelMedium?.copyWith(fontSize: 14),
      labelSmall: base.textTheme.labelSmall?.copyWith(fontSize: 13),
    );

    return base.copyWith(
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: brand.canvas,
        foregroundColor: brand.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleTextStyle: textTheme.titleLarge?.copyWith(color: brand.ink),
      ),
      cardTheme: CardThemeData(
        color: brand.cardSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: brand.ink,
          foregroundColor: brand.onInk,
          minimumSize: const Size(64, 54),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 16.5,
          ),
          shape: const StadiumBorder(),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: brand.ink,
          backgroundColor: brand.cardSurface,
          minimumSize: const Size(64, 52),
          side: BorderSide(color: colorScheme.outlineVariant),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 15.5,
          ),
          shape: const StadiumBorder(),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: brand.cardSurface,
        selectedColor: brand.ink,
        checkmarkColor: brand.onInk,
        labelStyle: TextStyle(
          color: brand.ink,
          fontWeight: FontWeight.w600,
        ),
        secondaryLabelStyle: TextStyle(
          color: brand.onInk,
          fontWeight: FontWeight.w700,
        ),
        shape: const StadiumBorder(),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: brand.cardSurface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 68,
        backgroundColor: brand.cardSurface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: brand.ink,
        indicatorShape: const StadiumBorder(),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(color: brand.onInk, size: 22);
          }
          return IconThemeData(color: brand.mutedText, size: 22);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return TextStyle(
              color: brand.ink,
              fontWeight: FontWeight.w700,
              fontSize: 11,
              letterSpacing: -0.3,
              overflow: TextOverflow.ellipsis,
            );
          }
          return TextStyle(
            color: brand.mutedText,
            fontWeight: FontWeight.w500,
            fontSize: 11,
            letterSpacing: -0.3,
            overflow: TextOverflow.ellipsis,
          );
        }),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
      extensions: [
        isLight ? DeckArticleColors.light : DeckArticleColors.dark,
        brand,
      ],
    );
  }
}
