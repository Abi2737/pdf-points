import 'dart:math' as math;

import 'package:floating_app_snackbar/floating_app_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

import '../../domain/models/camp_models.dart';

/// Alpine Glass Crisp design system (Light & Dark Mode).
class AppTheme {
  // Light palette
  static const Color sprucePrimary = Color(0xFF194D49);
  static const Color spruceDeep = Color(0xFF133B38);
  static const Color spruceSeed = Color(0xFF194D49);
  static const Color snowCanvas = Color(0xFFEFF4F4);
  static const Color surfaceSoft = Color(0xFFE4EFEF);
  static const Color inkDark = Color(0xFF0F2322);
  static const Color mutedLight = Color(0xFF5B7473);
  static const Color borderSubtleLight = Color(0x14143E3A);

  // Dark palette
  static const Color darkCanvas = Color(0xFF0B1313);
  static const Color darkSurface = Color(0xFF132020);
  static const Color darkSurfaceAlt = Color(0xFF1B2D2C);
  static const Color darkPrimary = Color(0xFF3CC6B7);
  static const Color darkOnPrimary = Color(0xFF06201E);
  static const Color mutedDark = Color(0xFF8AA7A5);
  static const Color borderSubtleDark = Color(0x14FFFFFF);

  // Functional accents (status / warnings / destructive actions)
  static const Color emerald = Color(0xFF10B981);
  static const Color amber = Color(0xFFD97706);
  static const Color crimson = Color(0xFFDC2626);

  // Crisper Variant B geometry tokens
  static const double radiusCard = 14.0;
  static const double radiusControl = 12.0;
  static const double radiusSmall = 10.0;
  static const double radiusDock = 16.0;
  static const double radiusFab = 14.0;

  static const double floatingDockHeight = 56.0;
  static const double floatingDockClearance = 82.0;

  static double _resolvedDockTop(BuildContext context) {
    final mq = MediaQuery.of(context);
    return math.max(mq.padding.bottom, mq.viewPadding.bottom + floatingDockHeight + 10);
  }

  /// Dynamic bottom clearance above [FloatingGlassDock] (edge-to-edge Android/iOS safe).
  static double dockClearance(BuildContext context, {double extra = 0}) =>
      _resolvedDockTop(context) + 16 + extra;

  /// Bottom padding for a [Scaffold.floatingActionButton] above [FloatingGlassDock].
  /// Pass a [BuildContext] from above the inner [Scaffold].
  static double fabBottomPadding(BuildContext context) => _resolvedDockTop(context);

  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF174643), Color(0xFF246661)],
  );

  static const LinearGradient darkHeaderGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF153A38), Color(0xFF1F5753)],
  );

  static Color accentPrimary(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkPrimary : sprucePrimary;

  static Color onAccentPrimary(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkOnPrimary : Colors.white;

  static Color surfaceColor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkSurface : Colors.white;

  static Color surfaceAltColor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkSurfaceAlt : surfaceSoft;

  static Color subtleBorder(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? borderSubtleDark : borderSubtleLight;

  static Color mutedText(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? mutedDark : mutedLight;

  /// Soft ambient elevation shadow (Variant A).
  static List<BoxShadow> cardShadows(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return [
      BoxShadow(
        color: isDark ? const Color(0x55000000) : const Color(0x0F0F2D2A),
        blurRadius: isDark ? 20 : 16,
        offset: const Offset(0, 4),
      ),
    ];
  }

  /// Shared Alpine Glass Crisp card decoration (soft shadow + subtle border + 14px radius).
  static BoxDecoration cardDecoration(
    BuildContext context, {
    double radius = radiusCard,
    Color? color,
    Color? borderColor,
    double borderWidth = 1.0,
    bool elevated = true,
  }) {
    return BoxDecoration(
      color: color ?? surfaceColor(context),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: borderColor ?? subtleBorder(context),
        width: borderWidth,
      ),
      boxShadow: elevated ? cardShadows(context) : null,
    );
  }

  /// Unified spruce-green accent matching the app aesthetic.
  static Color colorForLiftType(LiftType type) => sprucePrimary;

  static Color colorForCampType(CampType type) => sprucePrimary;

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: spruceSeed,
      brightness: Brightness.light,
      primary: sprucePrimary,
      onPrimary: Colors.white,
      surface: Colors.white,
      onSurface: inkDark,
      onSurfaceVariant: mutedLight,
      outlineVariant: borderSubtleLight,
      surfaceContainerHighest: surfaceSoft,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: snowCanvas,
      dividerTheme: const DividerThemeData(
        color: borderSubtleLight,
        thickness: 1,
        space: 1,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: snowCanvas,
        foregroundColor: inkDark,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: inkDark,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusCard),
          side: const BorderSide(color: borderSubtleLight),
        ),
        margin: EdgeInsets.zero,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: sprucePrimary,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusControl),
          ),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: sprucePrimary,
          side: const BorderSide(color: Color(0x30194D49)),
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusControl),
          ),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: sprucePrimary,
        foregroundColor: Colors.white,
        elevation: 4,
        highlightElevation: 6,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusFab),
        ),
        extendedTextStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.1,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: snowCanvas,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
          borderSide: const BorderSide(color: borderSubtleLight),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
          borderSide: const BorderSide(color: Color(0x22194D49)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
          borderSide: const BorderSide(color: sprucePrimary, width: 1.8),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusSmall),
          ),
          side: const BorderSide(color: Color(0x22194D49)),
        ),
      ),
      extensions: const [
        WoltModalSheetThemeData(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
        ),
        AppSnackBarTheme(
          surfaceColor: Colors.white,
          textColor: inkDark,
          successColor: emerald,
          errorColor: crimson,
          warningColor: amber,
          infoColor: sprucePrimary,
          borderRadius: radiusCard,
        ),
      ],
    );
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: darkPrimary,
      brightness: Brightness.dark,
      primary: darkPrimary,
      onPrimary: darkOnPrimary,
      surface: darkSurface,
      onSurface: const Color(0xFFEDF5F4),
      onSurfaceVariant: mutedDark,
      outlineVariant: borderSubtleDark,
      surfaceContainerHighest: darkSurfaceAlt,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: darkCanvas,
      dividerTheme: const DividerThemeData(
        color: borderSubtleDark,
        thickness: 1,
        space: 1,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: darkCanvas,
        foregroundColor: Color(0xFFEDF5F4),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: Color(0xFFEDF5F4),
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: darkSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusCard),
          side: const BorderSide(color: borderSubtleDark),
        ),
        margin: EdgeInsets.zero,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: darkPrimary,
          foregroundColor: darkOnPrimary,
          minimumSize: const Size(0, 50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusControl),
          ),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: darkPrimary,
          side: const BorderSide(color: Color(0x403CC6B7)),
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusControl),
          ),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: darkPrimary,
        foregroundColor: darkOnPrimary,
        elevation: 4,
        highlightElevation: 6,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusFab),
        ),
        extendedTextStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.1,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: darkCanvas,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
          borderSide: const BorderSide(color: borderSubtleDark),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
          borderSide: const BorderSide(color: Color(0x26FFFFFF)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
          borderSide: const BorderSide(color: darkPrimary, width: 1.8),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: darkSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: darkSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusSmall),
          ),
          side: const BorderSide(color: Color(0x26FFFFFF)),
        ),
      ),
      extensions: const [
        WoltModalSheetThemeData(
          backgroundColor: darkSurface,
          surfaceTintColor: Colors.transparent,
        ),
        AppSnackBarTheme(
          surfaceColor: darkSurfaceAlt,
          textColor: Color(0xFFEDF5F4),
          successColor: emerald,
          errorColor: Color(0xFFF87171),
          warningColor: Color(0xFFFBBF24),
          infoColor: darkPrimary,
          borderRadius: radiusCard,
        ),
      ],
    );
  }
}
