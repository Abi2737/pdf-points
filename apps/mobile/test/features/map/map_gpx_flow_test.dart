import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_points/core/providers/app_providers.dart';
import 'package:pdf_points/core/providers/map_style_providers.dart';
import 'package:pdf_points/core/providers/tracking_controller.dart';
import 'package:pdf_points/domain/models/camp_models.dart';

import '../../helpers/test_app_helpers.dart';

void main() {
  testWidgets(
    'Unified 4-tab Map & GPX screen: instructor pins, compact alert picker (own group first), and GPX tracks sheet',
    (tester) async {
      configureTestViewport(tester);

      await pumpPdfPointsApp(
        tester,
        overrides: [
          firebaseReadyProvider.overrideWithValue(false),
          isDemoModeProvider.overrideWith((ref) => true),
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          mapTileProviderProvider.overrideWithValue(TransparentTileProvider()),
          vectorMapEnabledProvider.overrideWithValue(false),
          forceSimulatedGpsProvider.overrideWithValue(true),
        ],
      );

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

      // Map renders with seeded Poiana Brașov instructor pins + Vector/Satellite toggle
      expect(find.byType(FlutterMap), findsOneWidget);
      expect(find.byKey(const Key('instructor_pin_instr-elena')), findsOneWidget);
      expect(find.byKey(const Key('instructor_pin_instr-florin')), findsOneWidget);
      expect(find.byKey(const Key('toggle_map_base_btn')), findsOneWidget);
      expect(find.byKey(const Key('toggle_map_orientation_btn')), findsOneWidget);

      // Toggle Vector <-> Satellite HD and confirm feedback SnackBar
      await tester.tap(find.byKey(const Key('toggle_map_base_btn')));
      await tester.pumpAndSettle();
      expect(find.text('Hartă: Satelit HD'), findsOneWidget);
      await tester.tap(find.byKey(const Key('toggle_map_base_btn')));
      await tester.pumpAndSettle();
      expect(find.text('Hartă: Alpină 3D (Vector)'), findsOneWidget);

      // Open Pistes, Lifts & Landmarks Explorer -> highlight Drumul Roșu piste
      await tester.tap(find.byKey(const Key('open_ski_explorer_btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('explorer_piste_drumul-rosu')), findsOneWidget);
      await tester.tap(find.byKey(const Key('explorer_piste_drumul-rosu')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('selected_map_feature_card')), findsOneWidget);
      expect(find.textContaining('Drumul Roșu'), findsWidgets);

      // Re-open Explorer -> Lifts tab -> highlight Postăvarul Express (C)
      await tester.tap(find.byKey(const Key('open_ski_explorer_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('explorer_tab_lifts')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('explorer_lift_postavaru-express-c')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Postăvarul Express'), findsWidgets);

      // Re-open Explorer -> Landmarks tab -> confirm all 5 user meeting points exist
      await tester.tap(find.byKey(const Key('open_ski_explorer_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('explorer_tab_landmarks')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('explorer_landmark_yager-chalet')), findsOneWidget);
      expect(find.byKey(const Key('explorer_landmark_cabana-postavaru')), findsOneWidget);
      expect(find.byKey(const Key('explorer_landmark_lacul-ruia')), findsOneWidget);
      expect(find.byKey(const Key('explorer_landmark_salvamont')), findsOneWidget);
      expect(find.byKey(const Key('explorer_landmark_cabana-vanatorul')), findsOneWidget);
      await tester.tap(find.byKey(const Key('explorer_clear_selection_btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('selected_map_feature_card')), findsNothing);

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
          vectorMapEnabledProvider.overrideWithValue(false),
          forceSimulatedGpsProvider.overrideWithValue(true),
        ],
      );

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
}
