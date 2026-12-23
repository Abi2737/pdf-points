import 'dart:typed_data';

import 'package:floating_app_snackbar/floating_app_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_points/app.dart';
import 'package:pdf_points/core/auth/biometric_controller.dart';
import 'package:pdf_points/core/router/modal_back_observer.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 1x1 transparent PNG so FlutterMap renders cleanly in headless widget tests without HTTP calls.
final _kTransparentPng = Uint8List.fromList(<int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

class TransparentTileProvider extends TileProvider {
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) {
    return MemoryImage(_kTransparentPng);
  }
}

class FakeBiometricAdapter implements BiometricPlatformAdapter {
  final bool available;
  final bool authResult;
  int enrollCalls = 0;
  int authCalls = 0;

  FakeBiometricAdapter({
    this.available = true,
    this.authResult = true,
  });

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<String?> enroll({
    required String uid,
    required String displayName,
    required String email,
    required String reason,
  }) async {
    enrollCalls++;
    return available ? 'test-cred-$uid' : null;
  }

  @override
  Future<bool> authenticate({
    required String credentialId,
    required String reason,
  }) async {
    authCalls++;
    return authResult;
  }
}

class FakeModalHistoryBridge implements ModalHistoryBridge {
  void Function(int token)? _handler;
  int _nextToken = 1;
  final List<int> activeTokens = [];

  @override
  void setBackHandler(void Function(int token)? handler) {
    _handler = handler;
  }

  @override
  int pushModal() {
    final token = _nextToken++;
    activeTokens.add(token);
    return token;
  }

  @override
  void popModal(int token) {
    activeTokens.remove(token);
  }

  void simulateBrowserBack() {
    if (activeTokens.isEmpty) return;
    final token = activeTokens.removeLast();
    _handler?.call(token);
  }
}

/// Configures SharedPreferences mock values and standard phone viewport size for widget tests.
void configureTestViewport(
  WidgetTester tester, {
  Size size = const Size(412, 915),
  double devicePixelRatio = 1.0,
  bool mockPrefs = true,
}) {
  if (mockPrefs) {
    SharedPreferences.setMockInitialValues({});
  }
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = devicePixelRatio;
  addTearDown(() async {
    AppSnackBar.instance.clear();
    await tester.pump(const Duration(milliseconds: 250));
    tester.view.reset();
  });
}

/// Pumps [PdfPointsApp] wrapped in a [ProviderScope] with the supplied [overrides] and settles.
Future<void> pumpPdfPointsApp(
  WidgetTester tester, {
  Key? scopeKey,
  required List<Override> overrides,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      key: scopeKey,
      overrides: overrides,
      child: const PdfPointsApp(),
    ),
  );
  await tester.pumpAndSettle();
}
