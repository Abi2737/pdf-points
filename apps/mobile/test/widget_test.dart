import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_points/app.dart';
import 'package:pdf_points/core/providers/app_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    '2-step Add Lift wizard remembers last selections + requires confirmation on delete',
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

      // 3. Step 2: uncheck Maria Ionescu (p-a2) so only Alex + Andrei get +4 pts
      await tester.tap(find.byKey(const Key('person_checkbox_p-a2')));
      await tester.pumpAndSettle();
      expect(find.text('Salvează urcarea (2)'), findsOneWidget);

      await tester.tap(find.byKey(const Key('save_lift_btn')));
      await tester.pumpAndSettle();

      // Andrei: 6 + 4 = 10 pct; Maria stays 6 pct; Card: 262 - 8 = 254 pct
      expect(find.text('10 pct'), findsAtLeastNWidgets(1));
      expect(find.text('254 pct'), findsOneWidget);

      // 4. Re-open Add Lift and confirm Ruia (J) + unchecked Maria were remembered!
      await tester.tap(find.byKey(const Key('open_add_lift_btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('lift_option_ruia-j')), findsOneWidget);

      await tester.tap(find.byKey(const Key('add_lift_next_btn')));
      await tester.pumpAndSettle();
      expect(find.text('Ruia (J) · 4 pct'), findsOneWidget);
      expect(find.text('Salvează urcarea (2)'), findsOneWidget);

      // Close modal
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      // 5. Open Andrei Popescu's lifts and verify delete confirmation modal
      await tester.tap(find.text('Andrei Popescu'));
      await tester.pumpAndSettle();
      expect(find.text('Ruia (J)'), findsOneWidget);

      // Tap delete icon on the initial event ev-1
      await tester.tap(find.byKey(const Key('delete_lift_ev-1')));
      await tester.pumpAndSettle();

      // Confirmation dialog MUST appear
      expect(find.byKey(const Key('confirm_delete_lift_btn')), findsOneWidget);

      // Cancel -> event stays
      await tester.tap(find.text('Anulează'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('delete_lift_ev-1')), findsOneWidget);

      // Tap delete again -> Confirm -> event removed!
      await tester.tap(find.byKey(const Key('delete_lift_ev-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm_delete_lift_btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('delete_lift_ev-1')), findsNothing);
    },
  );
}
