import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_points/app.dart';
import 'package:pdf_points/core/auth/biometric_controller.dart';
import 'package:pdf_points/core/providers/app_providers.dart';
import 'package:pdf_points/core/providers/tracking_controller.dart';
import 'package:pdf_points/core/router/app_router.dart';
import 'package:pdf_points/core/router/modal_back_observer.dart';
import 'package:pdf_points/core/ui/app_modal.dart';
import 'package:pdf_points/data/demo/demo_camp_repository.dart';
import 'package:pdf_points/data/demo/demo_group_lift_repository.dart';
import 'package:pdf_points/data/demo/demo_seed_data.dart';
import 'package:pdf_points/data/demo/demo_store.dart';
import 'package:pdf_points/data/demo/demo_user_admin_repository.dart';
import 'package:pdf_points/domain/models/camp_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 1x1 transparent PNG so FlutterMap renders cleanly in headless widget tests without HTTP calls.
final _kTransparentPng = Uint8List.fromList(<int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

class _FakeTileProvider extends TileProvider {
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) {
    return MemoryImage(_kTransparentPng);
  }
}

class _FakeBiometricAdapter implements BiometricPlatformAdapter {
  final bool available;
  final bool authResult;
  int enrollCalls = 0;
  int authCalls = 0;

  _FakeBiometricAdapter({
    this.available = true,
    this.authResult = true,
  });

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<String?> enroll({
    required String uid,
    required String displayName,
    required String email,
    required String reason,
  }) async {
    enrollCalls++;
    return available ? 'test-cred-$uid' : null;
  }

  @override
  Future<bool> authenticate({
    required String credentialId,
    required String reason,
  }) async {
    authCalls++;
    return authResult;
  }
}

void main() {
  testWidgets(
    'LoginScreen hides Demo Mode, places Google below Sign In, and shows deleted-request banner when flagged',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseReadyProvider.overrideWithValue(false),
            isOnlineProvider.overrideWith((ref) => Stream.value(true)),
            authDeletedBannerProvider.overrideWith((ref) => true),
          ],
          child: const PdfPointsApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Demo Mode button is completely removed
      expect(find.byKey(const Key('enter_demo_mode_btn')), findsNothing);

      // Deleted account request notice is visible
      expect(find.byKey(const Key('account_deleted_banner')), findsOneWidget);

      // Google Sign-In button is strictly BELOW the Sign In button
      final signInBtn = find.byKey(const Key('email_sign_in_btn'));
      final googleBtn = find.byKey(const Key('google_sign_in_btn'));
      expect(signInBtn, findsOneWidget);
      expect(googleBtn, findsOneWidget);
      expect(
        tester.getTopLeft(googleBtn).dy,
        greaterThan(tester.getTopLeft(signInBtn).dy),
      );
    },
  );

  testWidgets(
    'PendingActivationScreen Step 1 (no camp code): shows stepper, editable profile, and camp code form',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      const pendingUser = AppUser(
        uid: 'u-pending',
        role: UserRole.instructor,
        firstName: 'Test',
        lastName: 'Instructor',
        email: 'test@example.com',
        active: false,
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseReadyProvider.overrideWithValue(false),
            isOnlineProvider.overrideWith((ref) => Stream.value(true)),
            currentUserProvider.overrideWith((ref) => Stream.value(pendingUser)),
          ],
          child: const PdfPointsApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('pending_code_form_card')), findsOneWidget);
      expect(find.byKey(const Key('camp_invite_code_input')), findsOneWidget);
      expect(find.byKey(const Key('submit_camp_code_btn')), findsOneWidget);
      expect(find.byKey(const Key('pending_first_name_input')), findsOneWidget);
      expect(find.byKey(const Key('pending_phone_input')), findsOneWidget);
      expect(find.byKey(const Key('pending_waiting_card')), findsNothing);
    },
  );

  testWidgets(
    'PendingActivationScreen Step 2 (code submitted): shows waiting status card and Change Camp Code action',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      const pendingWithCode = AppUser(
        uid: 'u-pending-2',
        role: UserRole.instructor,
        firstName: 'Mara',
        lastName: 'Ionescu',
        email: 'mara@example.com',
        phone: '0700111222',
        active: false,
        requestedCampId: 'camp-adulti-2027',
        requestedCampName: 'Tabără Adulți — Poiana Brașov',
        requestedJoinCode: 'pdf2027',
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseReadyProvider.overrideWithValue(false),
            isOnlineProvider.overrideWith((ref) => Stream.value(true)),
            currentUserProvider.overrideWith((ref) => Stream.value(pendingWithCode)),
          ],
          child: const PdfPointsApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('pending_waiting_card')), findsOneWidget);
      expect(find.text('Tabără Adulți — Poiana Brașov'), findsOneWidget);
      expect(find.byKey(const Key('change_camp_code_btn')), findsOneWidget);

      // Tapping Change camp code toggles back to the camp code form
      await tester.tap(find.byKey(const Key('change_camp_code_btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('pending_code_form_card')), findsOneWidget);
      expect(find.byKey(const Key('camp_invite_code_input')), findsOneWidget);
    },
  );

  testWidgets(
    'Pending camp requests: live dock badge, Camps banner & pill, CampDetail section, delete confirmation, and 1-tap approval',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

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

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseReadyProvider.overrideWithValue(false),
            isDemoModeProvider.overrideWith((ref) => true),
            demoStoreProvider.overrideWithValue(demoStore),
            currentUserProvider.overrideWith((ref) => Stream.value(adminUser)),
            isOnlineProvider.overrideWith((ref) => Stream.value(true)),
            mapTileProviderProvider.overrideWithValue(_FakeTileProvider()),
          ],
          child: const PdfPointsApp(),
        ),
      );
      await tester.pumpAndSettle();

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
    'WoltModalSheet Variant B wizard + inline point editing + Guest Search + transfer banner + delete confirmations + phone skip checkbox',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseReadyProvider.overrideWithValue(false),
            isDemoModeProvider.overrideWith((ref) => true),
            isOnlineProvider.overrideWith((ref) => Stream.value(true)),
            mapTileProviderProvider.overrideWithValue(_FakeTileProvider()),
            forceSimulatedGpsProvider.overrideWithValue(true),
          ],
          child: const PdfPointsApp(),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Tap Adult Ski camp card -> opens CampDetailScreen -> inspect groups/instructors -> Open in My Group!
      await tester.tap(find.byKey(const Key('camp_card_camp-adulti-2027')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('open_camp_in_group_btn')), findsOneWidget);
      await tester.tap(find.byKey(const Key('open_camp_in_group_btn')));
      await tester.pumpAndSettle();

      expect(find.text('262 pct'), findsOneWidget);

      // 1b. Persistent transfer notification banner can be dismissed with "Am înțeles"
      expect(find.byKey(const Key('transfer_notice_tr-demo-1')), findsOneWidget);
      await tester.tap(find.byKey(const Key('ack_transfer_tr-demo-1')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('transfer_notice_tr-demo-1')), findsNothing);
      expect(find.text('Andrei Popescu'), findsOneWidget);

      // 2. Open Add Lift Step 1 (Variant B: bottom category tabs) -> Chairlift -> Ruia (J)
      await tester.tap(find.byKey(const Key('open_add_lift_btn')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('lift_cat_tab_chairlift')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('lift_option_ruia-j')));
      await tester.pumpAndSettle();

      // 2b. Edit Ruia (J) points from 4 -> 5 pct inline (global Poiana update + verify for today)
      expect(
        find.descendant(
          of: find.byKey(const Key('lift_option_ruia-j')),
          matching: find.text('Neverificat azi · apasă pe puncte pt confirmare'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('edit_lift_pts_ruia-j')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('edit_pts_plus')));
      await tester.pumpAndSettle();
      expect(find.text('5 pct'), findsAtLeastNWidgets(1));
      await tester.tap(find.byKey(const Key('confirm_edit_pts_btn')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('lift_option_ruia-j')),
          matching: find.text('Neverificat azi · apasă pe puncte pt confirmare'),
        ),
        findsNothing,
      );

      // Advance to Page 1 (Select Participants) via WoltModalSheet smooth transition
      await tester.tap(find.byKey(const Key('add_lift_next_btn')));
      await tester.pumpAndSettle();
      expect(find.text('Ruia (J) · 5 pct'), findsOneWidget);

      // 3. Uncheck Maria (p-a2), then open Page 2 (Guest Search) and pick Sofia (p-a4)
      await tester.tap(find.byKey(const Key('person_checkbox_p-a2')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('open_guest_search_btn')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('guest_search_input')), 'Sofia');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('guest_option_p-a4')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('guest_search_done_btn')));
      await tester.pumpAndSettle();

      // 3 selected: Alex (instructor) + Andrei + Sofia (guest)
      expect(find.text('Salvează urcarea (3)'), findsOneWidget);
      await tester.tap(find.byKey(const Key('save_lift_btn')));
      await tester.pumpAndSettle();

      // Andrei: 6 + 5 = 11 pct; Sofia appears in Guest section with 5 pct
      expect(find.text('11 pct'), findsAtLeastNWidgets(1));
      await tester.drag(find.byType(ListView).last, const Offset(0, -250));
      await tester.pumpAndSettle();
      expect(find.text('Sofia Marinescu'), findsOneWidget);
      await tester.drag(find.byType(ListView).last, const Offset(0, 250));
      await tester.pumpAndSettle();

      // 4. Re-open Add Lift and confirm Ruia (J) (with updated 5 pct!) + unchecked Maria remembered
      await tester.tap(find.byKey(const Key('open_add_lift_btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('lift_option_ruia-j')), findsOneWidget);

      await tester.tap(find.byKey(const Key('add_lift_next_btn')));
      await tester.pumpAndSettle();
      expect(find.text('Ruia (J) · 5 pct'), findsOneWidget);
      expect(find.text('Salvează urcarea (2)'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      // 5. Open Andrei Popescu's lifts -> verify delete confirmation + Remove from Group confirmation
      await tester.tap(find.text('Andrei Popescu'));
      await tester.pumpAndSettle();
      expect(find.text('Ruia (J)'), findsOneWidget);

      await tester.tap(find.byKey(const Key('delete_lift_ev-1')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('confirm_delete_lift_btn')), findsOneWidget);

      await tester.tap(find.text('Anulează'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('delete_lift_ev-1')), findsOneWidget);

      await tester.tap(find.byKey(const Key('delete_lift_ev-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm_delete_lift_btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('delete_lift_ev-1')), findsNothing);

      // 6. Remove Andrei from group with confirmation modal
      await tester.tap(find.byKey(const Key('remove_from_group_btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('confirm_remove_from_group_btn')), findsOneWidget);
      await tester.tap(find.byKey(const Key('confirm_remove_from_group_btn')));
      await tester.pumpAndSettle();

      expect(find.text('Elevii grupei (1)'), findsOneWidget);

      // 7. Add a missing student -> verify Save is disabled until phone OR skip checkbox is ticked!
      await tester.tap(find.byKey(const Key('open_add_student_btn')));
      await tester.pumpAndSettle();
      await tester.enterText(
          find.byKey(const Key('add_student_search_input')), 'Dan Ionescu');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open_add_missing_student_btn')));
      await tester.pumpAndSettle();

      // Initially Save is disabled because neither phone nor skip checkbox is set
      final saveBtnDisabled = tester.widget<FilledButton>(
        find.byKey(const Key('save_missing_student_btn')),
      );
      expect(saveBtnDisabled.onPressed, isNull);

      // Ticking "Nu are telefon / completez mai târziu" enables Save
      await tester.tap(find.byKey(const Key('new_student_skip_phone_cb')));
      await tester.pumpAndSettle();
      final saveBtnEnabled = tester.widget<FilledButton>(
        find.byKey(const Key('save_missing_student_btn')),
      );
      expect(saveBtnEnabled.onPressed, isNotNull);

      await tester.tap(find.byKey(const Key('save_missing_student_btn')));
      await tester.pumpAndSettle();

      expect(find.text('Dan Ionescu'), findsOneWidget);
      expect(find.textContaining('Adăugat de instructor'), findsOneWidget);
    },
  );

  testWidgets(
    'Unified 4-tab Map & GPX screen: instructor pins, compact alert picker (own group first), and GPX tracks sheet',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseReadyProvider.overrideWithValue(false),
            isDemoModeProvider.overrideWith((ref) => true),
            isOnlineProvider.overrideWith((ref) => Stream.value(true)),
            mapTileProviderProvider.overrideWithValue(_FakeTileProvider()),
            forceSimulatedGpsProvider.overrideWithValue(true),
          ],
          child: const PdfPointsApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Open Adult Ski camp detail -> Open in My Group
      await tester.tap(find.byKey(const Key('camp_card_camp-adulti-2027')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open_camp_in_group_btn')));
      await tester.pumpAndSettle();

      // Verify exactly 4 permanent bottom navigation tabs in the Floating Glass Dock
      expect(find.byKey(const Key('floating_nav_dock')), findsOneWidget);
      for (var i = 0; i < 4; i++) {
        expect(find.byKey(Key('nav_tab_$i')), findsOneWidget);
      }
      expect(find.text('Hartă'), findsOneWidget);

      // Switch to Hartă tab
      await tester.tap(find.text('Hartă'));
      await tester.pumpAndSettle();

      // Map renders with seeded Poiana Brașov instructor pins
      expect(find.byType(FlutterMap), findsOneWidget);
      expect(find.byKey(const Key('instructor_pin_instr-elena')), findsOneWidget);
      expect(find.byKey(const Key('instructor_pin_instr-florin')), findsOneWidget);

      // Open GPX Tracks sheet and confirm Drumul Roșu demo track is listed
      await tester.tap(find.byKey(const Key('open_gpx_tracks_btn')));
      await tester.pumpAndSettle();
      expect(find.textContaining('7.4 km'), findsOneWidget);
      expect(find.text('Strava .gpx'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      // Open compact Alerts sheet -> pick "Participant rătăcit" -> verify own group appears FIRST
      await tester.tap(find.byKey(const Key('open_alerts_sheet_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('alert_type_lost')));
      await tester.pumpAndSettle();

      expect(find.text('Grupa mea (Alex)'), findsOneWidget);
      final ownStudentTop =
          tester.getTopLeft(find.byKey(const Key('alert_student_p-a1'))).dy;
      final otherStudentTop =
          tester.getTopLeft(find.byKey(const Key('alert_student_p-a3'))).dy;
      expect(ownStudentTop, lessThan(otherStudentTop));

      // Select Andrei Popescu (own group) and drop alert pin on map
      await tester.tap(find.byKey(const Key('alert_student_p-a1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('submit_alert_pin_only_btn')));
      await tester.pumpAndSettle();

      // Confirm modal closed cleanly
      expect(find.byKey(const Key('submit_alert_pin_only_btn')), findsNothing);

      // Re-open alerts sheet -> verify Andrei Popescu lost alert is now active
      await tester.tap(find.byKey(const Key('open_alerts_sheet_btn')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Andrei Popescu'), findsAtLeastNWidgets(1));
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      // Start GPX recording -> advance simulated points -> Stop GPX -> Visual Trim & Save modal opens!
      await tester.tap(find.byKey(const Key('toggle_gpx_record_btn')));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(seconds: 3));
      await tester.pump(const Duration(seconds: 3));
      await tester.tap(find.byKey(const Key('toggle_gpx_record_btn')));
      await tester.pumpAndSettle();

      // Verify audio-style visual elevation trim scrubber + draggable handles + Strava export buttons
      expect(find.byKey(const Key('gpx_elevation_trim_scrubber')), findsOneWidget);
      expect(find.byKey(const Key('trim_handle_start')), findsOneWidget);
      expect(find.byKey(const Key('trim_handle_end')), findsOneWidget);
      expect(find.byKey(const Key('gpx_track_name_input')), findsOneWidget);
      expect(find.byKey(const Key('gpx_activity_type_dropdown')), findsOneWidget);
      expect(find.byKey(const Key('trim_save_and_share_btn')), findsOneWidget);
      expect(find.byKey(const Key('trim_download_gpx_btn')), findsOneWidget);

      // Drag right trim handle left and confirm track trims live
      expect(find.text('4/4 pct'), findsOneWidget);
      await tester.drag(
        find.byKey(const Key('trim_handle_end')),
        const Offset(-120, 0),
      );
      await tester.pumpAndSettle();
      expect(find.text('4/4 pct'), findsNothing);

      // Save trimmed track and confirm modal closes cleanly
      await tester.ensureVisible(find.byKey(const Key('trim_save_only_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('trim_save_only_btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('gpx_elevation_trim_scrubber')), findsNothing);
    },
  );

  testWidgets(
    'Permanent 4-tab bottom navigation bar on Camps screen with Solo Map & GPX, Settings, and Camp Manager Expandable FAB',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      const campManagerUser = AppUser(
        uid: 'mgr-test',
        role: UserRole.campManager,
        firstName: 'Radu',
        lastName: 'Manager',
        email: 'mgr@example.com',
        active: true,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseReadyProvider.overrideWithValue(false),
            isDemoModeProvider.overrideWith((ref) => true),
            currentUserProvider.overrideWith((ref) => Stream.value(campManagerUser)),
            isOnlineProvider.overrideWith((ref) => Stream.value(true)),
            mapTileProviderProvider.overrideWithValue(_FakeTileProvider()),
            forceSimulatedGpsProvider.overrideWithValue(true),
          ],
          child: const PdfPointsApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Permanent 4-tab floating glass dock is visible right on Camps screen!
      expect(find.byKey(const Key('floating_nav_dock')), findsOneWidget);
      for (var i = 0; i < 4; i++) {
        expect(find.byKey(Key('nav_tab_$i')), findsOneWidget);
      }
      expect(find.text('Tabere'), findsOneWidget);
      expect(find.text('Hartă'), findsOneWidget);
      expect(find.text('Setări'), findsOneWidget);

      // Camp Manager sees v1-inspired Expandable FAB with From Excel & Create Manually!
      await tester.tap(find.byKey(const Key('add_camp_expand_fab')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('fab_import_excel')), findsOneWidget);
      expect(find.byKey(const Key('fab_create_manual')), findsOneWidget);
      // Collapse FAB
      await tester.tap(find.byKey(const Key('add_camp_expand_fab')));
      await tester.pumpAndSettle();

      // Tap Settings directly from Camps -> Camp Manager sees Approve New Instructors + Import Excel
      await tester.tap(find.text('Setări'));
      await tester.pumpAndSettle();
      expect(find.text('Limbă / Language'), findsOneWidget);
      expect(find.byKey(const Key('admin_import_excel_btn')), findsOneWidget);
      expect(find.byKey(const Key('admin_manage_users_btn')), findsOneWidget);
      expect(find.byKey(const Key('admin_cleanup_v1_btn')), findsNothing);

      // Tap Hartă directly from Camps (Solo Mode — no camp selected!)
      await tester.tap(find.text('Hartă'));
      await tester.pumpAndSettle();
      expect(find.byType(FlutterMap), findsOneWidget);
      expect(find.textContaining('Mod Solo'), findsOneWidget);
      expect(find.byKey(const Key('toggle_gpx_record_btn')), findsOneWidget);

      // Record & save a solo personal GPX track without selecting a camp
      await tester.tap(find.byKey(const Key('toggle_gpx_record_btn')));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(seconds: 3));
      await tester.tap(find.byKey(const Key('toggle_gpx_record_btn')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('gpx_elevation_trim_scrubber')), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('trim_save_only_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('trim_save_only_btn')));
      await tester.pumpAndSettle();

      expect(find.textContaining('1 trasee GPX'), findsOneWidget);
    },
  );

  testWidgets(
    'Registration form auto-capitalizes names, enforces mandatory phone, and validates fields live',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseReadyProvider.overrideWithValue(false),
            isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          ],
          child: const PdfPointsApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Language switch is pinned in the top-right corner
      final langSwitch = find.byKey(const Key('login_lang_switch'));
      expect(langSwitch, findsOneWidget);
      expect(tester.getTopRight(langSwitch).dy, lessThan(40));

      // In Login mode, first field accepts Email or Phone
      expect(find.text('Email sau Telefon'), findsOneWidget);

      // Switch to Register mode
      await tester.tap(find.byKey(const Key('toggle_register_mode_btn')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('register_first_name_input')), findsOneWidget);
      expect(find.byKey(const Key('register_last_name_input')), findsOneWidget);
      expect(find.byKey(const Key('register_phone_input')), findsOneWidget);

      // Typing "d" stays "d" (no forced uppercase formatter, keyboard uses TextCapitalization.words) and validates ONLY First Name
      await tester.enterText(
        find.byKey(const Key('register_first_name_input')),
        'd',
      );
      await tester.pumpAndSettle();
      final firstField = tester.widget<TextFormField>(
        find.byKey(const Key('register_first_name_input')),
      );
      expect(firstField.controller!.text, 'd');
      expect(find.text('Minim 2 litere'), findsOneWidget);
      expect(find.text('Introdu numele'), findsNothing);
      expect(find.text('Numărul de telefon este obligatoriu'), findsNothing);
      expect(find.text('Introdu adresa de email'), findsNothing);
      expect(find.text('Introdu parola'), findsNothing);

      // Switching RO -> EN re-translates the active field error live without triggering errors on untouched fields!
      await tester.tap(find.text('EN'));
      await tester.pumpAndSettle();
      expect(find.text('At least 2 letters'), findsOneWidget);
      expect(find.text('Minim 2 litere'), findsNothing);
      expect(find.text('Enter last name'), findsNothing);
      await tester.tap(find.text('RO'));
      await tester.pumpAndSettle();
      expect(find.text('Minim 2 litere'), findsOneWidget);

      // Typing lowercase "andrei" is accepted cleanly (no capitalization error, no green check icon)
      await tester.enterText(
        find.byKey(const Key('register_first_name_input')),
        'andrei',
      );
      await tester.pumpAndSettle();
      expect(firstField.controller!.text, 'andrei');
      expect(find.text('Minim 2 litere'), findsNothing);
      expect(find.byIcon(Icons.check_circle_rounded), findsNothing);

      // Typing "Test1" immediately triggers live validation error ("Doar litere, fără cifre")
      await tester.enterText(
        find.byKey(const Key('register_last_name_input')),
        'Test1',
      );
      await tester.pumpAndSettle();
      expect(find.text('Doar litere, fără cifre'), findsOneWidget);
      expect(find.text('Numărul de telefon este obligatoriu'), findsNothing);

      // Submit without phone -> now shows mandatory phone error
      await tester.tap(find.byKey(const Key('email_sign_in_btn')));
      await tester.pumpAndSettle();
      expect(find.text('Numărul de telefon este obligatoriu'), findsOneWidget);

      // Short password shows concise error without "(încă X)"
      await tester.enterText(find.byKey(const Key('auth_password_input')), '123');
      await tester.pumpAndSettle();
      expect(find.text('Minim 6 caractere'), findsOneWidget);

      // Fill exact valid data (Aa, Aa, 0754585541, a@a.com, 123456) -> form validates cleanly!
      await tester.enterText(find.byKey(const Key('register_first_name_input')), 'Aa');
      await tester.enterText(find.byKey(const Key('register_last_name_input')), 'Aa');
      await tester.enterText(find.byKey(const Key('register_phone_input')), '0754585541');
      await tester.enterText(find.byKey(const Key('auth_email_input')), 'a@a.com');
      await tester.enterText(find.byKey(const Key('auth_password_input')), '123456');
      await tester.pumpAndSettle();
      expect(find.text('Minim 6 caractere'), findsNothing);
      expect(find.text('Doar litere, fără cifre'), findsNothing);
      expect(find.text('Numărul de telefon este obligatoriu'), findsNothing);
    },
  );

  testWidgets(
    'Biometrics / Face ID: enable in Settings, lock session manually, and unlock in 1 tap from LoginScreen',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final fakeBio = _FakeBiometricAdapter(available: true, authResult: true);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseReadyProvider.overrideWithValue(false),
            isDemoModeProvider.overrideWith((ref) => true),
            isOnlineProvider.overrideWith((ref) => Stream.value(true)),
            biometricPlatformAdapterProvider.overrideWithValue(fakeBio),
            mapTileProviderProvider.overrideWithValue(_FakeTileProvider()),
          ],
          child: const PdfPointsApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Open Settings tab
      await tester.tap(find.byKey(const Key('nav_tab_3')));
      await tester.pumpAndSettle();

      // Enable Fingerprint / Face ID switch
      expect(find.byKey(const Key('biometric_settings_switch')), findsOneWidget);
      await tester.tap(find.byKey(const Key('biometric_settings_switch')));
      await tester.pumpAndSettle();
      expect(fakeBio.enrollCalls, 1);

      // "Blochează (Amprentă / Face ID)" appears -> tap it to lock session
      await tester.ensureVisible(find.byKey(const Key('lock_now_biometric_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('lock_now_biometric_btn')));
      await tester.pumpAndSettle();

      // Router automatically opens LoginScreen with the Biometric Quick Unlock card!
      expect(find.byKey(const Key('biometric_unlock_card')), findsOneWidget);
      expect(find.byKey(const Key('biometric_unlock_btn')), findsOneWidget);

      // Tap 1-tap Unlock -> authenticates via FakeBiometricAdapter and returns into the app!
      await tester.tap(find.byKey(const Key('biometric_unlock_btn')));
      await tester.pumpAndSettle();
      expect(fakeBio.authCalls, 1);
      expect(find.byKey(const Key('biometric_unlock_card')), findsNothing);
      expect(find.byKey(const Key('floating_nav_dock')), findsOneWidget);
    },
  );

  testWidgets(
    'Create & Edit Camp modals use AlpineDropdownField, v1 Start/End dates, and hide invite expiry & web pricing',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      const campManagerUser = AppUser(
        uid: 'mgr-test',
        role: UserRole.campManager,
        firstName: 'Radu',
        lastName: 'Manager',
        email: 'mgr@example.com',
        active: true,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseReadyProvider.overrideWithValue(false),
            isDemoModeProvider.overrideWith((ref) => true),
            currentUserProvider.overrideWith((ref) => Stream.value(campManagerUser)),
            isOnlineProvider.overrideWith((ref) => Stream.value(true)),
            mapTileProviderProvider.overrideWithValue(_FakeTileProvider()),
          ],
          child: const PdfPointsApp(),
        ),
      );
      await tester.pumpAndSettle();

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
    'PendingActivationScreen: rejected banner preserves personal details & RO<->EN switch re-translates error banner and field errors live',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      const rejectedPendingUser = AppUser(
        uid: 'u-rejected',
        role: UserRole.instructor,
        firstName: 'A',
        lastName: 'B',
        email: 'a@a.com',
        phone: null,
        active: false,
        rejectedCampName: 'Tabăra Test',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseReadyProvider.overrideWithValue(false),
            isOnlineProvider.overrideWith((ref) => Stream.value(true)),
            currentUserProvider.overrideWith(
              (ref) => Stream.value(rejectedPendingUser),
            ),
          ],
          child: const PdfPointsApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Rejected banner is shown with camp name and personal details preserved in controllers
      expect(find.byKey(const Key('pending_rejected_banner')), findsOneWidget);
      expect(find.textContaining('Tabăra Test'), findsOneWidget);
      expect(
        tester.widget<TextFormField>(find.byKey(const Key('pending_first_name_input'))).controller!.text,
        'A',
      );

      // Submit camp code while profile is incomplete -> error banner + field errors appear in RO (NO "cu literă mare"!)
      await tester.enterText(find.byKey(const Key('camp_invite_code_input')), 'testcamp');
      await tester.tap(find.byKey(const Key('submit_camp_code_btn')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('pending_error_banner')), findsOneWidget);
      expect(
        find.text('Completează mai întâi Prenumele, Numele și Telefonul în secțiunea de mai jos.'),
        findsOneWidget,
      );
      expect(find.textContaining('literă mare'), findsNothing);
      expect(find.text('Minim 2 litere'), findsNWidgets(2));
      expect(find.text('Numărul de telefon este obligatoriu'), findsOneWidget);

      // Switch language RO -> EN live -> BOTH error banner AND field validation errors translate immediately (NO "capitalized"!)
      await tester.tap(find.text('EN'));
      await tester.pumpAndSettle();

      expect(
        find.text('Please complete your First Name, Last Name, and Phone below first.'),
        findsOneWidget,
      );
      expect(find.textContaining('capitalized'), findsNothing);
      expect(find.text('At least 2 letters'), findsNWidgets(2));
      expect(find.text('Phone number is required'), findsOneWidget);
      expect(find.text('Minim 2 litere'), findsNothing);
    },
  );

  testWidgets(
    'PendingActivationScreen: blocked account displays Instructors-Only view without camp code or profile form',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      const blockedUser = AppUser(
        uid: 'u-blocked',
        role: UserRole.instructor,
        firstName: 'Ion',
        lastName: 'Participant',
        email: 'participant@example.com',
        active: false,
        blocked: true,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseReadyProvider.overrideWithValue(false),
            isOnlineProvider.overrideWith((ref) => Stream.value(true)),
            currentUserProvider.overrideWith((ref) => Stream.value(blockedUser)),
          ],
          child: const PdfPointsApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('pending_blocked_card')), findsOneWidget);
      expect(find.text('Aplicație exclusiv pentru instructori'), findsOneWidget);
      expect(find.byKey(const Key('camp_invite_code_input')), findsNothing);
      expect(find.byKey(const Key('pending_first_name_input')), findsNothing);
      expect(find.byKey(const Key('pending_logout_btn')), findsOneWidget);
    },
  );

  testWidgets(
    'ManageUsersScreen: full page with Pending, Active, dynamic Blocked tab (Unblock & Delete with Auth warning) and non-wrapping PendingRequestsCard buttons on 320px width',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      // Narrow 320px phone width to verify zero mid-word wrapping on Reject / Block buttons
      tester.view.physicalSize = const Size(320, 840);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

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

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseReadyProvider.overrideWithValue(false),
            isOnlineProvider.overrideWith((ref) => Stream.value(true)),
            currentUserProvider.overrideWith((ref) => Stream.value(adminUser)),
            demoStoreProvider.overrideWithValue(store),
          ],
          child: const PdfPointsApp(),
        ),
      );
      await tester.pumpAndSettle();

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
    'CampDetailScreen: compact ski-days summary replaces ISO chips & Direct Instructor Enrollment toggle works end-to-end',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final store = LocalDemoStore();
      const adminUser = AppUser(
        uid: 'admin-1',
        role: UserRole.admin,
        firstName: 'Admin',
        lastName: 'Pdf',
        email: 'admin@example.com',
        active: true,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseReadyProvider.overrideWithValue(false),
            isOnlineProvider.overrideWith((ref) => Stream.value(true)),
            currentUserProvider.overrideWith((ref) => Stream.value(adminUser)),
            demoStoreProvider.overrideWithValue(store),
          ],
          child: const PdfPointsApp(),
        ),
      );
      await tester.pumpAndSettle();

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
    'Deactivated accounts: dynamic Deactivated tab with scrollable 4-tab bar, PendingActivationScreen amber card, and CampDetailScreen warning icon + quick Reactivate popup',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(360, 840);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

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
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('deactivated_self_scope'),
          overrides: [
            firebaseReadyProvider.overrideWithValue(false),
            isOnlineProvider.overrideWith((ref) => Stream.value(true)),
            currentUserProvider.overrideWith(
              (ref) => Stream.value(deactivatedSelf),
            ),
          ],
          child: const PdfPointsApp(),
        ),
      );
      await tester.pumpAndSettle();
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

      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('admin_deactivated_flow_scope'),
          overrides: [
            firebaseReadyProvider.overrideWithValue(false),
            isOnlineProvider.overrideWith((ref) => Stream.value(true)),
            currentUserProvider.overrideWith((ref) => Stream.value(adminUser)),
            demoStoreProvider.overrideWithValue(store),
          ],
          child: const PdfPointsApp(),
        ),
      );
      await tester.pumpAndSettle();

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
    'Camp invite codes are hidden (password-style) by default everywhere with show/hide eye toggle',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final store = LocalDemoStore();
      const adminUser = AppUser(
        uid: 'admin-1',
        role: UserRole.admin,
        firstName: 'Admin',
        lastName: 'Pdf',
        email: 'admin@example.com',
        active: true,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseReadyProvider.overrideWithValue(false),
            isOnlineProvider.overrideWith((ref) => Stream.value(true)),
            currentUserProvider.overrideWith((ref) => Stream.value(adminUser)),
            demoStoreProvider.overrideWithValue(store),
          ],
          child: const PdfPointsApp(),
        ),
      );
      await tester.pumpAndSettle();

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

  testWidgets(
    'AppModalFooterBar hides automatically while soft keyboard is open (viewInsets or mobile web resize) and reappears when closed',
    (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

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
    'ManageUsersScreen: 3 tabs (Pending, Active, Deactivated) render equal-width edge-to-edge on standard 412px phone',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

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

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseReadyProvider.overrideWithValue(false),
            isOnlineProvider.overrideWith((ref) => Stream.value(true)),
            currentUserProvider.overrideWith((ref) => Stream.value(adminUser)),
            demoStoreProvider.overrideWithValue(store),
          ],
          child: const PdfPointsApp(),
        ),
      );
      await tester.pumpAndSettle();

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

  testWidgets(
    'ModalBackCoordinator: browser/PWA Back gesture closes open modals (including nested dialogs) without popping the background page',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final fakeBridge = _FakeModalHistoryBridge();
      final store = LocalDemoStore();
      const adminUser = AppUser(
        uid: 'admin-1',
        role: UserRole.admin,
        firstName: 'Admin',
        lastName: 'Pdf',
        email: 'admin@example.com',
        active: true,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseReadyProvider.overrideWithValue(false),
            isOnlineProvider.overrideWith((ref) => Stream.value(true)),
            currentUserProvider.overrideWith((ref) => Stream.value(adminUser)),
            demoStoreProvider.overrideWithValue(store),
            modalHistoryBridgeProvider.overrideWithValue(fakeBridge),
          ],
          child: const PdfPointsApp(),
        ),
      );
      await tester.pumpAndSettle();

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
}

class _FakeModalHistoryBridge implements ModalHistoryBridge {
  void Function(int token)? _handler;
  int _nextToken = 1;
  final List<int> activeTokens = [];

  @override
  void setBackHandler(void Function(int token)? handler) {
    _handler = handler;
  }

  @override
  int pushModal() {
    final token = _nextToken++;
    activeTokens.add(token);
    return token;
  }

  @override
  void popModal(int token) {
    activeTokens.remove(token);
  }

  void simulateBrowserBack() {
    if (activeTokens.isEmpty) return;
    final token = activeTokens.removeLast();
    _handler?.call(token);
  }
}


