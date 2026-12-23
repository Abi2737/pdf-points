import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_points/core/providers/app_providers.dart';
import 'package:pdf_points/data/demo/demo_camp_repository.dart';
import 'package:pdf_points/data/demo/demo_seed_data.dart';
import 'package:pdf_points/data/demo/demo_store.dart';
import 'package:pdf_points/data/demo/demo_user_admin_repository.dart';
import 'package:pdf_points/domain/models/camp_models.dart';

import '../../helpers/test_app_helpers.dart';

void main() {
  testWidgets(
    'ManageUsersScreen: full page with Pending, Active, dynamic Blocked tab (Unblock & Delete with Auth warning) and non-wrapping PendingRequestsCard buttons on 320px width',
    (tester) async {
      // Narrow 320px phone width to verify zero mid-word wrapping on Reject / Block buttons
      configureTestViewport(tester, size: const Size(320, 840));

      final store = LocalDemoStore();
      const adminUser = AppUser(
        uid: 'admin-1',
        role: UserRole.admin,
        firstName: 'Admin',
        lastName: 'Pdf',
        email: 'admin@example.com',
        active: true,
      );
      const pendingInstr = AppUser(
        uid: 'u-pend-1',
        role: UserRole.instructor,
        firstName: 'Mihai',
        lastName: 'Popa',
        email: 'mihai@example.com',
        phone: '+40722111000',
        active: false,
        requestedCampId: 'camp-adulti-2027',
        requestedCampName: 'Schi Adulți 1 — Poiana Brașov',
        requestedJoinCode: 'pdfiarna',
      );
      const blocked1 = AppUser(
        uid: 'u-blk-1',
        role: UserRole.instructor,
        firstName: 'Bloc',
        lastName: 'Unu',
        email: 'bloc1@example.com',
        active: false,
        blocked: true,
      );
      const blocked2 = AppUser(
        uid: 'u-blk-2',
        role: UserRole.instructor,
        firstName: 'Bloc',
        lastName: 'Doi',
        email: 'bloc2@example.com',
        active: false,
        blocked: true,
      );
      store.setPendingUsersForTesting([pendingInstr, blocked1, blocked2]);

      await pumpPdfPointsApp(
        tester,
        overrides: [
          firebaseReadyProvider.overrideWithValue(false),
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          currentUserProvider.overrideWith((ref) => Stream.value(adminUser)),
          demoStoreProvider.overrideWithValue(store),
        ],
      );

      // Navigate to Settings tab -> open dedicated ManageUsersScreen page
      await tester.tap(find.byIcon(Icons.settings_outlined));
      await tester.pumpAndSettle();

      final manageTile = find.byKey(const Key('admin_manage_users_btn'));
      final settingsScrollable = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .last;
      await tester.scrollUntilVisible(
        manageTile,
        200,
        scrollable: settingsScrollable,
      );
      await tester.pumpAndSettle();
      await tester.tap(manageTile);
      await tester.pumpAndSettle();

      // Verify full-page ManageUsersScreen with all 3 tabs
      expect(find.byKey(const Key('manage_users_search_input')), findsOneWidget);
      expect(find.byKey(const Key('users_tab_pending')), findsOneWidget);
      expect(find.byKey(const Key('users_tab_active')), findsOneWidget);
      expect(find.byKey(const Key('users_tab_blocked')), findsOneWidget);

      // Pending tab is selected by default when pending requests exist; Approve sits ABOVE Reject & Block
      final approveBtn = find.byKey(const Key('approve_pending_u-pend-1'));
      final rejectBtn = find.byKey(const Key('reject_pending_u-pend-1'));
      final blockBtn = find.byKey(const Key('block_pending_u-pend-1'));
      expect(approveBtn, findsOneWidget);
      expect(rejectBtn, findsOneWidget);
      expect(blockBtn, findsOneWidget);
      expect(
        tester.getTopLeft(rejectBtn).dy,
        greaterThan(tester.getTopLeft(approveBtn).dy),
      );
      expect(
        (tester.getTopLeft(rejectBtn).dy - tester.getTopLeft(blockBtn).dy).abs(),
        lessThan(2.0),
      );

      // Switch to Blocked tab -> verify both blocked accounts appear
      await tester.ensureVisible(find.byKey(const Key('users_tab_blocked')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('users_tab_blocked')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('blocked_user_card_u-blk-1')), findsOneWidget);
      expect(find.byKey(const Key('blocked_user_card_u-blk-2')), findsOneWidget);

      // Unblock u-blk-1 (mandatory confirmation modal)
      await tester.tap(find.byKey(const Key('unblock_user_u-blk-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm_unblock_user_btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('blocked_user_card_u-blk-1')), findsNothing);
      expect(find.byKey(const Key('blocked_user_card_u-blk-2')), findsOneWidget);

      // Delete u-blk-2 profile (mandatory confirmation modal mentioning Firebase Auth)
      await tester.tap(find.byKey(const Key('delete_blocked_user_u-blk-2')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Firebase Auth'), findsOneWidget);
      await tester.tap(find.byKey(const Key('confirm_delete_blocked_user_btn')));
      await tester.pumpAndSettle();

      // With 0 blocked accounts left, the Blocked tab disappears dynamically!
      expect(find.byKey(const Key('users_tab_blocked')), findsNothing);
    },
  );

  testWidgets(
    'Deactivated accounts: dynamic Deactivated tab with scrollable 4-tab bar, PendingActivationScreen amber card, and CampDetailScreen warning icon + quick Reactivate popup',
    (tester) async {
      configureTestViewport(tester, size: const Size(360, 840));

      // Part 1: Deactivated user sees amber deactivated screen without camp code input
      const deactivatedSelf = AppUser(
        uid: 'u-deact-self',
        role: UserRole.instructor,
        firstName: 'Dana',
        lastName: 'Test',
        email: 'dana@example.com',
        active: false,
        deactivated: true,
        deactivatedByName: 'Admin Pdf',
      );
      await pumpPdfPointsApp(
        tester,
        scopeKey: const ValueKey('deactivated_self_scope'),
        overrides: [
          firebaseReadyProvider.overrideWithValue(false),
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          currentUserProvider.overrideWith(
            (ref) => Stream.value(deactivatedSelf),
          ),
        ],
      );
      expect(find.byKey(const Key('pending_deactivated_card')), findsOneWidget);
      expect(find.byKey(const Key('camp_invite_code_input')), findsNothing);

      // Part 2: Admin views 4 dynamic tabs (Pending, Active, Deactivated, Blocked) + warning badge in CampDetailScreen
      final store = LocalDemoStore();
      const adminUser = AppUser(
        uid: 'admin-1',
        role: UserRole.admin,
        firstName: 'Admin',
        lastName: 'Pdf',
        email: 'admin@example.com',
        active: true,
      );
      const pendingUser = AppUser(
        uid: 'u-p1',
        role: UserRole.instructor,
        firstName: 'Radu',
        lastName: 'Nou',
        email: 'radu@example.com',
        active: false,
        requestedCampId: 'camp-adulti-2027',
        requestedCampName: 'Schi Adulți 1 — Poiana Brașov',
      );
      const blockedUser = AppUser(
        uid: 'u-b1',
        role: UserRole.instructor,
        firstName: 'Bloc',
        lastName: 'User',
        email: 'bloc@example.com',
        active: false,
        blocked: true,
      );
      // Deactivate kDemoInstructorUser ('instr-alex') who is enrolled in camp-adulti-2027
      store.setPendingUsersForTesting([pendingUser, blockedUser]);
      await LocalDemoUserAdminRepository(store).setUserActiveStatus(
        uid: kDemoInstructorUser.uid,
        active: false,
        actor: adminUser,
      );

      // Direct enrollment must reject deactivated user
      await expectLater(
        LocalDemoCampRepository(store).submitCampVerificationRequest(
          joinCode: 'pdfiarna',
          user: deactivatedSelf,
        ),
        throwsA(isA<FormatException>()),
      );

      await pumpPdfPointsApp(
        tester,
        scopeKey: const ValueKey('admin_deactivated_flow_scope'),
        overrides: [
          firebaseReadyProvider.overrideWithValue(false),
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          currentUserProvider.overrideWith((ref) => Stream.value(adminUser)),
          demoStoreProvider.overrideWithValue(store),
        ],
      );

      // Open Settings -> ManageUsersScreen -> verify 4 tabs inside horizontal scrollable bar
      await tester.tap(find.byIcon(Icons.settings_outlined));
      await tester.pumpAndSettle();
      final manageTile = find.byKey(const Key('admin_manage_users_btn'));
      final settingsScrollable = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .last;
      await tester.scrollUntilVisible(
        manageTile,
        200,
        scrollable: settingsScrollable,
      );
      await tester.pumpAndSettle();
      await tester.tap(manageTile);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('manage_users_tabs_scroll')), findsOneWidget);
      expect(find.byKey(const Key('users_tab_pending')), findsOneWidget);
      expect(find.byKey(const Key('users_tab_active')), findsOneWidget);
      expect(find.byKey(const Key('users_tab_deactivated')), findsOneWidget);
      expect(find.byKey(const Key('users_tab_blocked')), findsOneWidget);

      // Open Deactivated tab -> verify instr-alex card is visible
      await tester.ensureVisible(find.byKey(const Key('users_tab_deactivated')));
      await tester.tap(find.byKey(const Key('users_tab_deactivated')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('deactivated_user_card_instr-alex')),
        findsOneWidget,
      );

      // Go back, open CampDetailScreen for camp-adulti-2027 -> verify yellow warning icon next to Alex Munteanu
      await tester.tap(find.byKey(const Key('manage_users_back_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.terrain_outlined));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Schi Adulți 1 — Poiana Brașov'));
      await tester.pumpAndSettle();

      final warningBtn = find.byKey(const Key('account_status_warning_instr-alex')).first;
      await tester.scrollUntilVisible(
        warningBtn,
        250,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      expect(warningBtn, findsOneWidget);

      // Tap warning icon -> popup explains deactivated status + Admin can Reactivate directly
      await tester.tap(warningBtn);
      await tester.pumpAndSettle();
      expect(find.text('Cont dezactivat'), findsOneWidget);
      expect(find.byKey(const Key('popup_reactivate_user_btn')), findsOneWidget);

      await tester.tap(find.byKey(const Key('popup_reactivate_user_btn')));
      await tester.pumpAndSettle();

      // Warning icon disappears live after reactivation!
      expect(
        find.byKey(const Key('account_status_warning_instr-alex')),
        findsNothing,
      );
    },
  );

  testWidgets(
    'ManageUsersScreen: 3 tabs (Pending, Active, Deactivated) render equal-width edge-to-edge on standard 412px phone',
    (tester) async {
      configureTestViewport(tester);

      final store = LocalDemoStore();
      const adminUser = AppUser(
        uid: 'admin-1',
        role: UserRole.admin,
        firstName: 'Admin',
        lastName: 'Pdf',
        email: 'admin@example.com',
        active: true,
      );
      await LocalDemoUserAdminRepository(store).setUserActiveStatus(
        uid: kDemoInstructorUser.uid,
        active: false,
        actor: adminUser,
      );

      await pumpPdfPointsApp(
        tester,
        overrides: [
          firebaseReadyProvider.overrideWithValue(false),
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          currentUserProvider.overrideWith((ref) => Stream.value(adminUser)),
          demoStoreProvider.overrideWithValue(store),
        ],
      );

      await tester.tap(find.byIcon(Icons.settings_outlined));
      await tester.pumpAndSettle();
      final manageTile = find.byKey(const Key('admin_manage_users_btn'));
      final settingsScrollable = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .last;
      await tester.scrollUntilVisible(
        manageTile,
        200,
        scrollable: settingsScrollable,
      );
      await tester.pumpAndSettle();
      await tester.tap(manageTile);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('manage_users_tabs_equal')), findsOneWidget);
      expect(find.byKey(const Key('manage_users_tabs_scroll')), findsNothing);
      final wPending =
          tester.getSize(find.byKey(const Key('users_tab_pending'))).width;
      final wActive =
          tester.getSize(find.byKey(const Key('users_tab_active'))).width;
      final wDeact =
          tester.getSize(find.byKey(const Key('users_tab_deactivated'))).width;
      expect((wPending - wActive).abs(), lessThan(1.0));
      expect((wActive - wDeact).abs(), lessThan(1.0));
    },
  );
}
