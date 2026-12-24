import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_core_ui/flutter_core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/providers/app_providers.dart';
import 'firebase_options.dart';

const bool _kLaunchDemoMode =
    bool.fromEnvironment('DEMO_MODE', defaultValue: false);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb) {
    await ScreenBreakpoints.applyPreferredOrientationsForCurrentView();
  }

  bool firebaseReady = false;
  if (!_kLaunchDemoMode) {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      firebaseReady = true;
      try {
        FirebaseFirestore.instance.settings = const Settings(
          persistenceEnabled: true,
          cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
        );
      } catch (e) {
        debugPrint('Firestore persistence settings skipped: $e');
      }
    } catch (e) {
      debugPrint('Firebase init skipped (Demo Mode remains available): $e');
    }
  }

  runApp(
    ProviderScope(
      overrides: [
        firebaseReadyProvider.overrideWithValue(firebaseReady),
        if (_kLaunchDemoMode) isDemoModeProvider.overrideWith((ref) => true),
      ],
      child: const PdfPointsApp(),
    ),
  );
}
