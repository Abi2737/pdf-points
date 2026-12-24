import 'package:flutter/material.dart';
import 'package:flutter_core_ui/flutter_core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_points/app.dart';
import 'package:pdf_points/core/l10n/app_lang.dart';
import 'package:pdf_points/core/providers/app_providers.dart';
import 'package:pdf_points/core/providers/tracking_controller.dart';
import 'package:pdf_points/core/router/widgets/floating_glass_dock.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app_helpers.dart';
import '../helpers/ui_snapshot_helper.dart';

/// Automated Layer 1 UI Layout, Geometry, Localization & Visual Snapshot Matrix.
///
/// Always runs deterministically in `flutter test` & CI (zero flaky golden diffs).
/// Pass `--dart-define=SAVE_UI_SNAPSHOTS=true` locally to export crisp PNGs into
/// gitignored `test/_visual_snapshots/` for AI / human visual inspection.
void main() {
  setUpAll(() async {
    await ensureRealFontsLoadedForSnapshots();
  });

  List<Override> demoOverrides() => [
        firebaseReadyProvider.overrideWithValue(false),
        isDemoModeProvider.overrideWith((ref) => true),
        isOnlineProvider.overrideWith((ref) => Stream.value(true)),
        mapTileProviderProvider.overrideWithValue(TransparentTileProvider()),
        forceSimulatedGpsProvider.overrideWithValue(true),
      ];

  Future<GlobalKey> pumpMatrixApp(
    WidgetTester tester, {
    required Size size,
    FakeViewPadding? padding,
    double textScale = 1.0,
    bool darkMode = false,
    AppLang lang = AppLang.ro,
  }) async {
    SharedPreferences.setMockInitialValues({
      'pdf_points_lang': lang.code,
      'pdf_points_theme': darkMode ? 'dark' : 'light',
    });
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    tester.view.padding =
        padding ?? const FakeViewPadding(top: 40, bottom: 24);
    tester.view.viewPadding =
        padding ?? const FakeViewPadding(top: 40, bottom: 24);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;

    addTearDown(() async {
      AppSnackBar.instance.clear();
      await tester.pump(const Duration(milliseconds: 250));
      tester.platformDispatcher.clearTextScaleFactorTestValue();
      tester.view.reset();
    });

    final boundaryKey = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundaryKey,
        child: ProviderScope(
          overrides: demoOverrides(),
          child: const PdfPointsApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return boundaryKey;
  }

  testWidgets(
    'Edge-to-edge 412x915 EN Light: D1/Total D1 labels, FAB strictly above Dock, SnackBar strictly above FAB',
    (tester) async {
      final boundaryKey = await pumpMatrixApp(
        tester,
        size: const Size(412, 915),
        lang: AppLang.en,
        darkMode: false,
      );

      // Open Adult Ski camp -> GroupScreen
      await tester.tap(find.byKey(const Key('camp_card_camp-adulti-2027')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open_camp_in_group_btn')));
      await tester.pumpAndSettle();

      // English day chips & total label must use D1, never Romanian Z1
      expect(find.textContaining('D1 ·'), findsOneWidget);
      expect(find.text('TOTAL D1'), findsOneWidget);
      expect(find.textContaining('Z1 ·'), findsNothing);
      expect(find.text('TOTAL Z1'), findsNothing);

      // Geometry: Add Lift FAB must sit strictly above FloatingGlassDock
      final fabRect = tester.getRect(find.byKey(const Key('open_add_lift_btn')));
      final dockRect = tester.getRect(find.byType(FloatingGlassDock));
      expect(
        fabRect.bottom,
        lessThanOrEqualTo(dockRect.top),
        reason: 'FAB must never overlap FloatingGlassDock on edge-to-edge displays',
      );

      await captureUiSnapshot(tester, boundaryKey, '01_group_en_light');

      // Save a lift -> verify AppSnackBar floats cleanly ABOVE the FAB with Undo
      await tester.tap(find.byKey(const Key('open_add_lift_btn')));
      await tester.pumpAndSettle();
      await captureUiSnapshot(tester, boundaryKey, '02_add_lift_modal_en');

      await tester.tap(find.byKey(const Key('add_lift_next_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('save_lift_btn')));
      await tester.pumpAndSettle();

      final snackFinder = find.byKey(const ValueKey('app_snackbar_dismissible'));
      expect(snackFinder, findsOneWidget);
      expect(find.text('Undo'), findsOneWidget);

      final snackRect = tester.getRect(snackFinder);
      expect(
        snackRect.bottom,
        lessThanOrEqualTo(fabRect.top),
        reason: 'AppSnackBar must float strictly above the Add Lift FAB',
      );

      await captureUiSnapshot(
        tester,
        boundaryKey,
        '03_group_en_snackbar_above_fab',
      );

      // Dismiss SnackBar cleanly before teardown
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'Small 360x780 phone + 1.3x large text + Dark Mode RO: zero overflow across Group, Settings, Lift Points, and modal with keyboard',
    (tester) async {
      final boundaryKey = await pumpMatrixApp(
        tester,
        size: const Size(360, 780),
        textScale: 1.3,
        lang: AppLang.ro,
        darkMode: true,
      );

      // 1. Open Adult Ski camp -> GroupScreen (RO uses Z1 / TOTAL Z1)
      await tester.tap(find.byKey(const Key('camp_card_camp-adulti-2027')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open_camp_in_group_btn')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Z1 ·'), findsOneWidget);

      // Geometry check still holds on small 360px screen with 1.3x font scale
      final fabRect = tester.getRect(find.byKey(const Key('open_add_lift_btn')));
      final dockRect = tester.getRect(find.byType(FloatingGlassDock));
      expect(fabRect.bottom, lessThanOrEqualTo(dockRect.top));

      await captureUiSnapshot(
        tester,
        boundaryKey,
        '04_group_ro_dark_360_13x',
      );

      // 2. Open Add Student -> New Student modal on 360px + 1.3x text scale
      await tester.tap(find.byKey(const Key('open_add_student_btn')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const Key('open_add_missing_student_btn')),
      );
      await tester.tap(find.byKey(const Key('open_add_missing_student_btn')));
      await tester.pumpAndSettle();

      // Sticky Save button must be visible and fit cleanly inside the 360x780 viewport
      expect(
        find.byKey(const Key('save_missing_student_btn')),
        findsOneWidget,
      );
      final saveBtnRect =
          tester.getRect(find.byKey(const Key('save_missing_student_btn')));
      expect(saveBtnRect.bottom, lessThanOrEqualTo(780));

      // Simulate 280px soft keyboard open -> verify form stays overflow-free
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      await tester.pumpAndSettle();
      await captureUiSnapshot(
        tester,
        boundaryKey,
        '05_add_student_dark_keyboard',
      );

      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.close).last);
      await tester.pumpAndSettle();

      // 3. SettingsScreen (active camp + Slope & Tariffs card) -> zero overflow
      await tester.tap(find.text('Setări'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('settings_lift_points_btn')), findsOneWidget);
      await captureUiSnapshot(
        tester,
        boundaryKey,
        '06_settings_ro_dark_360_13x',
      );

      // 4. LiftPointsScreen -> zero overflow at 360px + 1.3x text scale
      await tester.tap(find.byKey(const Key('settings_lift_points_btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('lift_points_summary_title')), findsOneWidget);
      await captureUiSnapshot(
        tester,
        boundaryKey,
        '07_lift_points_ro_dark_360_13x',
      );
    },
  );
}
