import 'package:flutter/material.dart';

import '../../domain/models/camp_models.dart';

/// Modern, vibrant, high-contrast alpine design palette designed for bright snow/sunlight
/// legibility while giving each lift category, badge, and status clear visual personality.
class AppTheme {
  static const Color sprucePrimary = Color(0xFF1B4D4F);
  static const Color spruceDeep = Color(0xFF123638);
  static const Color spruceSeed = Color(0xFF2B6F72);
  static const Color snowCanvas = Color(0xFFEEF4F7);
  static const Color inkDark = Color(0xFF0F2026);

  // Vibrant semantic accents
  static const Color glacialSky = Color(0xFF0284C7);
  static const Color alpineViolet = Color(0xFF7C3AED);
  static const Color sunsetOrange = Color(0xFFEA580C);
  static const Color emerald = Color(0xFF059669);
  static const Color amber = Color(0xFFD97706);
  static const Color crimson = Color(0xFFDC2626);

  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF143C3F), Color(0xFF215E61)],
  );

  /// Distinct vibrant color per lift category so instructors recognize tabs at a glance.
  static Color colorForLiftType(LiftType type) {
    switch (type) {
      case LiftType.cableCar:
        return const Color(0xFF0F766E); // Deep Teal
      case LiftType.gondola:
        return glacialSky; // Glacial Sky Blue
      case LiftType.chairlift:
        return alpineViolet; // Alpine Violet
      case LiftType.skilift:
        return sunsetOrange; // Sunset Orange
      case LiftType.other:
        return sprucePrimary;
    }
  }

  static Color colorForCampType(CampType type) {
    switch (type) {
      case CampType.adultSki:
        return glacialSky;
      case CampType.adultSnowboard:
        return alpineViolet;
      case CampType.adultMixed:
        return const Color(0xFF0F766E);
      case CampType.adolescents:
        return sunsetOrange;
      case CampType.kids:
        return const Color(0xFFDB2777); // Playful Rose
      case CampType.skiTouring:
        return emerald;
    }
  }

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: spruceSeed,
      brightness: Brightness.light,
      primary: sprucePrimary,
      secondary: glacialSky,
      surface: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: snowCanvas,
      appBarTheme: const AppBarTheme(
        backgroundColor: sprucePrimary,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFFD2E1E8)),
        ),
        margin: EdgeInsets.zero,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFBAD0DA)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFBAD0DA)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: sprucePrimary, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFD4EFEF),
        elevation: 3,
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: spruceSeed,
      brightness: Brightness.dark,
      secondary: const Color(0xFF38BDF8),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFF0D171A),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF132A2E),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: const Color(0xFF162529),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFF264047)),
        ),
        margin: EdgeInsets.zero,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF162529),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      ),
    );
  }
}
