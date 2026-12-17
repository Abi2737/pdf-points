import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_points/app.dart';
import 'package:pdf_points/core/providers/app_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Demo Mode end-to-end flow: login -> select camp -> add lift -> WhatsApp report',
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

    // 1. Starts on LoginScreen with Offline Demo Mode button
    final demoBtn = find.byKey(const Key('enter_demo_mode_btn'));
    expect(demoBtn, findsOneWidget);
    await tester.ensureVisible(demoBtn);
    await tester.tap(demoBtn);
    await tester.pumpAndSettle();

    // 2. Navigates to SelectCampScreen showing demo camps
    final adultCampCard = find.byKey(const Key('camp_card_camp-adulti-2027'));
    expect(adultCampCard, findsOneWidget);
    await tester.tap(adultCampCard);
    await tester.pumpAndSettle();

    // 3. Opens GroupScreen with students, live card balance & Add Lift button
    expect(find.text('Andrei Popescu'), findsOneWidget);
    expect(find.text('Maria Ionescu'), findsOneWidget);
    expect(find.text('262 pct'), findsOneWidget); // 40 + 240 - 18 = 262
    expect(find.byKey(const Key('open_add_lift_btn')), findsOneWidget);

    // 4. Opens AddLiftSheet and saves a lift (+6 pts x 3 people = -18 pts on card)
    await tester.tap(find.byKey(const Key('open_add_lift_btn')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('save_lift_btn')), findsOneWidget);
    await tester.tap(find.byKey(const Key('save_lift_btn')));
    await tester.pumpAndSettle();

    // 5. Points updated live: Andrei Popescu 6 -> 12 pct, card 262 -> 244 pct
    expect(find.text('12 pct'), findsAtLeastNWidgets(1));
    expect(find.text('244 pct'), findsOneWidget);

    // 6. Opens WhatsApp Report sheet and verifies formatted output
    await tester.tap(find.byKey(const Key('whatsapp_report_btn')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Andrei Popescu: 12 pct'), findsOneWidget);
    expect(find.textContaining('Total: 36 pct'), findsOneWidget);
  });
}
