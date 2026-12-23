import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_points/core/providers/app_providers.dart';
import 'package:pdf_points/core/providers/tracking_controller.dart';
import 'package:pdf_points/data/demo/demo_camp_repository.dart';
import 'package:pdf_points/data/demo/demo_group_lift_repository.dart';
import 'package:pdf_points/data/demo/demo_store.dart';
import 'package:pdf_points/domain/models/camp_models.dart';

import '../../helpers/test_app_helpers.dart';

void main() {
  testWidgets(
    'Pending camp requests: live dock badge, Camps banner & pill, CampDetail section, delete confirmation, and 1-tap approval',
    (tester) async {
      configureTestViewport(tester);

      final demoStore = LocalDemoStore();
      demoStore.setPendingUsersForTesting(const [
        // Valid camp-linked pending request (MUST be visible)
        AppUser(
          uid: 'u-pending-valid',
          role: UserRole.instructor,
          firstName: 'Vlad',
          lastName: 'Dumitru',
          email: 'vlad@example.com',
          phone: '0711222333',
          active: false,
          requestedCampId: 'camp-adulti-2027',
          requestedCampName: 'Tabără Adulți — Poiana Brașov',
          requestedJoinCode: 'pdf2027',
        ),
        // Unlinked spam account without camp code (MUST stay invisible in mobile!)
        AppUser(
          uid: 'u-spam-unlinked',
          role: UserRole.instructor,
          firstName: 'Random',
          lastName: 'Stranger',
          email: 'stranger@example.com',
          active: false,
        ),
      ]);

      const adminUser = AppUser(
        uid: 'admin-test',
        role: UserRole.admin,
        firstName: 'Admin',
        lastName: 'Test',
        email: 'admin@example.com',
        active: true,
      );

      await pumpPdfPointsApp(
        tester,
        overrides: [
          firebaseReadyProvider.overrideWithValue(false),
          isDemoModeProvider.overrideWith((ref) => true),
          demoStoreProvider.overrideWithValue(demoStore),
          currentUserProvider.overrideWith((ref) => Stream.value(adminUser)),
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          mapTileProviderProvider.overrideWithValue(TransparentTileProvider()),
        ],
      );

      // 1. Live numeric badge on Setări tab in Floating Glass Dock shows "1" (unlinked spam excluded!)
      expect(find.byKey(const Key('pending_requests_nav_badge')), findsOneWidget);
      expect(find.text('Random Stranger'), findsNothing);

      // 2. Camps screen shows top summary banner + amber pill on camp-adulti-2027
      expect(find.byKey(const Key('camps_pending_banner')), findsOneWidget);
      expect(
        find.byKey(const Key('camp_pending_pill_camp-adulti-2027')),
        findsOneWidget,
      );

      // 3. Tap camp card -> CampDetailScreen shows "Instructori în așteptare (1)"
      await tester.tap(find.byKey(const Key('camp_card_camp-adulti-2027')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('camp_pending_requests_section')), findsOneWidget);
      expect(find.text('Vlad Dumitru'), findsOneWidget);

      // 4. Reject and Admin Block both require confirmation modals
      await tester.ensureVisible(
        find.byKey(const Key('reject_pending_u-pending-valid')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('reject_pending_u-pending-valid')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('confirm_reject_pending_btn')), findsOneWidget);
      await tester.tap(find.text('Anulează'));
      await tester.pumpAndSettle();
      expect(find.text('Vlad Dumitru'), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const Key('block_pending_u-pending-valid')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('block_pending_u-pending-valid')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('confirm_block_pending_btn')), findsOneWidget);
      await tester.tap(find.text('Anulează'));
      await tester.pumpAndSettle();
      expect(find.text('Vlad Dumitru'), findsOneWidget);

      // 5. Switch to Settings tab -> approve directly -> card & dock badge disappear!
      await tester.tap(find.byKey(const Key('nav_tab_3')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('settings_pending_requests_card')), findsOneWidget);
      await tester.tap(find.byKey(const Key('approve_pending_u-pending-valid')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('settings_pending_requests_card')), findsNothing);
      expect(find.byKey(const Key('pending_requests_nav_badge')), findsNothing);
    },
  );

  testWidgets(
    'Create & Edit Camp modals use AlpineDropdownField, v1 Start/End dates, and hide invite expiry & web pricing',
    (tester) async {
      configureTestViewport(tester);

      const campManagerUser = AppUser(
        uid: 'mgr-test',
        role: UserRole.campManager,
        firstName: 'Radu',
        lastName: 'Manager',
        email: 'mgr@example.com',
        active: true,
      );

      await pumpPdfPointsApp(
        tester,
        overrides: [
          firebaseReadyProvider.overrideWithValue(false),
          isDemoModeProvider.overrideWith((ref) => true),
          currentUserProvider.overrideWith((ref) => Stream.value(campManagerUser)),
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          mapTileProviderProvider.overrideWithValue(TransparentTileProvider()),
        ],
      );

      // Open Create New Camp modal via Expandable FAB
      await tester.tap(find.byKey(const Key('add_camp_expand_fab')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('fab_create_manual')));
      await tester.pumpAndSettle();

      // Confirm Start date & End date rows exist (v1 4-ski-day default with dd.MM format), and removed fields are gone
      expect(find.byKey(const Key('camp_start_date_row')), findsOneWidget);
      expect(find.byKey(const Key('camp_end_date_row')), findsOneWidget);
      expect(
        find.textContaining(RegExp(r'4 zile de schi \(\d{2}\.\d{2} → \d{2}\.\d{2}\)')),
        findsOneWidget,
      );
      expect(find.text('Expirare cod invitație'), findsNothing);
      expect(find.text('Preț/pct Adulți (RON)'), findsNothing);
      expect(find.text('Preț/pct Copii (RON)'), findsNothing);
      expect(find.text('Zile de schi'), findsNothing);

      // Test AlpineDropdownField selection for Camp type
      await tester.tap(find.byKey(const Key('create_camp_type_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ski de Tură (Multi-locație)').last);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('create_camp_type_dropdown')),
          matching: find.text('Ski de Tură (Multi-locație)'),
        ),
        findsOneWidget,
      );

      // Fill lowercase name -> auto-capitalizes first letter ("tura de test 2027" -> "Tura de test 2027")
      await tester.enterText(
        find.byKey(const Key('create_camp_name_input')),
        'tura de test 2027',
      );
      await tester.pumpAndSettle();
      final nameField = tester.widget<TextField>(
        find.byKey(const Key('create_camp_name_input')),
      );
      expect(nameField.controller!.text, 'Tura de test 2027');

      // Clear auto-generated invite code via trailing button, then type a custom code
      expect(find.byKey(const Key('clear_create_camp_code_btn')), findsOneWidget);
      await tester.tap(find.byKey(const Key('clear_create_camp_code_btn')));
      await tester.pumpAndSettle();
      final createCodeField = tester.widget<TextField>(
        find.byKey(const Key('create_camp_code_input')),
      );
      expect(createCodeField.controller!.text, isEmpty);
      expect(find.byKey(const Key('clear_create_camp_code_btn')), findsNothing);
      await tester.enterText(
        find.byKey(const Key('create_camp_code_input')),
        'tura2027',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('confirm_create_manual_camp_btn')));
      await tester.pumpAndSettle();

      // Open created camp detail screen -> verify pricing tiles & invite expiry are absent
      await tester.tap(find.text('Tura de test 2027'));
      await tester.pumpAndSettle();
      expect(find.text('Preț/pct Adulți'), findsNothing);
      expect(find.text('Preț/pct Copii'), findsNothing);
      expect(find.textContaining('Expiră:'), findsNothing);

      // Open Edit Camp sheet -> verify AlpineDropdownField (type), Lock Camp switch (replaces status dropdown), Start/End date rows, and invite code clear button
      await tester.tap(find.byKey(const Key('edit_camp_btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('edit_camp_type_dropdown')), findsOneWidget);
      expect(find.byKey(const Key('edit_camp_status_dropdown')), findsNothing);
      expect(find.byKey(const Key('edit_camp_locked_switch')), findsOneWidget);
      expect(find.byKey(const Key('camp_start_date_row')), findsOneWidget);
      expect(find.byKey(const Key('camp_end_date_row')), findsOneWidget);
      expect(find.byKey(const Key('clear_edit_camp_code_btn')), findsOneWidget);
      await tester.tap(find.byKey(const Key('clear_edit_camp_code_btn')));
      await tester.pumpAndSettle();
      final editCodeField = tester.widget<TextField>(
        find.byKey(const Key('edit_camp_code_input')),
      );
      expect(editCodeField.controller!.text, isEmpty);
      expect(find.text('Expirare cod invitație'), findsNothing);
      expect(find.text('Preț/pct Adulți (RON)'), findsNothing);
      expect(find.text('Preț/pct Copii (RON)'), findsNothing);

      // Close modal cleanly before teardown
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'CampDetailScreen: compact ski-days summary replaces ISO chips & Direct Instructor Enrollment toggle works end-to-end',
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

      await pumpPdfPointsApp(
        tester,
        overrides: [
          firebaseReadyProvider.overrideWithValue(false),
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          currentUserProvider.overrideWith((ref) => Stream.value(adminUser)),
          demoStoreProvider.overrideWithValue(store),
        ],
      );

      // Open Create Camp modal -> direct join toggle defaults to OFF, toggle ON and create
      await tester.tap(find.byKey(const Key('add_camp_expand_fab')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('fab_create_manual')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('create_camp_name_input')),
        'Tabara Directa',
      );
      await tester.pumpAndSettle();

      final createSwitchFinder =
          find.byKey(const Key('create_camp_direct_join_switch'));
      await tester.ensureVisible(createSwitchFinder);
      await tester.pumpAndSettle();
      expect(
        tester.widget<SwitchListTile>(createSwitchFinder).value,
        isFalse,
      );
      await tester.tap(createSwitchFinder);
      await tester.pumpAndSettle();
      expect(
        tester.widget<SwitchListTile>(createSwitchFinder).value,
        isTrue,
      );

      await tester.tap(find.byKey(const Key('confirm_create_manual_camp_btn')));
      await tester.pumpAndSettle();

      // Open the created camp detail screen
      await tester.tap(find.text('Tabara Directa'));
      await tester.pumpAndSettle();

      // Verify compact ski-days summary is shown and direct-join badge appears
      expect(
        find.byKey(const Key('camp_detail_ski_days_summary')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('camp_detail_direct_join_badge')),
        findsOneWidget,
      );

      // Verify direct enrollment via repo auto-approves immediately for this camp's invite code
      const newInstr = AppUser(
        uid: 'u-direct-1',
        role: UserRole.instructor,
        firstName: 'Elena',
        lastName: 'Direct',
        email: 'elena.direct@example.com',
        active: false,
      );
      final campRepo = LocalDemoCampRepository(store);
      final groupLiftRepo = LocalDemoGroupLiftRepository(store);
      final joinRes = await campRepo.submitCampVerificationRequest(
        joinCode: 'tabara-directa',
        user: newInstr,
      );
      expect(joinRes.autoApproved, isTrue);

      // Verify default camp (allowDirectInstructorJoin: false) still requires manual approval
      final manualRes = await campRepo.submitCampVerificationRequest(
        joinCode: 'pdfiarna',
        user: newInstr,
      );
      expect(manualRes.autoApproved, isFalse);

      // Also verify addParticipantByInstructor records createdByUid
      final added = await groupLiftRepo.addParticipantByInstructor(
        campId: 'camp-adulti-2027',
        firstName: 'Vlad',
        lastName: 'Test',
        groupId: 'grp-alex',
        groupName: 'Alex',
        actorUid: 'u-direct-1',
        actorName: 'Elena Direct',
      );
      expect(added.addedByInstructor, isTrue);
      expect(added.createdByUid, 'u-direct-1');
    },
  );

  testWidgets(
    'Camp invite codes are hidden (password-style) by default everywhere with show/hide eye toggle',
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

      await pumpPdfPointsApp(
        tester,
        overrides: [
          firebaseReadyProvider.overrideWithValue(false),
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          currentUserProvider.overrideWith((ref) => Stream.value(adminUser)),
          demoStoreProvider.overrideWithValue(store),
        ],
      );

      // 1. SelectCampScreen camp card shows ONLY full period in dd.MM.yyyy (no invite code chip, no Active button)
      expect(find.text('pdfiarna'), findsNothing);
      expect(
        find.byKey(const Key('camp_card_code_text_camp-adulti-2027')),
        findsNothing,
      );
      expect(
        find.byKey(const Key('open_group_quick_camp-adulti-2027')),
        findsNothing,
      );
      expect(find.text('Activă ✓'), findsNothing);
      final periodText = tester
          .widget<Text>(
            find.byKey(const Key('camp_card_period_camp-adulti-2027')),
          )
          .data!;
      expect(
        RegExp(r'^\d{2}\.\d{2}\.\d{4} → \d{2}\.\d{2}\.\d{4}$')
            .hasMatch(periodText),
        isTrue,
      );

      // 2. Create Camp sheet invite code field is obscured by default with eye toggle
      await tester.tap(find.byKey(const Key('add_camp_expand_fab')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('fab_create_manual')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('create_camp_code_input')))
            .obscureText,
        isTrue,
      );
      await tester.tap(
        find.byKey(const Key('toggle_create_camp_code_visibility')),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('create_camp_code_input')))
            .obscureText,
        isFalse,
      );
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      // 3. CampDetailScreen masks invite code by default and reveals via eye toggle
      await tester.tap(find.text('Schi Adulți 1 — Poiana Brașov'));
      await tester.pumpAndSettle();
      final detailCode = tester.widget<Text>(
        find.byKey(const Key('camp_detail_invite_code_text')),
      );
      expect(detailCode.data, contains('••••••••'));
      expect(detailCode.data, isNot(contains('pdfiarna')));

      await tester.tap(
        find.byKey(const Key('toggle_camp_detail_code_visibility')),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<Text>(
              find.byKey(const Key('camp_detail_invite_code_text')),
            )
            .data,
        contains('pdfiarna'),
      );

      // 4. Edit Camp sheet: obscured by default, live validation blocks spaces/slashes, saves valid 28-char code cleanly
      await tester.tap(find.byKey(const Key('edit_camp_btn')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('edit_camp_code_input')))
            .obscureText,
        isTrue,
      );

      // Invalid code with spaces disables Save button & shows live error
      await tester.enterText(
        find.byKey(const Key('edit_camp_code_input')),
        'cod cu spatii',
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('save_camp_edits_btn')))
            .onPressed,
        isNull,
      );

      // Valid long 28-char code enables Save and updates CampDetailScreen live without truncation
      const longValidCode = 'poiana-brasov-2027-camp-code';
      await tester.enterText(
        find.byKey(const Key('edit_camp_code_input')),
        longValidCode,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('save_camp_edits_btn')));
      await tester.pumpAndSettle();

      final updatedDetailText = tester.widget<Text>(
        find.byKey(const Key('camp_detail_invite_code_text')),
      );
      expect(updatedDetailText.data, contains(longValidCode));
      expect(updatedDetailText.maxLines, 3);
    },
  );
}
