import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_points/core/l10n/app_lang.dart';
import 'package:pdf_points/core/providers/app_providers.dart';
import 'package:pdf_points/core/router/widgets/floating_glass_dock.dart';
import 'package:pdf_points/data/demo/demo_camp_repository.dart';
import 'package:pdf_points/data/demo/demo_group_lift_repository.dart';
import 'package:pdf_points/data/demo/demo_store.dart';
import 'package:pdf_points/data/demo/demo_tracking_alert_repository.dart';
import 'package:pdf_points/data/demo/demo_user_admin_repository.dart';
import 'package:pdf_points/domain/models/camp_models.dart';

import '../helpers/ui_snapshot_helper.dart';

/// Layer 1 UI Matrix: Group sheets (PersonLifts Page 0/1, WhatsAppSummary),
/// Settings sheets/screens (EditProfile, ManageUsers 4 tabs), and Map & GPX
/// (MapAlertsScreen, 1-Tap Alerts Composer, GpxTrimSheet) across 412x915 EN Light
/// and 360x780 1.3x RO Dark.
void main() {
  setUpAll(() async {
    await ensureRealFontsLoadedForSnapshots();
  });

  List<dynamic> buildAdminOverrides(LocalDemoStore store) {
    const adminUser = AppUser(
      uid: 'instr-alex',
      role: UserRole.admin,
      firstName: 'Alex',
      lastName: 'Munteanu',
      email: 'alex.demo@pdf-camps.ro',
      phone: '0744100200',
      active: true,
    );
    store.setPendingUsersForTesting(const [
      AppUser(
        uid: 'u-pend-1',
        role: UserRole.instructor,
        firstName: 'Mihai',
        lastName: 'Popa',
        email: 'mihai@pdf.ro',
        phone: '+40722111000',
        active: false,
        requestedCampId: 'camp-adulti-2027',
        requestedCampName: 'Schi Adulți 1 — Poiana Brașov',
        requestedJoinCode: 'pdfiarna',
      ),
      AppUser(
        uid: 'u-deact-1',
        role: UserRole.instructor,
        firstName: 'Vlad',
        lastName: 'Marin',
        email: 'vlad@pdf.ro',
        active: false,
        deactivated: true,
      ),
      AppUser(
        uid: 'u-blk-1',
        role: UserRole.instructor,
        firstName: 'Dan',
        lastName: 'Test',
        email: 'dan@pdf.ro',
        active: false,
        blocked: true,
      ),
    ]);
    return [
      demoStoreProvider.overrideWithValue(store),
      campRepositoryProvider.overrideWithValue(LocalDemoCampRepository(store)),
      userAdminRepositoryProvider
          .overrideWithValue(LocalDemoUserAdminRepository(store)),
      groupLiftRepositoryProvider
          .overrideWithValue(LocalDemoGroupLiftRepository(store)),
      trackingAlertRepositoryProvider
          .overrideWithValue(LocalDemoTrackingAlertRepository(store)),
      currentUserProvider.overrideWith((ref) => Stream.value(adminUser)),
    ];
  }

  testWidgets(
    'PersonLiftsSheet (Page 0 & Page 1 + keyboard), WhatsAppSummarySheet, EditProfileSheet on 360x780 1.3x Dark RO & 412x915 Light EN',
    (tester) async {
      final keyRo = await pumpUiMatrixApp(
        tester,
        size: const Size(360, 780),
        textScale: 1.3,
        lang: AppLang.ro,
        darkMode: true,
      );

      // Open camp -> GroupScreen
      await tester.tap(find.byKey(const Key('camp_card_camp-adulti-2027')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open_camp_in_group_btn')));
      await tester.pumpAndSettle();

      // 1. WhatsAppSummarySheet
      await tester.tap(find.byKey(const Key('whatsapp_report_btn')));
      await tester.pumpAndSettle();
      await captureUiSnapshot(tester, keyRo, '26_whatsapp_report_ro_dark_360');
      await dismissTopModal(tester);

      // 2. PersonLiftsSheet Page 0 -> Page 1 (Edit phone / notes + keyboard)
      await tester.tap(find.text('Andrei Popescu'));
      await tester.pumpAndSettle();
      await captureUiSnapshot(tester, keyRo, '27_person_lifts_p0_ro_dark_360');

      await tester.ensureVisible(
        find.byKey(const Key('edit_student_details_btn')),
      );
      await tester.tap(find.byKey(const Key('edit_student_details_btn')));
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      await tester.pumpAndSettle();
      await captureUiSnapshot(
        tester,
        keyRo,
        '28_person_edit_p1_ro_dark_keyboard',
      );
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pumpAndSettle();
      await dismissTopModal(tester);

      // 3. Settings -> EditProfileSheet (with keyboard)
      await tester.tap(find.text('Setări'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('edit_profile_btn')));
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      await tester.pumpAndSettle();
      await captureUiSnapshot(
        tester,
        keyRo,
        '29_edit_profile_ro_dark_keyboard',
      );
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pumpAndSettle();
      await dismissTopModal(tester);
    },
  );

  testWidgets(
    'ManageUsersScreen (all 4 tabs) on 360x780 1.3x RO Dark & 412x915 EN Light',
    (tester) async {
      final store = LocalDemoStore();
      final overrides = buildAdminOverrides(store).cast<Override>();

      final keyRo = await pumpUiMatrixApp(
        tester,
        size: const Size(360, 780),
        textScale: 1.3,
        lang: AppLang.ro,
        darkMode: true,
        demoMode: false,
        extraOverrides: overrides,
      );

      await tester.tap(find.text('Setări'));
      await tester.pumpAndSettle();
      // Verify Offline Poiana Map sheet opens cleanly on 360x780 1.3x Dark RO
      await tester.drag(find.byType(ListView).last, const Offset(0, -350));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('settings_offline_map_btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('offline_map_status_text')), findsOneWidget);
      await captureUiSnapshot(tester, keyRo, '29b_offline_map_sheet_ro_dark');
      await dismissTopModal(tester);

      await tester.drag(find.byType(ListView).last, const Offset(0, -350));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('admin_manage_users_btn')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('users_tab_pending')), findsOneWidget);
      await captureUiSnapshot(tester, keyRo, '30_manage_users_pending_ro_360');

      await tester.tap(find.byKey(const Key('users_tab_active')));
      await tester.pumpAndSettle();
      await captureUiSnapshot(tester, keyRo, '31_manage_users_active_ro_360');

      await tester.ensureVisible(find.byKey(const Key('users_tab_deactivated')));
      await tester.tap(find.byKey(const Key('users_tab_deactivated')));
      await tester.pumpAndSettle();
      await captureUiSnapshot(tester, keyRo, '32_manage_users_deact_ro_360');

      await tester.ensureVisible(find.byKey(const Key('users_tab_blocked')));
      await tester.tap(find.byKey(const Key('users_tab_blocked')));
      await tester.pumpAndSettle();
      await captureUiSnapshot(tester, keyRo, '33_manage_users_blocked_ro_360');
    },
  );

  testWidgets(
    'MapAlertsScreen, 1-Tap Alerts Composer Sheet, and GpxTrimSheet on 412x915 EN Light & 360x780 1.3x RO Dark',
    (tester) async {
      // 1. 412x915 Light EN — Map, Alerts Sheet (overview + detail), GpxTrimSheet
      final keyEn = await pumpUiMatrixApp(
        tester,
        size: const Size(412, 915),
        lang: AppLang.en,
        darkMode: false,
      );

      // Select active camp so Map has group students & alerts
      await tester.tap(find.byKey(const Key('camp_card_camp-adulti-2027')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open_camp_in_group_btn')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Map'));
      await tester.pumpAndSettle();

      // Verify Map bottom controls sit strictly above FloatingGlassDock
      final alertBtnRect =
          tester.getRect(find.byKey(const Key('open_alerts_sheet_btn')));
      final dockRect = tester.getRect(find.byType(FloatingGlassDock));
      expect(
        alertBtnRect.bottom,
        lessThanOrEqualTo(dockRect.top),
        reason: 'Map bottom action bar must sit strictly above FloatingGlassDock',
      );
      await captureUiSnapshot(tester, keyEn, '34_map_en_light');

      // Open 1-Tap Alerts Sheet -> Lost student detail with keyboard
      await tester.tap(find.byKey(const Key('open_alerts_sheet_btn')));
      await tester.pumpAndSettle();
      await captureUiSnapshot(tester, keyEn, '35_alerts_overview_en_light');

      await tester.tap(find.byKey(const Key('alert_type_lost')));
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      await tester.pumpAndSettle();
      await captureUiSnapshot(tester, keyEn, '36_alerts_detail_en_keyboard');
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.close).last);
      await tester.pumpAndSettle();

      // Start simulated GPX -> pump ticks -> Stop GPX -> inspect GpxTrimSheet!
      await tester.tap(find.byKey(const Key('toggle_gpx_record_btn')));
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('toggle_gpx_record_btn')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('trim_save_only_btn')), findsOneWidget);
      await captureUiSnapshot(tester, keyEn, '37_gpx_trim_en_light');

      // Discard GPX cleanly so no lingering timers remain
      await tester.ensureVisible(find.byKey(const Key('trim_discard_btn')));
      await tester.tap(find.byKey(const Key('trim_discard_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm_discard_gpx_btn')));
      await tester.pumpAndSettle();

      // 2. 360x780 1.3x Dark RO — Map + Alerts Sheet
      final keyRo = await pumpUiMatrixApp(
        tester,
        size: const Size(360, 780),
        textScale: 1.3,
        lang: AppLang.ro,
        darkMode: true,
      );
      await tester.tap(find.byKey(const Key('camp_card_camp-adulti-2027')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open_camp_in_group_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hartă'));
      await tester.pumpAndSettle();
      await captureUiSnapshot(tester, keyRo, '38_map_ro_dark_360');

      await tester.tap(find.byKey(const Key('open_alerts_sheet_btn')));
      await tester.pumpAndSettle();
      await captureUiSnapshot(tester, keyRo, '39_alerts_ro_dark_360');
    },
  );
}
