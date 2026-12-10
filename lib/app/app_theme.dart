import 'package:flutter/material.dart';

/// Mental Zen visual theme (Material 3).
///
/// Calm teal/navy palette. Every screen should take colors from
/// `Theme.of(context).colorScheme` instead of hard-coding them, so light
/// and dark mode both work.
class AppTheme {
  AppTheme._();

  static const Color seed = Color(0xFF007D79); // teal
  static const Color navy = Color(0xFF11283A);

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(seedColor: seed, brightness: brightness);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: scheme.surface,
        foregroundColor: brightness == Brightness.light ? navy : scheme.onSurface,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        filled: true,
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  /// Color for a mood value 1 (very low) … 5 (great).
  static Color moodColor(int mood, ColorScheme scheme) {
    switch (mood) {
      case 1:
        return const Color(0xFFC0504D);
      case 2:
        return const Color(0xFFE59A4C);
      case 3:
        return const Color(0xFFB8A642);
      case 4:
        return const Color(0xFF5FA36A);
      case 5:
        return seed;
      default:
        return scheme.outline;
    }
  }
}
