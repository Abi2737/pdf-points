import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_points/core/providers/app_providers.dart';
import 'package:pdf_points/core/router/app_router.dart';
import 'package:pdf_points/core/ui/app_modal.dart';
import 'package:pdf_points/data/demo/demo_store.dart';
import 'package:pdf_points/domain/models/camp_models.dart';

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
}
