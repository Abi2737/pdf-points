import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/demo/demo_repository.dart';
import '../../data/firebase/firebase_repository.dart';
import '../../domain/logic/camp_logic.dart';
import '../../domain/models/camp_models.dart';
import '../../domain/repositories/camp_repository.dart';
import '../auth/biometric_controller.dart';
import '../l10n/app_strings.dart';
import '../../l10n/generated/app_localizations.dart';

const _kLangPrefKey = 'pdf_points_lang';
const _kThemePrefKey = 'pdf_points_theme';
const _kLastCampPrefKey = 'pdf_points_last_camp_id';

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

/// Official Flutter gen-l10n localizations synced reactively with [appLangProvider].
final l10nProvider = Provider<AppLocalizations>((ref) {
  final lang = ref.watch(appLangProvider);
  return lookupAppLocalizations(Locale(lang == AppLang.en ? 'en' : 'ro'));
});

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

/// Set to true when a pending user's account doc is deleted by an Admin/Manager during their session.
final authDeletedBannerProvider = StateProvider<bool>((ref) => false);

/// Backend-agnostic AuthRepository provider (Demo offline vs Firebase).
final authRepositoryProvider = Provider<AuthRepository?>((ref) {
  final isDemo = ref.watch(isDemoModeProvider);
  if (isDemo) return ref.watch(_demoAuthRepoProvider);
  final fbReady = ref.watch(firebaseReadyProvider);
  if (!fbReady) return null;
  return FirebaseAuthRepository(
    onAccountDeleted: () {
      ref.read(authDeletedBannerProvider.notifier).state = true;
    },
  );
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

/// All visible camps for the current user (Admin sees ALL camps; instructors see enrolled camps),
/// sorted LIVE -> Upcoming -> Past.
final enrolledCampsProvider = StreamProvider<List<Camp>>((ref) {
  final userAsync = ref.watch(currentUserProvider);
  final user = userAsync.valueOrNull;
  if (user == null ||
      user.blocked ||
      user.deactivated ||
      (!user.active && user.role != UserRole.admin)) {
    return Stream.value(const []);
  }
  final repo = ref.watch(campRepositoryProvider);
  return repo
      .watchEnrolledCamps(user.uid, isAdmin: user.role == UserRole.admin)
      .map((camps) => CampLogic.sortCampsForDisplay(camps));
});

/// Live map of `uid -> AppUser` used to display real-time account status markers
/// (e.g., yellow warning icon for deactivated accounts, red icon for blocked accounts)
/// across CampDetailScreen, GroupScreen, and ManageUsersScreen.
final allUsersMapProvider = StreamProvider<Map<String, AppUser>>((ref) {
  final user = ref.watch(currentUserProvider).valueOrNull;
  if (user == null ||
      user.blocked ||
      user.deactivated ||
      (!user.active && !user.isAdmin)) {
    return Stream.value(const {});
  }
  return ref.watch(campRepositoryProvider).watchUserProfiles();
});

/// Live stream of pending instructor verification requests visible to the current user:
/// - Admin sees ALL pending requests that submitted a valid camp invite code
/// - Camp Managers & delegated co-managers (`camp.managerIds`) see ONLY requests for camps they manage
/// - Regular instructors (managing 0 camps) receive an empty list without subscribing
final visiblePendingRequestsProvider = StreamProvider<List<AppUser>>((ref) {
  final user = ref.watch(currentUserProvider).valueOrNull;
  if (user == null ||
      user.blocked ||
      user.deactivated ||
      (!user.active && !user.isAdmin)) {
    return Stream.value(const []);
  }

  final camps = ref.watch(enrolledCampsProvider).valueOrNull ?? const [];
  final managedCampIds = camps
      .where((c) => c.managerIds.contains(user.uid))
      .map((c) => c.id)
      .toSet();

  if (!user.isAdmin && managedCampIds.isEmpty) {
    return Stream.value(const []);
  }

  final repo = ref.watch(campRepositoryProvider);
  return repo.watchPendingCampRequests().map((requests) {
    if (user.isAdmin) return requests;
    return requests
        .where(
          (u) =>
              u.requestedCampId != null &&
              managedCampIds.contains(u.requestedCampId),
        )
        .toList();
  });
});

/// Live CampBundle stream for any specific camp ID (used by CampDetailScreen).
final campBundleByIdProvider = StreamProvider.family<CampBundle?, String>((ref, campId) {
  if (campId.isEmpty) return Stream.value(null);
  final repo = ref.watch(campRepositoryProvider);
  return repo.watchCampBundle(campId);
});

/// Live CampBundle stream for the active camp (works seamlessly offline via Firestore cache).
final activeCampBundleProvider = StreamProvider<CampBundle?>((ref) {
  final campId = ref.watch(activeCampIdProvider);
  if (campId == null || campId.isEmpty) return Stream.value(null);
  final repo = ref.watch(campRepositoryProvider);
  return repo.watchCampBundle(campId);
});

/// Resolves the active ski day for the current camp (prefers today if inside skiDays, else first day).
final effectiveSkiDayProvider = Provider<String>((ref) {
  final selected = ref.watch(selectedSkiDayProvider);
  final camp = ref.watch(activeCampBundleProvider).valueOrNull?.camp;
  final now = DateTime.now();
  final todayIso =
      '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  if (camp == null || camp.skiDays.isEmpty) {
    return selected ?? todayIso;
  }
  if (selected != null && camp.skiDays.contains(selected)) {
    return selected;
  }
  if (camp.skiDays.contains(todayIso)) {
    return todayIso;
  }
  return camp.skiDays.first;
});

Future<String?> loadPersistedCampId() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString(_kLastCampPrefKey);
    return (id != null && id.isNotEmpty) ? id : null;
  } catch (_) {
    return null;
  }
}

Future<void> persistActiveCampId(String? campId) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    if (campId == null || campId.isEmpty) {
      await prefs.remove(_kLastCampPrefKey);
    } else {
      await prefs.setString(_kLastCampPrefKey, campId);
    }
  } catch (_) {}
}

/// Sets [camp] as the active camp for "Grupa Mea" & persists it across app launches.
Future<void> selectActiveCamp(WidgetRef ref, Camp camp) async {
  final now = DateTime.now();
  final todayIso =
      '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  ref.read(activeCampIdProvider.notifier).state = camp.id;
  ref.read(selectedSkiDayProvider.notifier).state = camp.skiDays.contains(todayIso)
      ? todayIso
      : (camp.skiDays.isNotEmpty ? camp.skiDays.first : null);
  await persistActiveCampId(camp.id);
}

/// Helper to sign out cleanly (full account sign-out / switch account).
Future<void> signOutAll(WidgetRef ref) async {
  await ref.read(biometricControllerProvider.notifier).clearOnFullSignOut();
  final isDemo = ref.read(isDemoModeProvider);
  if (!isDemo) {
    await ref.read(authRepositoryProvider)?.signOut();
  }
  ref.read(activeCampIdProvider.notifier).state = null;
  ref.read(selectedSkiDayProvider.notifier).state = null;
  ref.read(isDemoModeProvider.notifier).state = false;
  await persistActiveCampId(null);
}
