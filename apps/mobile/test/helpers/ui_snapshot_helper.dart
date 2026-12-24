import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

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
