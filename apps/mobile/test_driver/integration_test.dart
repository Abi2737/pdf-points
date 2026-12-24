import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

/// Host-side driver for `integration_test/demo_visual_tour_test.dart`.
/// Saves every real device/emulator screenshot into gitignored
/// `test/_visual_snapshots/emulator/<name>.png`.
Future<void> main() async {
  await integrationDriver(
    onScreenshot: (
      String name,
      List<int> bytes, [
      Map<String, Object?>? args,
    ]) async {
      final outDir = Directory('test/_visual_snapshots/emulator');
      if (!outDir.existsSync()) {
        outDir.createSync(recursive: true);
      }
      final file = File('${outDir.path}/$name.png');
      await file.writeAsBytes(bytes);
      return true;
    },
  );
}
