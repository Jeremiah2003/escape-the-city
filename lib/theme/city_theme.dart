import 'package:material_ui/material_ui.dart';

/// Vibrant, clean, modern visual tokens for Escape The City.
class CityTheme {
  static const bgDeep = Color(0xFF0E1726);
  static const bgCard = Color(0xFF17243A);
  static const bgCardLight = Color(0xFF20324F);
  static const border = Color(0xFF2C4266);

  static const primary = Color(0xFFFF7A3D); // Sunset coral-orange
  static const primaryBright = Color(0xFFFFA94D); // Warm amber
  static const gold = Color(0xFFFFD43B); // Coin gold
  static const teal = Color(0xFF14D4C4); // Electric teal
  static const sky = Color(0xFF3FA9F5); // Clean sky blue
  static const mint = Color(0xFF37D67A); // Success / shield mint
  static const purple = Color(0xFF9775FA); // Slow motion / cyber
  static const danger = Color(0xFFFF4D6D); // Alert / police red

  static const textPrimary = Color(0xFFF8FAFC);
  static const textSecondary = Color(0xFF9FB2CC);
  static const textMuted = Color(0xFF647B99);

  static ThemeData buildTheme() {
    final scheme = ColorScheme.dark(
      primary: primary,
      onPrimary: const Color(0xFF120A04),
      secondary: teal,
      onSecondary: const Color(0xFF041C19),
      surface: bgCard,
      onSurface: textPrimary,
      outline: border,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: bgDeep,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: bgCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: border, width: 1),
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: primary,
        inactiveTrackColor: bgCardLight,
        thumbColor: textPrimary,
        overlayColor: primary.withValues(alpha: 0.2),
      ),
      textTheme: const TextTheme(
        headlineLarge: TextStyle(
          fontSize: 36,
          fontWeight: FontWeight.w900,
          letterSpacing: -1.0,
          color: textPrimary,
          height: 1.0,
        ),
        titleLarge: TextStyle(
          fontSize: 21,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
          color: textPrimary,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: textPrimary,
        ),
        bodyMedium: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
          color: textSecondary,
        ),
      ),
    );
  }
}
