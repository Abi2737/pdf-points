import 'package:flutter_core_ui/flutter_core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_points/core/providers/app_providers.dart';
import 'package:pdf_points/core/router/app_router.dart';
import 'package:pdf_points/core/theme/app_theme.dart';
import 'package:pdf_points/core/ui/app_modal.dart';
import 'package:pdf_points/data/demo/demo_store.dart';
import 'package:pdf_points/domain/models/camp_models.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

import '../helpers/test_app_helpers.dart';

void main() {
  testWidgets(
    'AppModalFooterBar hides automatically while soft keyboard is open (viewInsets or mobile web resize) and reappears when closed',
    (tester) async {
      configureTestViewport(tester, mockPrefs: false);

      // 1. Native / iOS viewInsets reported on FlutterView (even inside Scaffold!)
      tester.view.viewInsets = const FakeViewPadding(bottom: 320);
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AppModalFooterBar(
              child: Text('SAVE_ACTION'),
            ),
          ),
        ),
      );
      expect(find.text('SAVE_ACTION'), findsNothing);

      // Keyboard closes -> footer reappears
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AppModalFooterBar(
              child: Text('SAVE_ACTION'),
            ),
          ),
        ),
      );
      expect(find.text('SAVE_ACTION'), findsOneWidget);

      // 2. Mobile web PWA resize-content mode (viewInsets == 0, height shrinks < 560 with TextField focused)
      tester.view.physicalSize = const Size(412, 470);
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                TextField(key: Key('kb_input'), autofocus: true),
                AppModalFooterBar(child: Text('SAVE_ACTION')),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('SAVE_ACTION'), findsNothing);

      // Unfocus -> footer reappears immediately
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      expect(find.text('SAVE_ACTION'), findsOneWidget);
    },
  );

  testWidgets(
    'ModalBackCoordinator: browser/PWA Back gesture closes open modals (including nested dialogs) without popping the background page',
    (tester) async {
      configureTestViewport(tester);

      final fakeBridge = FakeModalHistoryBridge();
      final store = LocalDemoStore();
      const adminUser = AppUser(
        uid: 'admin-1',
        role: UserRole.admin,
        firstName: 'Admin',
        lastName: 'Pdf',
        email: 'admin@example.com',
        active: true,
      );

      await pumpPdfPointsApp(
        tester,
        overrides: [
          firebaseReadyProvider.overrideWithValue(false),
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          currentUserProvider.overrideWith((ref) => Stream.value(adminUser)),
          demoStoreProvider.overrideWithValue(store),
          modalHistoryBridgeProvider.overrideWithValue(fakeBridge),
        ],
      );

      // Navigate into CampDetailScreen (/camps/camp-adulti-2027) -> 0 modal guards pushed for GoRoute pages
      await tester.tap(find.byKey(const Key('camp_card_camp-adulti-2027')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('edit_camp_btn')), findsOneWidget);
      expect(fakeBridge.activeTokens, isEmpty);

      // Open Edit Camp modal -> pushes 1 guard token
      await tester.tap(find.byKey(const Key('edit_camp_btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('edit_camp_name_input')), findsOneWidget);
      expect(fakeBridge.activeTokens.length, 1);

      // Open nested Delete confirmation dialog inside Edit Camp -> pushes 2nd guard token
      final deleteBtn = find.byKey(const Key('delete_camp_btn'));
      await tester.ensureVisible(deleteBtn);
      await tester.pumpAndSettle();
      await tester.tap(deleteBtn);
      await tester.pumpAndSettle();
      expect(find.text('Ștergi definitiv tabăra?'), findsOneWidget);
      expect(fakeBridge.activeTokens.length, 2);

      // Browser Back #1 -> closes ONLY Delete dialog; Edit Camp & CampDetailScreen stay open!
      fakeBridge.simulateBrowserBack();
      await tester.pumpAndSettle();
      expect(find.text('Ștergi definitiv tabăra?'), findsNothing);
      expect(find.byKey(const Key('edit_camp_name_input')), findsOneWidget);
      expect(fakeBridge.activeTokens.length, 1);

      // Browser Back #2 -> closes Edit Camp; CampDetailScreen remains open (NOT popped to SelectCampScreen!)
      fakeBridge.simulateBrowserBack();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('edit_camp_name_input')), findsNothing);
      expect(find.byKey(const Key('edit_camp_btn')), findsOneWidget);
      expect(fakeBridge.activeTokens, isEmpty);

      // Open Edit Camp again and close via X button -> programmatically pops guard token cleanly
      await tester.tap(find.byKey(const Key('edit_camp_btn')));
      await tester.pumpAndSettle();
      expect(fakeBridge.activeTokens.length, 1);
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
      expect(fakeBridge.activeTokens, isEmpty);
      expect(find.byKey(const Key('edit_camp_btn')), findsOneWidget);
    },
  );

  testWidgets(
    'FAB on GroupScreen and SelectCampScreen stays strictly above FloatingGlassDock with Android/iOS bottom gesture inset',
    (WidgetTester tester) async {
      configureTestViewport(tester, size: const Size(412, 915));
      tester.view.padding = const FakeViewPadding(bottom: 34);
      tester.view.viewPadding = const FakeViewPadding(bottom: 34);

      final store = LocalDemoStore();
      await pumpPdfPointsApp(
        tester,
        overrides: [
          firebaseReadyProvider.overrideWithValue(false),
          isDemoModeProvider.overrideWith((ref) => true),
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          demoStoreProvider.overrideWithValue(store),
        ],
      );

      // On SelectCampScreen: Join With Code FAB sits strictly above FloatingGlassDock
      final dockRect1 = tester.getRect(find.byKey(const Key('floating_nav_dock')));
      final campsFabRect = tester.getRect(find.byKey(const Key('fab_join_with_code')));
      expect(campsFabRect.bottom, lessThanOrEqualTo(dockRect1.top - 12));

      // Open camp -> GroupScreen: Add Lift FAB sits strictly above FloatingGlassDock
      await tester.tap(find.byKey(const Key('camp_card_camp-adulti-2027')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open_camp_in_group_btn')));
      await tester.pumpAndSettle();

      final dockRect2 = tester.getRect(find.byKey(const Key('floating_nav_dock')));
      final liftFabRect = tester.getRect(find.byKey(const Key('open_add_lift_btn')));
      expect(liftFabRect.bottom, lessThanOrEqualTo(dockRect2.top - 12));
    },
  );

  testWidgets(
    'WoltModalSheet uses transparent surfaceTint, compact single-SafeArea footer, and AddStudentSheet validates names & phone like Register',
    (WidgetTester tester) async {
      configureTestViewport(tester, size: const Size(412, 915));
      tester.view.padding = const FakeViewPadding(bottom: 34);
      tester.view.viewPadding = const FakeViewPadding(bottom: 34);

      // Verify theme eliminates M3 surface tint clash between modal body and footer
      final lightWolt =
          AppTheme.light().extension<WoltModalSheetThemeData>();
      final darkWolt =
          AppTheme.dark().extension<WoltModalSheetThemeData>();
      expect(lightWolt?.surfaceTintColor, Colors.transparent);
      expect(lightWolt?.backgroundColor, Colors.white);
      expect(darkWolt?.surfaceTintColor, Colors.transparent);
      expect(darkWolt?.backgroundColor, AppTheme.darkSurface);

      final store = LocalDemoStore();
      await pumpPdfPointsApp(
        tester,
        overrides: [
          firebaseReadyProvider.overrideWithValue(false),
          isDemoModeProvider.overrideWith((ref) => true),
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          demoStoreProvider.overrideWithValue(store),
        ],
      );

      // Navigate into GroupScreen
      await tester.tap(find.byKey(const Key('camp_card_camp-adulti-2027')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open_camp_in_group_btn')));
      await tester.pumpAndSettle();

      // Verify consistent Add Student button icon (no duplicate "+" in text)
      expect(
        find.descendant(
          of: find.byKey(const Key('open_add_student_btn')),
          matching: find.byIcon(Icons.person_add_alt_1_outlined),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('open_add_student_btn')),
          matching: find.text('Elev'),
        ),
        findsOneWidget,
      );

      // Open Add Student -> verify matching icon and no leading "+" on Page 0 button
      await tester.tap(find.byKey(const Key('open_add_student_btn')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('open_add_missing_student_btn')),
          matching: find.byIcon(Icons.person_add_alt_1_outlined),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('+ Adaugă elev'), findsNothing);
      await tester.tap(find.byKey(const Key('open_add_missing_student_btn')));
      await tester.pumpAndSettle();

      // Unfocus keyboard simulation so footer is visible
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();

      // Footer must NOT have double bottom safe-area bloat and must NOT overlap Notes field
      final footerRect = tester.getRect(find.byType(AppModalFooterBar));
      final notesRect = tester.getRect(find.byKey(const Key('new_student_comment')));
      expect(footerRect.height, lessThanOrEqualTo(84));
      expect(notesRect.bottom, lessThanOrEqualTo(footerRect.top - 8));

      // Enter invalid 1-letter names ("A", "A") and 9-digit RO phone ("075156668")
      await tester.enterText(find.byKey(const Key('new_student_first_name')), 'A');
      await tester.enterText(find.byKey(const Key('new_student_last_name')), 'A');
      await tester.enterText(find.byKey(const Key('new_student_phone')), '075156668');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();

      expect(find.text('Minim 2 litere'), findsNWidgets(2));
      expect(find.textContaining('10 cifre'), findsOneWidget);
      final saveDisabled = tester.widget<FilledButton>(
        find.byKey(const Key('save_missing_student_btn')),
      );
      expect(saveDisabled.onPressed, isNull);

      // Fix inputs with valid names + valid 10-digit phone -> Save enables
      await tester.enterText(find.byKey(const Key('new_student_first_name')), 'Andrei');
      await tester.enterText(find.byKey(const Key('new_student_last_name')), 'Popescu');
      await tester.enterText(find.byKey(const Key('new_student_phone')), '0751566680');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();

      expect(find.text('Minim 2 litere'), findsNothing);
      expect(find.textContaining('10 cifre'), findsNothing);
      final saveEnabled = tester.widget<FilledButton>(
        find.byKey(const Key('save_missing_student_btn')),
      );
      expect(saveEnabled.onPressed, isNotNull);
    },
  );

  testWidgets(
    'JoinCampCodeDialog validates invite code format client-side via FormValidators',
    (WidgetTester tester) async {
      configureTestViewport(tester);
      final store = LocalDemoStore();
      await pumpPdfPointsApp(
        tester,
        overrides: [
          firebaseReadyProvider.overrideWithValue(false),
          isDemoModeProvider.overrideWith((ref) => true),
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          demoStoreProvider.overrideWithValue(store),
        ],
      );

      await tester.tap(find.byKey(const Key('fab_join_with_code')));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('join_camp_code_input')), 'ab');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm_join_camp_code_btn')));
      await tester.pumpAndSettle();

      expect(find.textContaining('3'), findsWidgets);
    },
  );

  testWidgets(
    'AppSnackBarHost renders themed floating notifications above FloatingGlassDock and FABs',
    (WidgetTester tester) async {
      configureTestViewport(tester, size: const Size(412, 915));
      tester.view.padding = const FakeViewPadding(bottom: 34);
      tester.view.viewPadding = const FakeViewPadding(bottom: 34);

      expect(AppTheme.light().extension<CoreUiTheme>(), isNotNull);
      expect(AppTheme.dark().extension<CoreUiTheme>(), isNotNull);
      expect(AppTheme.light().extension<AppSnackBarTheme>(), isNotNull);
      expect(AppTheme.dark().extension<AppSnackBarTheme>(), isNotNull);

      final store = LocalDemoStore();
      await pumpPdfPointsApp(
        tester,
        overrides: [
          firebaseReadyProvider.overrideWithValue(false),
          isDemoModeProvider.overrideWith((ref) => true),
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          demoStoreProvider.overrideWithValue(store),
        ],
      );

      AppSnackBar.instance.showSuccess('Test floating notification');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Test floating notification'), findsOneWidget);
      final snackRect = tester.getRect(find.text('Test floating notification'));
      final fabRect = tester.getRect(find.byKey(const Key('fab_join_with_code')));
      expect(snackRect.bottom, lessThanOrEqualTo(fabRect.top));
    },
  );
}
