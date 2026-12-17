import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_points/app.dart';
import 'package:pdf_points/core/providers/app_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    '2-step Add Lift wizard + dedicated Guest Search + saved defaults + delete confirmation',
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

      // 1. Enter Demo Mode -> Select Adult Ski camp
      await tester.tap(find.byKey(const Key('enter_demo_mode_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('camp_card_camp-adulti-2027')));
      await tester.pumpAndSettle();

      expect(find.text('Andrei Popescu'), findsOneWidget);
      expect(find.text('262 pct'), findsOneWidget);

      // 2. Open Add Lift Step 1 -> switch to Chairlift tab -> pick Ruia (J) (4 pts) -> Next
      await tester.tap(find.byKey(const Key('open_add_lift_btn')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('lift_cat_tab_chairlift')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('lift_option_ruia-j')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('add_lift_next_btn')));
      await tester.pumpAndSettle();

      // 3. Step 2: uncheck Maria (p-a2), then open dedicated Guest Search and pick Sofia (p-a4)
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

      // Now 3 selected: Alex (instructor) + Andrei + Sofia (guest)
      expect(find.text('Salvează urcarea (3)'), findsOneWidget);

      await tester.tap(find.byKey(const Key('save_lift_btn')));
      await tester.pumpAndSettle();

      // Andrei: 6 + 4 = 10 pct; Sofia appears in Guest section with 4 pct
      expect(find.text('10 pct'), findsAtLeastNWidgets(1));
      expect(find.text('Sofia Marinescu'), findsOneWidget);

      // 4. Re-open Add Lift and confirm Ruia (J) + unchecked Maria were remembered!
      await tester.tap(find.byKey(const Key('open_add_lift_btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('lift_option_ruia-j')), findsOneWidget);

      await tester.tap(find.byKey(const Key('add_lift_next_btn')));
      await tester.pumpAndSettle();
      expect(find.text('Ruia (J) · 4 pct'), findsOneWidget);
      // Guests are one-off (not persisted), so only Alex + Andrei = 2!
      expect(find.text('Salvează urcarea (2)'), findsOneWidget);

      // Close modal
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      // 5. Open Andrei Popescu's lifts and verify delete confirmation modal
      await tester.tap(find.text('Andrei Popescu'));
      await tester.pumpAndSettle();
      expect(find.text('Ruia (J)'), findsOneWidget);

      await tester.tap(find.byKey(const Key('delete_lift_ev-1')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('confirm_delete_lift_btn')), findsOneWidget);

      // Cancel -> stays
      await tester.tap(find.text('Anulează'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('delete_lift_ev-1')), findsOneWidget);

      // Confirm -> deleted
      await tester.tap(find.byKey(const Key('delete_lift_ev-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm_delete_lift_btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('delete_lift_ev-1')), findsNothing);
    },
  );
}
