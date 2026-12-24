import 'package:flutter/material.dart';
import 'package:flutter_core_ui/flutter_core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pdf_points/app.dart';
import 'package:pdf_points/core/l10n/app_lang.dart';
import 'package:pdf_points/core/providers/app_providers.dart';
import 'package:pdf_points/core/providers/tracking_controller.dart';
import 'package:pdf_points/data/demo/demo_store.dart';
import 'package:pdf_points/domain/logic/gpx_analyzer.dart';
import 'package:pdf_points/domain/logic/gpx_logic.dart';
import 'package:pdf_points/domain/models/camp_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

bool _flutterSurfaceConverted = false;

/// Resets per-test surface conversion flag (Flutter restores the SurfaceView
/// between separate `testWidgets` blocks on Android).
void resetEmulatorSurfaceConversion() {
  _flutterSurfaceConverted = false;
}

/// Captures a real GPU-rendered PNG screenshot from the booted Android/iOS
/// emulator while asserting zero uncaught framework/overflow exceptions.
Future<void> captureEmulatorShot(
  IntegrationTestWidgetsFlutterBinding binding,
  WidgetTester tester,
  String name, {
  Duration settleDelay = const Duration(milliseconds: 250),
}) async {
  await tester.pump(settleDelay);
  final uncaught = tester.takeException();
  expect(
    uncaught,
    isNull,
    reason: 'UI exception/overflow detected before capturing $name: $uncaught',
  );
  if (!_flutterSurfaceConverted) {
    await binding.convertFlutterSurfaceToImage();
    _flutterSurfaceConverted = true;
  }
  await tester.pump();
  await binding.takeScreenshot(name);
}

/// Pumps [PdfPointsApp] in isolated offline Demo Mode (`firebaseReady = false`)
/// with explicit language and Light/Dark theme saved into SharedPreferences.
Future<void> pumpEmulatorDemoApp(
  WidgetTester tester, {
  required AppLang lang,
  required bool darkMode,
  bool demoMode = true,
  List<Override> extraOverrides = const [],
}) async {
  AppSnackBar.instance.clear();
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString('pdf_points_lang', lang.code);
  await prefs.setString('pdf_points_theme', darkMode ? 'dark' : 'light');
  await prefs.remove('pdf_points_last_camp_id');

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        firebaseReadyProvider.overrideWithValue(false),
        isDemoModeProvider.overrideWith((ref) => demoMode),
        isOnlineProvider.overrideWith((ref) => Stream.value(true)),
        forceSimulatedGpsProvider.overrideWithValue(true),
        ...extraOverrides,
      ],
      child: const PdfPointsApp(),
    ),
  );
  await tester.pumpAndSettle(const Duration(milliseconds: 300));
}

/// Dismisses the topmost modal / Wolt sheet / dialog via root Navigator.
Future<void> dismissOpenModal(WidgetTester tester) async {
  final navState = tester.state<NavigatorState>(find.byType(Navigator).first);
  if (navState.canPop()) {
    navState.pop();
    await tester.pumpAndSettle();
  }
}

/// Asserts on the real edge-to-edge screen that [fabFinder] sits strictly above
/// `floating_nav_dock` with zero overlap.
void assertFabAboveDockOnDevice(WidgetTester tester, Finder fabFinder) {
  final dock = find.byKey(const Key('floating_nav_dock'));
  expect(dock, findsOneWidget);
  expect(fabFinder, findsOneWidget);
  final dockRect = tester.getRect(dock);
  final fabRect = tester.getRect(fabFinder);
  expect(
    fabRect.bottom,
    lessThan(dockRect.top),
    reason: 'FAB bottom (${fabRect.bottom}) overlapped Dock top (${dockRect.top})',
  );
}

/// Builds admin demo overrides with pending, active, deactivated, and blocked users.
List<Override> buildAdminTourOverrides(LocalDemoStore store) {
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
      uid: 'u-pend-emu',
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
      uid: 'u-deact-emu',
      role: UserRole.instructor,
      firstName: 'Dan',
      lastName: 'Ionescu',
      email: 'dan@pdf.ro',
      phone: '+491701234567',
      active: false,
      deactivated: true,
    ),
    AppUser(
      uid: 'u-blk-emu',
      role: UserRole.instructor,
      firstName: 'Bloc',
      lastName: 'User',
      email: 'bloc@pdf.ro',
      active: false,
      blocked: true,
    ),
  ]);
  return [
    currentUserProvider.overrideWith((ref) => Stream.value(adminUser)),
    demoStoreProvider.overrideWithValue(store),
  ];
}

/// Synthetic Poiana Brașov GPX draft (Ruia J ascent + Drumul Roșu descent)
/// so `GpxTrimSheet` exercises Detected Pistes + Missed Lift 1-tap UI live.
GpxDraftForTrim buildSyntheticPoianaTrimDraft() {
  final t0 = DateTime.utc(2027, 1, 14, 9, 42);
  final ruia = kPoianaLiftCorridors.firstWhere((l) => l.liftId == 'ruia-j');
  final drumulRosu =
      kPoianaPisteCorridors.firstWhere((p) => p.id == 'drumul-rosu');

  final pts = <GpxPoint>[];
  int step = 0;

  void addLeg(
    List<GeoCoord> wps,
    double startAlt,
    double endAlt,
    int perLeg,
  ) {
    final total = (wps.length - 1) * perLeg;
    int localStep = 0;
    for (int i = 0; i < wps.length - 1; i++) {
      final a = wps[i];
      final b = wps[i + 1];
      final count = i == wps.length - 2 ? perLeg + 1 : perLeg;
      for (int j = 0; j < count; j++) {
        final f = j / perLeg;
        final gf = total == 0 ? 0.0 : localStep / total;
        pts.add(
          GpxPoint(
            lat: a.lat + (b.lat - a.lat) * f,
            lng: a.lng + (b.lng - a.lng) * f,
            altitudeM: startAlt + (endAlt - startAlt) * gf,
            timestamp: t0.add(Duration(seconds: step * 18)),
          ),
        );
        step++;
        localStep++;
      }
    }
  }

  addLeg([ruia.bottom, ruia.top], 1310, 1720, 6);
  addLeg(drumulRosu.centerline, 1720, 1050, 4);

  return GpxDraftForTrim(
    points: pts,
    startedAt: pts.first.timestamp,
    endedAt: pts.last.timestamp,
    suggestion: GpxLogic.suggestTrimRange(pts),
  );
}
