import 'package:flutter/material.dart';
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

/// Layer 1 UI Matrix: Auth (Login, Register, Pending states) & Camps screens/modals
/// across `412x915` edge-to-edge Light EN and `360x780` 1.3x Dark RO.
void main() {
  setUpAll(() async {
    await ensureRealFontsLoadedForSnapshots();
  });

  testWidgets(
    'LoginScreen (Login + validation errors + Register + open keyboard) on 412x915 EN Light & 360x780 1.3x RO Dark',
    (tester) async {
      // 1. 412x915 Light EN — Login + validation error state
      final keyEn = await pumpUiMatrixApp(
        tester,
        size: const Size(412, 915),
        lang: AppLang.en,
        darkMode: false,
        demoMode: false,
        extraOverrides: [
          currentUserProvider.overrideWith((ref) => Stream.value(null)),
        ],
      );
      expect(find.byKey(const Key('email_sign_in_btn')), findsOneWidget);
      await tester.tap(find.byKey(const Key('email_sign_in_btn')));
      await tester.pumpAndSettle();
      await captureUiSnapshot(tester, keyEn, '10_login_en_light_errors');

      // Switch to Register mode with simulated keyboard open
      await tester.ensureVisible(
        find.byKey(const Key('toggle_register_mode_btn')),
      );
      await tester.tap(find.byKey(const Key('toggle_register_mode_btn')));
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      await tester.pumpAndSettle();
      await captureUiSnapshot(tester, keyEn, '11_register_en_light_keyboard');
      tester.view.viewInsets = FakeViewPadding.zero;
    },
  );

  testWidgets(
    'LoginScreen Register mode on 360x780 1.3x RO Dark with validation errors & keyboard',
    (tester) async {
      final keyRo = await pumpUiMatrixApp(
        tester,
        size: const Size(360, 780),
        textScale: 1.3,
        lang: AppLang.ro,
        darkMode: true,
        demoMode: false,
        extraOverrides: [
          currentUserProvider.overrideWith((ref) => Stream.value(null)),
        ],
      );
      await tester.ensureVisible(
        find.byKey(const Key('toggle_register_mode_btn')),
      );
      await tester.tap(find.byKey(const Key('toggle_register_mode_btn')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('email_sign_in_btn')));
      await tester.tap(find.byKey(const Key('email_sign_in_btn')));
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      await tester.pumpAndSettle();
      await captureUiSnapshot(tester, keyRo, '12_register_ro_dark_360_13x');
      tester.view.viewInsets = FakeViewPadding.zero;
    },
  );

  testWidgets(
    'PendingActivationScreen all 5 states (code, waiting, rejected, blocked, deactivated) on 360x780 1.3x Dark RO & 412x915 Light EN',
    (tester) async {
      const states = <({String tag, AppLang lang, bool dark, Size size, double scale, AppUser user})>[
        (
          tag: '13_pending_code_ro_dark_360',
          lang: AppLang.ro,
          dark: true,
          size: Size(360, 780),
          scale: 1.3,
          user: AppUser(
            uid: 'u-p1',
            role: UserRole.instructor,
            firstName: 'Ion',
            lastName: 'Popescu',
            email: 'ion@pdf.ro',
            phone: '+40722111222',
            active: false,
          ),
        ),
        (
          tag: '14_pending_waiting_en_light',
          lang: AppLang.en,
          dark: false,
          size: Size(412, 915),
          scale: 1.0,
          user: AppUser(
            uid: 'u-p2',
            role: UserRole.instructor,
            firstName: 'Ion',
            lastName: 'Popescu',
            email: 'ion@pdf.ro',
            phone: '+40722111222',
            active: false,
            requestedCampId: 'camp-adulti-2027',
            requestedCampName: 'Schi Adulți 1 — Poiana Brașov',
            requestedJoinCode: 'pdfiarna',
          ),
        ),
        (
          tag: '15_pending_rejected_ro_dark_360',
          lang: AppLang.ro,
          dark: true,
          size: Size(360, 780),
          scale: 1.3,
          user: AppUser(
            uid: 'u-p3',
            role: UserRole.instructor,
            firstName: 'Ion',
            lastName: 'Popescu',
            email: 'ion@pdf.ro',
            active: false,
            rejectedCampName: 'Tabără Adulți 2027',
          ),
        ),
        (
          tag: '16_pending_blocked_en_light',
          lang: AppLang.en,
          dark: false,
          size: Size(412, 915),
          scale: 1.0,
          user: AppUser(
            uid: 'u-p4',
            role: UserRole.instructor,
            firstName: 'Ion',
            lastName: 'Popescu',
            email: 'ion@pdf.ro',
            active: false,
            blocked: true,
          ),
        ),
        (
          tag: '17_pending_deactivated_ro_dark_360',
          lang: AppLang.ro,
          dark: true,
          size: Size(360, 780),
          scale: 1.3,
          user: AppUser(
            uid: 'u-p5',
            role: UserRole.instructor,
            firstName: 'Ion',
            lastName: 'Popescu',
            email: 'ion@pdf.ro',
            active: false,
            deactivated: true,
          ),
        ),
      ];

      for (final s in states) {
        final key = await pumpUiMatrixApp(
          tester,
          size: s.size,
          textScale: s.scale,
          lang: s.lang,
          darkMode: s.dark,
          demoMode: false,
          extraOverrides: [
            currentUserProvider.overrideWith((ref) => Stream.value(s.user)),
          ],
        );
        expect(find.byKey(const Key('pending_logout_btn')), findsOneWidget);
        await captureUiSnapshot(tester, key, s.tag);
      }
    },
  );

  testWidgets(
    'SelectCampScreen, CampDetailScreen, CreateCamp, ImportExcel, EditCamp on 412x915 EN Light & 360x780 1.3x RO Dark',
    (tester) async {
      final store = LocalDemoStore();
      const adminUser = AppUser(
        uid: 'instr-alex',
        role: UserRole.admin,
        firstName: 'Alex',
        lastName: 'Munteanu',
        email: 'alex.demo@pdf-camps.ro',
        phone: '0744100200',
        active: true,
      );

      final extra = [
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

      // 1. 412x915 Light EN — SelectCampScreen + FAB strictly above Dock
      final keyEn = await pumpUiMatrixApp(
        tester,
        size: const Size(412, 915),
        lang: AppLang.en,
        darkMode: false,
        demoMode: true,
        extraOverrides: extra,
      );
      final fabRect =
          tester.getRect(find.byKey(const Key('add_camp_expand_fab')));
      final dockRect = tester.getRect(find.byType(FloatingGlassDock));
      expect(
        fabRect.bottom,
        lessThanOrEqualTo(dockRect.top),
        reason: 'SelectCamp FAB must sit strictly above FloatingGlassDock',
      );
      await captureUiSnapshot(tester, keyEn, '18_select_camp_en_light');

      // Expand FAB -> open Create Camp sheet (with open keyboard)
      await tester.tap(find.byKey(const Key('add_camp_expand_fab')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('fab_create_manual')));
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      await tester.pumpAndSettle();
      await captureUiSnapshot(tester, keyEn, '19_create_camp_en_keyboard');
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pumpAndSettle();
      await dismissTopModal(tester);

      // Open Import Excel sheet
      await tester.tap(find.byKey(const Key('add_camp_expand_fab')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('fab_import_excel')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('pick_excel_files_btn')), findsOneWidget);
      await captureUiSnapshot(tester, keyEn, '20_import_excel_en_light');
      await dismissTopModal(tester);

      // Open CampDetailScreen -> EditCampSheet
      await tester.tap(find.byKey(const Key('camp_card_camp-adulti-2027')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('open_camp_in_group_btn')), findsOneWidget);
      await captureUiSnapshot(tester, keyEn, '21_camp_detail_en_light');

      await tester.tap(find.byKey(const Key('edit_camp_btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('edit_camp_name_input')), findsOneWidget);
      await captureUiSnapshot(tester, keyEn, '22_edit_camp_en_light');
      await dismissTopModal(tester);

      // 2. 360x780 1.3x Dark RO — SelectCamp + CampDetail + EditCamp
      final keyRo = await pumpUiMatrixApp(
        tester,
        size: const Size(360, 780),
        textScale: 1.3,
        lang: AppLang.ro,
        darkMode: true,
        demoMode: true,
        extraOverrides: extra,
      );
      await captureUiSnapshot(tester, keyRo, '23_select_camp_ro_dark_360');
      await tester.tap(find.byKey(const Key('camp_card_camp-adulti-2027')));
      await tester.pumpAndSettle();
      await captureUiSnapshot(tester, keyRo, '24_camp_detail_ro_dark_360');
      await tester.tap(find.byKey(const Key('edit_camp_btn')));
      await tester.pumpAndSettle();
      await captureUiSnapshot(tester, keyRo, '25_edit_camp_ro_dark_360');
    },
  );
}
