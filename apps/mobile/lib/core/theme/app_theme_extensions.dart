import 'package:flutter/material.dart';
import 'package:flutter_core_ui/flutter_core_ui.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

import 'app_theme.dart';

/// Shared `ThemeExtension`s for Light & Dark themes, aligning `flutter_core_ui`
/// (`CoreUiTheme`, `AppSnackBarTheme`) and `WoltModalSheetThemeData` with the
/// Alpine Glass Crisp palette.
List<ThemeExtension<dynamic>> buildLightThemeExtensions() => const [
      WoltModalSheetThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
      ),
      CoreUiTheme(
        accentColor: AppTheme.sprucePrimary,
        onSurfaceColor: AppTheme.inkDark,
        cardSurfaceColor: Colors.white,
        cardBorderColor: AppTheme.borderSubtleLight,
        dividerColor: AppTheme.borderSubtleLight,
        iconContainerColor: AppTheme.surfaceSoft,
        skeletonColor: Color(0xFFDCE7E7),
        pageHorizontalPadding: 14.0,
      ),
      AppSnackBarTheme(
        surfaceColor: Colors.white,
        textColor: AppTheme.inkDark,
        successColor: AppTheme.emerald,
        errorColor: AppTheme.crimson,
        warningColor: AppTheme.amber,
        infoColor: AppTheme.sprucePrimary,
        borderRadius: AppTheme.radiusCard,
      ),
    ];

List<ThemeExtension<dynamic>> buildDarkThemeExtensions() => const [
      WoltModalSheetThemeData(
        backgroundColor: AppTheme.darkSurface,
        surfaceTintColor: Colors.transparent,
      ),
      CoreUiTheme(
        accentColor: AppTheme.darkPrimary,
        onSurfaceColor: Color(0xFFEDF5F4),
        cardSurfaceColor: AppTheme.darkSurface,
        cardBorderColor: AppTheme.borderSubtleDark,
        dividerColor: AppTheme.borderSubtleDark,
        iconContainerColor: AppTheme.darkSurfaceAlt,
        skeletonColor: Color(0xFF1F3332),
        pageHorizontalPadding: 14.0,
      ),
      AppSnackBarTheme(
        surfaceColor: AppTheme.darkSurfaceAlt,
        textColor: Color(0xFFEDF5F4),
        successColor: AppTheme.emerald,
        errorColor: Color(0xFFF87171),
        warningColor: Color(0xFFFBBF24),
        infoColor: AppTheme.darkPrimary,
        borderRadius: AppTheme.radiusCard,
      ),
    ];
