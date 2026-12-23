import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_points/core/providers/app_providers.dart';
import 'package:pdf_points/core/providers/tracking_controller.dart';
import 'package:pdf_points/core/validation/form_validators.dart';

import '../../helpers/test_app_helpers.dart';

void main() {
  testWidgets(
    'WoltModalSheet Variant B wizard + inline point editing + Guest Search + transfer banner + delete confirmations + phone skip checkbox',
    (tester) async {
      configureTestViewport(tester);

      await pumpPdfPointsApp(
        tester,
        overrides: [
          firebaseReadyProvider.overrideWithValue(false),
          isDemoModeProvider.overrideWith((ref) => true),
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          mapTileProviderProvider.overrideWithValue(TransparentTileProvider()),
          forceSimulatedGpsProvider.overrideWithValue(true),
        ],
      );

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

      // Andrei: 6 + 5 = 11 pct; lift icons appear in participant tiles; Sofia appears in Guest section
      expect(find.text('11 pct'), findsAtLeastNWidgets(1));
      expect(find.byKey(const Key('person_lift_icons_p-a1')), findsOneWidget);
      await tester.drag(find.byType(ListView).last, const Offset(0, -250));
      await tester.pumpAndSettle();
      expect(find.text('Sofia Marinescu'), findsOneWidget);
      expect(find.byKey(const Key('person_lift_icons_p-a4')), findsOneWidget);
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

      // Let the removal AppSnackBar auto-dismiss cleanly before opening Add Student sheet
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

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

      // Tile stays clean (no "Adăugat de..." clutter on the list tile)
      expect(find.text('Dan Ionescu'), findsOneWidget);
      expect(find.textContaining('Adăugat de'), findsNothing);

      // Tapping student opens PersonLiftsSheet showing "Adăugat de <Instructor>"
      await tester.tap(find.text('Dan Ionescu'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('person_added_by_badge')), findsOneWidget);
      expect(find.textContaining('Adăugat de '), findsOneWidget);
      expect(find.text('Adăugat de instructor'), findsNothing);

      // Opening Edit Student Details enforces note char limit and saves cleanly via Page 1
      await tester.ensureVisible(find.byKey(const Key('edit_student_details_btn')));
      await tester.tap(find.byKey(const Key('edit_student_details_btn')));
      await tester.pumpAndSettle();
      final commentField = tester.widget<TextField>(
        find.descendant(
          of: find.byKey(const Key('edit_student_comment_input')),
          matching: find.byType(TextField),
        ),
      );
      expect(commentField.maxLength, FormValidators.maxStudentNoteLength);

      await tester.enterText(
        find.byKey(const Key('edit_student_phone_input')),
        '0751566680',
      );
      await tester.enterText(
        find.byKey(const Key('edit_student_comment_input')),
        'Nivel intermediar',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm_edit_student_btn')));
      await tester.pumpAndSettle();

      expect(find.text('Nivel intermediar'), findsOneWidget);
    },
  );

  testWidgets(
    'Saving a lift shows Undo AppSnackBar that reverts the batch and updates tile lift icons',
    (tester) async {
      configureTestViewport(tester);

      await pumpPdfPointsApp(
        tester,
        overrides: [
          firebaseReadyProvider.overrideWithValue(false),
          isDemoModeProvider.overrideWith((ref) => true),
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          mapTileProviderProvider.overrideWithValue(TransparentTileProvider()),
          forceSimulatedGpsProvider.overrideWithValue(true),
        ],
      );

      // Open Adult Ski camp -> GroupScreen
      await tester.tap(find.byKey(const Key('camp_card_camp-adulti-2027')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open_camp_in_group_btn')));
      await tester.pumpAndSettle();

      // Existing demo day has 1 lift icon for Andrei (p-a1, 6 pct)
      final andreiIconsBefore = find.descendant(
        of: find.byKey(const Key('person_lift_icons_p-a1')),
        matching: find.byType(Image),
      );
      expect(andreiIconsBefore, findsOneWidget);
      expect(find.text('18 pct'), findsOneWidget); // group day total (3 * 6)

      // Save a new lift (Ruia J, 4 pts) for all 3 people (instructor + 2 students)
      await tester.tap(find.byKey(const Key('open_add_lift_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('lift_cat_tab_chairlift')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('lift_option_ruia-j')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('add_lift_next_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('save_lift_btn')));
      await tester.pumpAndSettle();

      // Points increased (18 + 12 = 30 pct), Andrei now shows 2 lift icons, and SnackBar has Undo button
      expect(find.text('30 pct'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('person_lift_icons_p-a1')),
          matching: find.byType(Image),
        ),
        findsNWidgets(2),
      );
      expect(find.text('Urcare salvată pentru 3 persoane'), findsOneWidget);
      expect(find.text('Anulează'), findsOneWidget);

      // Tap Undo -> reverts all 3 newly added lift events and shows confirmation
      await tester.tap(find.text('Anulează'));
      await tester.pumpAndSettle();

      expect(find.text('18 pct'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('person_lift_icons_p-a1')),
          matching: find.byType(Image),
        ),
        findsOneWidget,
      );
      expect(find.text('Urcarea a fost anulată.'), findsOneWidget);

      // Let the confirmation AppSnackBar dismiss cleanly before test teardown
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
    },
  );
}
