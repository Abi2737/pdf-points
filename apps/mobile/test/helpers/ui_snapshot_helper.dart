import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_core_ui/flutter_core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_points/app.dart';
import 'package:pdf_points/core/l10n/app_lang.dart';
import 'package:pdf_points/core/providers/app_providers.dart';
import 'package:pdf_points/core/providers/map_style_providers.dart';
import 'package:pdf_points/core/providers/tracking_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_app_helpers.dart';

/// Enable local PNG snapshot export for AI / human visual QA via:
///   flutter test test/ui/ui_layout_matrix_test.dart --dart-define=SAVE_UI_SNAPSHOTS=true
const bool kSaveUiSnapshots =
    bool.fromEnvironment('SAVE_UI_SNAPSHOTS', defaultValue: false);

bool _fontsLoaded = false;

/// Loads real Roboto & MaterialIcons fonts from the local Flutter SDK cache so
/// both layout/overflow tests and exported PNGs measure & render real glyphs
/// instead of Flutter's artificially wide Ahem test boxes.
Future<void> ensureRealFontsLoadedForSnapshots() async {
  if (_fontsLoaded) return;
  _fontsLoaded = true;

  final fontsDir = _findMaterialFontsDir();
  if (fontsDir == null) return;

  for (final family in const [
    'Roboto',
    'FlutterTest',
    '.AppleSystemUIFont',
    'CupertinoSystemText',
    'CupertinoSystemDisplay',
  ]) {
    final loader = FontLoader(family);
    for (final name in const [
      'Roboto-Regular.ttf',
      'Roboto-Medium.ttf',
      'Roboto-Bold.ttf',
      'Roboto-Light.ttf',
    ]) {
      final file = File('${fontsDir.path}/$name');
      if (file.existsSync()) {
        final bytes = await file.readAsBytes();
        loader.addFont(Future.value(ByteData.sublistView(bytes)));
      }
    }
    await loader.load();
  }

  final iconsFile = File('${fontsDir.path}/MaterialIcons-Regular.otf');
  if (iconsFile.existsSync()) {
    final iconsLoader = FontLoader('MaterialIcons');
    final bytes = await iconsFile.readAsBytes();
    iconsLoader.addFont(Future.value(ByteData.sublistView(bytes)));
    await iconsLoader.load();
  }
}

Directory? _findMaterialFontsDir() {
  Directory dir = File(Platform.resolvedExecutable).parent;
  for (int i = 0; i < 8; i++) {
    final candidate = Directory('${dir.path}/artifacts/material_fonts');
    if (candidate.existsSync()) return candidate;
    final binCandidate =
        Directory('${dir.path}/bin/cache/artifacts/material_fonts');
    if (binCandidate.existsSync()) return binCandidate;
    final parent = dir.parent;
    if (parent.path == dir.path) break;
    dir = parent;
  }
  return null;
}

/// Captures a PNG of the root [RepaintBoundary] (tagged with [boundaryKey]) into
/// gitignored `test/_visual_snapshots/<name>.png` when [kSaveUiSnapshots] is true.
Future<void> captureUiSnapshot(
  WidgetTester tester,
  GlobalKey boundaryKey,
  String name,
) async {
  if (!kSaveUiSnapshots) return;
  await tester.runAsync(() async {
    final renderObj = boundaryKey.currentContext?.findRenderObject();
    if (renderObj is! RenderRepaintBoundary) return;
    final image = await renderObj.toImage(pixelRatio: 2.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (byteData == null) return;
    final outDir = Directory('test/_visual_snapshots');
    if (!outDir.existsSync()) {
      outDir.createSync(recursive: true);
    }
    final outFile = File('${outDir.path}/$name.png');
    await outFile.writeAsBytes(byteData.buffer.asUint8List());
  });
}

/// Default offline demo overrides for headless UI matrix tests.
List<Override> defaultMatrixDemoOverrides({
  bool demoMode = true,
  List<Override> extra = const [],
}) =>
    [
      firebaseReadyProvider.overrideWithValue(false),
      isDemoModeProvider.overrideWith((ref) => demoMode),
      isOnlineProvider.overrideWith((ref) => Stream.value(true)),
      mapTileProviderProvider.overrideWithValue(TransparentTileProvider()),
      vectorMapEnabledProvider.overrideWithValue(false),
      forceSimulatedGpsProvider.overrideWithValue(true),
      ...extra,
    ];

/// Pumps [PdfPointsApp] wrapped in a root [RepaintBoundary] configured with
/// explicit viewport size, edge-to-edge padding, text scale, dark mode, and locale.
Future<GlobalKey> pumpUiMatrixApp(
  WidgetTester tester, {
  required Size size,
  FakeViewPadding padding = const FakeViewPadding(top: 40, bottom: 24),
  double textScale = 1.0,
  bool darkMode = false,
  AppLang lang = AppLang.ro,
  bool demoMode = true,
  List<Override> extraOverrides = const [],
}) async {
  SharedPreferences.setMockInitialValues({
    'pdf_points_lang': lang.code,
    'pdf_points_theme': darkMode ? 'dark' : 'light',
  });
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  tester.view.padding = padding;
  tester.view.viewPadding = padding;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;

  addTearDown(() async {
    AppSnackBar.instance.clear();
    await tester.pump(const Duration(milliseconds: 250));
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    tester.view.reset();
  });

  final boundaryKey = GlobalKey();
  await tester.pumpWidget(
    RepaintBoundary(
      key: boundaryKey,
      child: ProviderScope(
        overrides: defaultMatrixDemoOverrides(
          demoMode: demoMode,
          extra: extraOverrides,
        ),
        child: const PdfPointsApp(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return boundaryKey;
}

/// Dismisses the topmost modal / dialog / Wolt sheet cleanly via the root Navigator.
Future<void> dismissTopModal(WidgetTester tester) async {
  final navState = tester.state<NavigatorState>(find.byType(Navigator).first);
  if (navState.canPop()) {
    navState.pop();
    await tester.pumpAndSettle();
  }
}
