import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/demo/demo_repository.dart';
import '../../data/firebase/firebase_repository.dart';
import '../../domain/models/camp_models.dart';
import '../../domain/repositories/camp_repository.dart';
import '../l10n/app_strings.dart';

const _kLangPrefKey = 'pdf_points_lang';
const _kThemePrefKey = 'pdf_points_theme';

/// Overridden in main() after Firebase.initializeApp() attempt.
final firebaseReadyProvider = Provider<bool>((ref) => false);

/// Toggled when the user chooses "Intră în Mod Demo (Offline, fără cont)" on LoginScreen.
final isDemoModeProvider = StateProvider<bool>((ref) => false);

class AppLangNotifier extends StateNotifier<AppLang> {
  AppLangNotifier() : super(AppLang.ro) {
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kLangPrefKey);
      if (raw == 'en') state = AppLang.en;
    } catch (_) {}
  }

  Future<void> setLang(AppLang lang) async {
    state = lang;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kLangPrefKey, lang == AppLang.en ? 'en' : 'ro');
    } catch (_) {}
  }

  void toggle() => setLang(state == AppLang.ro ? AppLang.en : AppLang.ro);
}

final appLangProvider = StateNotifierProvider<AppLangNotifier, AppLang>(
  (ref) => AppLangNotifier(),
);

final stringsProvider = Provider<AppStrings>(
  (ref) => AppStrings(ref.watch(appLangProvider)),
);

class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  ThemeModeNotifier() : super(ThemeMode.light) {
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kThemePrefKey);
      if (raw == 'dark') state = ThemeMode.dark;
    } catch (_) {}
  }

  Future<void> setDark(bool dark) async {
    state = dark ? ThemeMode.dark : ThemeMode.light;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kThemePrefKey, dark ? 'dark' : 'light');
    } catch (_) {}
  }
}

final themeModeProvider = StateNotifierProvider<ThemeModeNotifier, ThemeMode>(
  (ref) => ThemeModeNotifier(),
);

/// Watches network connectivity status for the offline-first header pill.
final isOnlineProvider = StreamProvider<bool>((ref) async* {
  try {
    final connectivity = Connectivity();
    final initial = await connectivity.checkConnectivity();
    yield !initial.contains(ConnectivityResult.none);
    await for (final results in connectivity.onConnectivityChanged) {
      yield !results.contains(ConnectivityResult.none);
    }
  } catch (_) {
    yield true;
  }
});

final _demoAuthRepoProvider = Provider<LocalDemoAuthRepository>(
  (ref) => LocalDemoAuthRepository(),
);

final _demoCampRepoProvider = Provider<LocalDemoCampRepository>(
  (ref) => LocalDemoCampRepository(),
);

/// Backend-agnostic AuthRepository provider (Demo offline vs Firebase).
final authRepositoryProvider = Provider<AuthRepository?>((ref) {
  final isDemo = ref.watch(isDemoModeProvider);
  if (isDemo) return ref.watch(_demoAuthRepoProvider);
  final fbReady = ref.watch(firebaseReadyProvider);
  if (!fbReady) return null;
  return FirebaseAuthRepository();
});

/// Backend-agnostic CampDataRepository provider (Demo offline vs Firebase; NAS REST later).
final campRepositoryProvider = Provider<CampDataRepository>((ref) {
  final isDemo = ref.watch(isDemoModeProvider);
  final fbReady = ref.watch(firebaseReadyProvider);
  if (isDemo || !fbReady) {
    return ref.watch(_demoCampRepoProvider);
  }
  return FirebaseCampRepository();
});

/// Current authenticated user stream (null when signed out).
final currentUserProvider = StreamProvider<AppUser?>((ref) {
  final isDemo = ref.watch(isDemoModeProvider);
  if (isDemo) {
    return ref.watch(_demoAuthRepoProvider).watchCurrentUser();
  }
  final repo = ref.watch(authRepositoryProvider);
  if (repo == null) {
    return Stream.value(null);
  }
  return repo.watchCurrentUser();
});

/// Currently selected camp ID.
final activeCampIdProvider = StateProvider<String?>((ref) => null);

/// Currently selected ski day (YYYY-MM-DD).
final selectedSkiDayProvider = StateProvider<String?>((ref) => null);

/// All camps enrolled for the current user.
final enrolledCampsProvider = StreamProvider<List<Camp>>((ref) {
  final userAsync = ref.watch(currentUserProvider);
  final user = userAsync.valueOrNull;
  if (user == null || (!user.active && user.role != UserRole.admin)) {
    return Stream.value(const []);
  }
  final repo = ref.watch(campRepositoryProvider);
  return repo.watchEnrolledCamps(user.uid);
});

/// Live CampBundle stream for the active camp (works seamlessly offline via Firestore cache or Demo store).
final activeCampBundleProvider = StreamProvider<CampBundle?>((ref) {
  final campId = ref.watch(activeCampIdProvider);
  if (campId == null || campId.isEmpty) return Stream.value(null);
  final repo = ref.watch(campRepositoryProvider);
  return repo.watchCampBundle(campId);
});

/// Resolves the active ski day for the current camp (guarantees a valid day if skiDays is non-empty).
final effectiveSkiDayProvider = Provider<String>((ref) {
  final selected = ref.watch(selectedSkiDayProvider);
  final camp = ref.watch(activeCampBundleProvider).valueOrNull?.camp;
  if (camp == null || camp.skiDays.isEmpty) {
    return selected ?? DateTime.now().toIso8601String().substring(0, 10);
  }
  if (selected != null && camp.skiDays.contains(selected)) {
    return selected;
  }
  return camp.skiDays.first;
});

/// Helper to sign out cleanly from either Demo or Firebase mode.
Future<void> signOutAll(WidgetRef ref) async {
  final isDemo = ref.read(isDemoModeProvider);
  if (!isDemo) {
    await ref.read(authRepositoryProvider)?.signOut();
  }
  ref.read(activeCampIdProvider.notifier).state = null;
  ref.read(selectedSkiDayProvider.notifier).state = null;
  ref.read(isDemoModeProvider.notifier).state = false;
}
