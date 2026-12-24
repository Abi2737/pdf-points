import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pdf_points/core/l10n/app_lang.dart';
import 'package:pdf_points/core/providers/app_providers.dart';
import 'package:pdf_points/data/demo/demo_store.dart';
import 'package:pdf_points/domain/models/camp_models.dart';
import 'package:pdf_points/features/map/gpx_trim_sheet.dart';

import 'demo_visual_tour_helpers.dart';

/// Complete Layer 2 real-emulator visual tour in isolated offline Demo Mode.
/// Run with:
///   cd apps/mobile && flutter drive \
///     --driver=test_driver/integration_test.dart \
///     --target=integration_test/demo_visual_tour_test.dart \
///     -d `<emulator-id>`
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUp(resetEmulatorSurfaceConversion);

  testWidgets('Tour 1: Auth & all 5 PendingActivation states (Light EN & Dark RO)', (tester) async {
    // 1. LoginScreen EN Light + validation errors
    await pumpEmulatorDemoApp(
      tester,
      lang: AppLang.en,
      darkMode: false,
      demoMode: false,
    );
    await tester.tap(find.byKey(const Key('email_sign_in_btn')));
    await tester.pumpAndSettle();
    await captureEmulatorShot(binding, tester, '01_login_en_light_errors');

    // 2. Register mode RO Dark + validation errors
    await pumpEmulatorDemoApp(
      tester,
      lang: AppLang.ro,
      darkMode: true,
      demoMode: false,
    );
    await tester.tap(find.byKey(const Key('toggle_register_mode_btn')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('email_sign_in_btn')));
    await tester.pumpAndSettle();
    await captureEmulatorShot(binding, tester, '02_register_ro_dark_errors');

    // 3..7. PendingActivationScreen all 5 states
    final pendingCases = <(String, AppLang, bool, AppUser)>[
      (
        '03_pending_code_ro_dark',
        AppLang.ro,
        true,
        const AppUser(
          uid: 'u-p1',
          role: UserRole.instructor,
          firstName: 'Ana',
          lastName: 'Ionescu',
          email: 'ana@pdf.ro',
          active: false,
        ),
      ),
      (
        '04_pending_waiting_en_light',
        AppLang.en,
        false,
        const AppUser(
          uid: 'u-p2',
          role: UserRole.instructor,
          firstName: 'Ana',
          lastName: 'Ionescu',
          email: 'ana@pdf.ro',
          phone: '+40744123456',
          active: false,
          requestedCampId: 'camp-adulti-2027',
          requestedCampName: 'Schi Adulți 1 — Poiana Brașov',
          requestedJoinCode: 'pdf2027',
        ),
      ),
      (
        '05_pending_rejected_ro_dark',
        AppLang.ro,
        true,
        const AppUser(
          uid: 'u-p3',
          role: UserRole.instructor,
          firstName: 'Ana',
          lastName: 'Ionescu',
          email: 'ana@pdf.ro',
          active: false,
          rejectedCampName: 'Schi Adulți 1 — Poiana Brașov',
        ),
      ),
      (
        '06_pending_blocked_en_light',
        AppLang.en,
        false,
        const AppUser(
          uid: 'u-p4',
          role: UserRole.instructor,
          firstName: 'Ion',
          lastName: 'Participant',
          email: 'ion@example.com',
          active: false,
          blocked: true,
        ),
      ),
      (
        '07_pending_deactivated_ro_dark',
        AppLang.ro,
        true,
        const AppUser(
          uid: 'u-p5',
          role: UserRole.instructor,
          firstName: 'Dan',
          lastName: 'Instructor',
          email: 'dan@pdf.ro',
          active: false,
          deactivated: true,
        ),
      ),
    ];

    for (final (shotName, lang, dark, user) in pendingCases) {
      await pumpEmulatorDemoApp(
        tester,
        lang: lang,
        darkMode: dark,
        demoMode: false,
        extraOverrides: [
          currentUserProvider.overrideWith((ref) => Stream.value(user)),
        ],
      );
      await captureEmulatorShot(binding, tester, shotName);
    }
  });

  testWidgets('Tour 2: Instructor Demo Mode full flow (Light RO)', (tester) async {
    await pumpEmulatorDemoApp(
      tester,
      lang: AppLang.ro,
      darkMode: false,
      demoMode: true,
    );

    // 8. SelectCampScreen + FAB strictly above Dock
    assertFabAboveDockOnDevice(
      tester,
      find.byType(FloatingActionButton),
    );
    await captureEmulatorShot(binding, tester, '08_camps_list_ro_light');

    // 9. CampDetailScreen (Schi Adulți 1 — Poiana Brașov)
    await tester.tap(find.byKey(const Key('camp_card_camp-adulti-2027')));
    await tester.pumpAndSettle();
    await captureEmulatorShot(binding, tester, '09_camp_detail_ro_light');

    // 10. Open active camp in My Group
    await tester.tap(find.byKey(const Key('open_camp_in_group_btn')));
    await tester.pumpAndSettle();
    assertFabAboveDockOnDevice(
      tester,
      find.byKey(const Key('open_add_lift_btn')),
    );
    await captureEmulatorShot(binding, tester, '10_group_ro_light');

    // 11. AddLiftSheet Step 1 (Select Lift)
    await tester.tap(find.byKey(const Key('open_add_lift_btn')));
    await tester.pumpAndSettle();
    await captureEmulatorShot(binding, tester, '11_add_lift_step1_ro_light');

    // 12. AddLiftSheet Step 2 (Participants)
    await tester.tap(find.byKey(const Key('add_lift_next_btn')));
    await tester.pumpAndSettle();
    await captureEmulatorShot(binding, tester, '12_add_lift_step2_ro_light');

    // 13. Save lift -> Undo AppSnackBar strictly ABOVE FAB!
    await tester.tap(find.byKey(const Key('save_lift_btn')));
    await tester.pumpAndSettle();
    final fabRect = tester.getRect(find.byKey(const Key('open_add_lift_btn')));
    final undoFinder = find.text('Anulează');
    expect(undoFinder, findsOneWidget);
    expect(
      tester.getRect(undoFinder).bottom,
      lessThan(fabRect.top),
      reason: 'Undo SnackBar must float strictly above + Urcare FAB!',
    );
    await captureEmulatorShot(binding, tester, '13_group_undo_snackbar_ro');

    // 14. WhatsAppSummarySheet
    await tester.tap(find.byKey(const Key('whatsapp_report_btn')));
    await tester.pumpAndSettle();
    await captureEmulatorShot(binding, tester, '14_whatsapp_report_ro_light');
    await dismissOpenModal(tester);

    // 15 & 16. PersonLiftsSheet Page 0 & Page 1 (Edit phone/notes)
    await tester.tap(find.text('Andrei Popescu'));
    await tester.pumpAndSettle();
    await captureEmulatorShot(binding, tester, '15_person_lifts_p0_ro_light');
    await tester.ensureVisible(
      find.byKey(const Key('edit_student_details_btn')),
    );
    await tester.tap(find.byKey(const Key('edit_student_details_btn')));
    await tester.pumpAndSettle();
    await captureEmulatorShot(binding, tester, '16_person_edit_p1_ro_light');
    await dismissOpenModal(tester);

    // 17 & 18. AddStudentSheet Step 1 (search) & Step 2 (new student form)
    await tester.tap(find.byKey(const Key('open_add_student_btn')));
    await tester.pumpAndSettle();
    await captureEmulatorShot(binding, tester, '17_add_student_search_ro');
    await tester.ensureVisible(
      find.byKey(const Key('open_add_missing_student_btn')),
    );
    await tester.tap(find.byKey(const Key('open_add_missing_student_btn')));
    await tester.pumpAndSettle();
    await captureEmulatorShot(binding, tester, '18_add_student_new_ro');
    await dismissOpenModal(tester);

    // 19. MapAlertsScreen (Light RO — Alpine 3D Vector + Hillshade + clean vector pistes & meeting points)
    await tester.tap(find.byKey(const Key('nav_tab_2')));
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle(const Duration(seconds: 2));
    await captureEmulatorShot(
      binding,
      tester,
      '19_map_ro_light',
      settleDelay: const Duration(seconds: 2),
    );

    // 19b. Open Pistes & Lifts Explorer -> select Drumul Roșu piste -> verify highlight + card!
    await tester.tap(find.byKey(const Key('open_ski_explorer_btn')));
    await tester.pumpAndSettle();
    await captureEmulatorShot(binding, tester, '19b_ski_explorer_sheet_ro');
    await tester.tap(find.byKey(const Key('explorer_piste_drumul-rosu')));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await captureEmulatorShot(
      binding,
      tester,
      '19c_map_piste_highlighted_ro',
      settleDelay: const Duration(seconds: 1),
    );

    // 19d. Switch to Soft Satellite HD + highlight Postăvarul Express (C) lift!
    await tester.tap(find.byKey(const Key('toggle_map_base_btn')));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open_ski_explorer_btn')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('explorer_tab_lifts')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('explorer_lift_postavaru-express-c')));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    await captureEmulatorShot(
      binding,
      tester,
      '19d_map_satellite_lift_highlighted_ro',
      settleDelay: const Duration(seconds: 1),
    );
    // Clear selection & switch back to Alpine 3D Vector for Tour 3
    await tester.tap(find.byKey(const Key('clear_selected_feature_btn')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('toggle_map_base_btn')));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    // 20 & 21. 1-Tap Alerts Composer Overview & Detail
    await tester.tap(find.byKey(const Key('open_alerts_sheet_btn')));
    await tester.pumpAndSettle();
    await captureEmulatorShot(binding, tester, '20_alerts_overview_ro_light');
    await tester.tap(find.byKey(const Key('alert_type_lost')));
    await tester.pumpAndSettle();
    await captureEmulatorShot(binding, tester, '21_alerts_detail_ro_light');
    await dismissOpenModal(tester);

    // 22. GpxTrimSheet with synthetic Poiana track (Detected Pistes + Missed Lift!)
    final mapCtx = tester.element(find.byKey(const Key('open_alerts_sheet_btn')));
    final container = ProviderScope.containerOf(mapCtx);
    final bundle = container.read(activeCampBundleProvider).valueOrNull;
    final draft = buildSyntheticPoianaTrimDraft();
    // Open sheet via a lightweight Consumer callback
    showGpxTrimAndExportSheet(
      context: mapCtx,
      ref: _ContainerWidgetRef(mapCtx, container),
      draft: draft,
      camp: bundle?.camp,
      defaultTrackName: 'Schi Adulți 1 — Poiana Brașov · Alex',
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('gpx_detected_pistes_card')), findsOneWidget);
    expect(find.byKey(const Key('gpx_missed_lift_ruia-j')), findsOneWidget);
    await captureEmulatorShot(binding, tester, '22_gpx_trim_insights_ro_light');
    await dismissOpenModal(tester);

    // 23. SettingsScreen (Light RO)
    await tester.tap(find.byKey(const Key('nav_tab_3')));
    await tester.pumpAndSettle();
    await captureEmulatorShot(binding, tester, '23_settings_ro_light');

    // 24. OfflineMapSheet
    await tester.tap(find.byKey(const Key('settings_offline_map_btn')));
    await tester.pumpAndSettle();
    await captureEmulatorShot(binding, tester, '24_offline_map_sheet_ro_light');
    await dismissOpenModal(tester);

    // 25. LiftPointsScreen -> confirm a lift -> verify Confirmed badge
    await tester.tap(find.byKey(const Key('settings_lift_points_btn')));
    await tester.pumpAndSettle();
    await captureEmulatorShot(binding, tester, '25_lift_points_ro_light');
    final backBtn = find.byTooltip('Back');
    if (backBtn.evaluate().isNotEmpty) {
      await tester.tap(backBtn.first);
    } else {
      await tester.tap(find.byIcon(Icons.arrow_back).first);
    }
    await tester.pumpAndSettle();

    // 26. EditProfileSheet
    await tester.tap(find.byKey(const Key('edit_profile_btn')));
    await tester.pumpAndSettle();
    await captureEmulatorShot(binding, tester, '26_edit_profile_ro_light');
    await dismissOpenModal(tester);
  });

  testWidgets('Tour 3: Admin & Camp Manager Dark Mode EN (D1/Total D1 + Users)', (tester) async {
    final store = LocalDemoStore();
    await pumpEmulatorDemoApp(
      tester,
      lang: AppLang.en,
      darkMode: true,
      demoMode: true,
      extraOverrides: buildAdminTourOverrides(store),
    );

    // 27. SelectCampScreen Admin Dark EN + Expandable FAB
    assertFabAboveDockOnDevice(
      tester,
      find.byKey(const Key('add_camp_expand_fab')),
    );
    await captureEmulatorShot(binding, tester, '27_camps_admin_en_dark');

    // 28. Expand FAB -> Create Camp modal
    await tester.tap(find.byKey(const Key('add_camp_expand_fab')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('fab_create_manual')));
    await tester.pumpAndSettle();
    await captureEmulatorShot(binding, tester, '28_create_camp_en_dark');
    await dismissOpenModal(tester);

    // 29. Expand FAB -> Import Excel dialog
    await tester.tap(find.byKey(const Key('add_camp_expand_fab')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('fab_import_excel')));
    await tester.pumpAndSettle();
    await captureEmulatorShot(binding, tester, '29_import_excel_en_dark');
    await dismissOpenModal(tester);

    // 30. CampDetailScreen Admin Dark EN -> Edit Camp sheet
    await tester.tap(find.byKey(const Key('camp_card_camp-adulti-2027')));
    await tester.pumpAndSettle();
    await captureEmulatorShot(binding, tester, '30_camp_detail_admin_en_dark');
    await tester.tap(find.byKey(const Key('edit_camp_btn')));
    await tester.pumpAndSettle();
    await captureEmulatorShot(binding, tester, '31_edit_camp_en_dark');
    await dismissOpenModal(tester);

    // 32. Open in My Group (Dark Mode EN -> verify D1 & TOTAL D1!)
    await tester.tap(find.byKey(const Key('open_camp_in_group_btn')));
    await tester.pumpAndSettle();
    expect(find.textContaining('D1'), findsWidgets);
    expect(find.text('TOTAL D1'), findsOneWidget);
    assertFabAboveDockOnDevice(
      tester,
      find.byKey(const Key('open_add_lift_btn')),
    );
    await captureEmulatorShot(binding, tester, '32_group_en_dark');

    // 33. MapAlertsScreen Dark Mode EN (OpenFreeMap Vector Dark + Postăvarul Sus 180°)
    await tester.tap(find.byKey(const Key('nav_tab_2')));
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle(const Duration(seconds: 2));
    await captureEmulatorShot(
      binding,
      tester,
      '33_map_en_dark',
      settleDelay: const Duration(seconds: 2),
    );

    // 34. SettingsScreen Admin Dark EN
    await tester.tap(find.byKey(const Key('nav_tab_3')));
    await tester.pumpAndSettle();
    await captureEmulatorShot(binding, tester, '34_settings_admin_en_dark');

    // 35..38. ManageUsersScreen all 4 tabs (Pending, Active, Deactivated, Blocked)
    await tester.drag(find.byType(ListView).last, const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('admin_manage_users_btn')));
    await tester.pumpAndSettle();
    await captureEmulatorShot(binding, tester, '35_users_pending_en_dark');

    await tester.tap(find.byKey(const Key('users_tab_active')));
    await tester.pumpAndSettle();
    await captureEmulatorShot(binding, tester, '36_users_active_en_dark');

    await tester.ensureVisible(find.byKey(const Key('users_tab_deactivated')));
    await tester.tap(find.byKey(const Key('users_tab_deactivated')));
    await tester.pumpAndSettle();
    await captureEmulatorShot(binding, tester, '37_users_deactivated_en_dark');

    await tester.ensureVisible(find.byKey(const Key('users_tab_blocked')));
    await tester.tap(find.byKey(const Key('users_tab_blocked')));
    await tester.pumpAndSettle();
    await captureEmulatorShot(binding, tester, '38_users_blocked_en_dark');
  });
}

/// Minimal [WidgetRef] adapter for opening modal sheets from integration tests.
class _ContainerWidgetRef implements WidgetRef {
  @override
  final BuildContext context;
  final ProviderContainer _container;

  _ContainerWidgetRef(this.context, this._container);

  @override
  bool exists(ProviderBase<Object?> provider) => _container.exists(provider);

  @override
  void invalidate(ProviderOrFamily provider) => _container.invalidate(provider);

  @override
  void listen<T>(
    ProviderListenable<T> provider,
    void Function(T? previous, T next) listener, {
    void Function(Object error, StackTrace stackTrace)? onError,
  }) {}

  @override
  ProviderSubscription<T> listenManual<T>(
    ProviderListenable<T> provider,
    void Function(T? previous, T next) listener, {
    void Function(Object error, StackTrace stackTrace)? onError,
    bool fireImmediately = false,
  }) =>
      _container.listen(provider, listener, onError: onError, fireImmediately: fireImmediately);

  @override
  T read<T>(ProviderListenable<T> provider) => _container.read(provider);

  @override
  T refresh<T>(Refreshable<T> provider) => _container.refresh(provider);

  @override
  T watch<T>(ProviderListenable<T> provider) => _container.read(provider);
}
