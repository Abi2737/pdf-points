import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_points/core/auth/biometric_controller.dart';
import 'package:pdf_points/core/providers/app_providers.dart';
import 'package:pdf_points/core/providers/tracking_controller.dart';
import 'package:pdf_points/domain/models/camp_models.dart';

import '../../helpers/test_app_helpers.dart';

void main() {
  testWidgets(
    'LoginScreen hides Demo Mode, places Google below Sign In, and shows deleted-request banner when flagged',
    (tester) async {
      configureTestViewport(tester);

      await pumpPdfPointsApp(
        tester,
        overrides: [
          firebaseReadyProvider.overrideWithValue(false),
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          authDeletedBannerProvider.overrideWith((ref) => true),
        ],
      );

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
      configureTestViewport(tester);

      const pendingUser = AppUser(
        uid: 'u-pending',
        role: UserRole.instructor,
        firstName: 'Test',
        lastName: 'Instructor',
        email: 'test@example.com',
        active: false,
      );
      await pumpPdfPointsApp(
        tester,
        overrides: [
          firebaseReadyProvider.overrideWithValue(false),
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          currentUserProvider.overrideWith((ref) => Stream.value(pendingUser)),
        ],
      );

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
      configureTestViewport(tester);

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
      await pumpPdfPointsApp(
        tester,
        overrides: [
          firebaseReadyProvider.overrideWithValue(false),
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          currentUserProvider.overrideWith((ref) => Stream.value(pendingWithCode)),
        ],
      );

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
    'Registration form auto-capitalizes names, enforces mandatory phone, and validates fields live',
    (tester) async {
      configureTestViewport(tester);

      await pumpPdfPointsApp(
        tester,
        overrides: [
          firebaseReadyProvider.overrideWithValue(false),
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
        ],
      );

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
      configureTestViewport(tester);

      final fakeBio = FakeBiometricAdapter(available: true, authResult: true);

      await pumpPdfPointsApp(
        tester,
        overrides: [
          firebaseReadyProvider.overrideWithValue(false),
          isDemoModeProvider.overrideWith((ref) => true),
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          biometricPlatformAdapterProvider.overrideWithValue(fakeBio),
          mapTileProviderProvider.overrideWithValue(TransparentTileProvider()),
        ],
      );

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
    'PendingActivationScreen: rejected banner preserves personal details & RO<->EN switch re-translates error banner and field errors live',
    (tester) async {
      configureTestViewport(tester);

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

      await pumpPdfPointsApp(
        tester,
        overrides: [
          firebaseReadyProvider.overrideWithValue(false),
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          currentUserProvider.overrideWith(
            (ref) => Stream.value(rejectedPendingUser),
          ),
        ],
      );

      // Rejected banner is shown with camp name and personal details preserved in controllers
      expect(find.byKey(const Key('pending_rejected_banner')), findsOneWidget);
      expect(find.textContaining('Tabăra Test'), findsOneWidget);
      expect(
        tester
            .widget<TextFormField>(find.byKey(const Key('pending_first_name_input')))
            .controller!
            .text,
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
      configureTestViewport(tester);

      const blockedUser = AppUser(
        uid: 'u-blocked',
        role: UserRole.instructor,
        firstName: 'Ion',
        lastName: 'Participant',
        email: 'participant@example.com',
        active: false,
        blocked: true,
      );

      await pumpPdfPointsApp(
        tester,
        overrides: [
          firebaseReadyProvider.overrideWithValue(false),
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          currentUserProvider.overrideWith((ref) => Stream.value(blockedUser)),
        ],
      );

      expect(find.byKey(const Key('pending_blocked_card')), findsOneWidget);
      expect(find.text('Aplicație exclusiv pentru instructori'), findsOneWidget);
      expect(find.byKey(const Key('camp_invite_code_input')), findsNothing);
      expect(find.byKey(const Key('pending_first_name_input')), findsNothing);
      expect(find.byKey(const Key('pending_logout_btn')), findsOneWidget);
    },
  );
}
