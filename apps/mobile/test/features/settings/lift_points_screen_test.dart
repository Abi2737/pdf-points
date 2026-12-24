import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_points/core/providers/app_providers.dart';
import 'package:pdf_points/core/providers/tracking_controller.dart';

import '../../helpers/test_app_helpers.dart';

void main() {
  testWidgets(
    'Settings -> Lift Points screen: confirm lift, retroactive update for today, confirm all, reset defaults, and Confirmed by X in Add Lift modal',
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

      // 1. Open Adult Ski camp into GroupScreen so active camp has today's lifts
      //    (Demo seed has 3 Postăvarul Express (C) lifts at 6 pts each = 18 pct)
      await tester.tap(find.byKey(const Key('camp_card_camp-adulti-2027')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open_camp_in_group_btn')));
      await tester.pumpAndSettle();
      expect(find.text('18 pct'), findsOneWidget);

      // 2. Navigate to Settings tab -> verify "PÂRTIE & TARIFE" & 0/10 badge
      await tester.tap(find.text('Setări'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('settings_lift_points_btn')), findsOneWidget);
      expect(find.text('0/10 confirmate azi'), findsOneWidget);

      // 3. Open Lift Points screen
      await tester.tap(find.byKey(const Key('settings_lift_points_btn')));
      await tester.pumpAndSettle();
      expect(find.text('Puncte instalații'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('lift_point_row_capra-neagra-a')),
          matching: find.text('Neverificat azi'),
        ),
        findsOneWidget,
      );

      // 4. 1-tap Confirm on Capra Neagră (A) -> shows "Confirmat de Alex Munteanu"
      await tester.tap(find.byKey(const Key('lift_pts_confirm_capra-neagra-a')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('lift_point_row_capra-neagra-a')),
          matching: find.text('Confirmat de Alex Munteanu'),
        ),
        findsOneWidget,
      );
      expect(find.text('1/10 confirmate azi'), findsOneWidget);

      // 5. Increment Postăvarul Express (C) from 6 -> 7 pts (used 3 times today in active camp)
      await tester.ensureVisible(
        find.byKey(const Key('lift_pts_plus_postavaru-express-c')),
      );
      await tester.tap(
        find.byKey(const Key('lift_pts_plus_postavaru-express-c')),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('lift_point_row_postavaru-express-c')),
          matching: find.text('7 pct'),
        ),
        findsOneWidget,
      );

      // Tapping Save opens retroactive confirmation dialog -> choose Update today (3)
      await tester.tap(
        find.byKey(const Key('lift_pts_save_postavaru-express-c')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('retroactive_update_today_btn')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('retroactive_update_today_btn')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('lift_point_row_postavaru-express-c')),
          matching: find.text('Confirmat de Alex Munteanu'),
        ),
        findsOneWidget,
      );

      // 6. Scroll back to summary card and confirm all remaining 8 unverified lifts in 1 tap
      await tester.drag(find.byType(ListView).last, const Offset(0, 600));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('confirm_all_unverified_lifts_btn')),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Toate cele 10 instalații sunt confirmate pentru azi'),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('confirm_all_unverified_lifts_btn')),
        findsNothing,
      );

      // 7. Go back to Group tab -> verify retroactive update changed 18 pct -> 21 pct
      //    and Add Lift modal shows "Confirmat de Alex Munteanu" on Postăvarul Express (C)
      await tester.tap(find.text('Grupa Mea'));
      await tester.pumpAndSettle();
      expect(find.text('21 pct'), findsOneWidget);

      await tester.tap(find.byKey(const Key('open_add_lift_btn')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('lift_option_postavaru-express-c')),
          matching: find.text('Confirmat de Alex Munteanu'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      // 8. Return to Lift Points -> Reset to defaults (syncing today back to 6 pts = 18 pct)
      await tester.tap(find.text('Setări'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('lift_points_menu_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('reset_lift_points_menu_item')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('confirm_reset_lifts_with_today_btn')),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Grupa Mea'));
      await tester.pumpAndSettle();
      expect(find.text('18 pct'), findsOneWidget);

      // Let AppSnackBar dismiss cleanly
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
    },
  );
}
