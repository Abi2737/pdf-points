import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/demo/demo_auth_repository.dart';
import '../../data/demo/demo_camp_repository.dart';
import '../../data/demo/demo_group_lift_repository.dart';
import '../../data/demo/demo_store.dart';
import '../../data/demo/demo_tracking_alert_repository.dart';
import '../../data/demo/demo_user_admin_repository.dart';
import '../../data/firebase/firebase_auth_repository.dart';
import '../../data/firebase/firebase_camp_repository.dart';
import '../../data/firebase/firebase_group_lift_repository.dart';
import '../../data/firebase/firebase_tracking_alert_repository.dart';
import '../../data/firebase/firebase_user_admin_repository.dart';
import '../../domain/logic/camp_logic.dart';
import '../../domain/models/camp_models.dart';
import '../../domain/repositories/camp_repository.dart';
import '../../l10n/generated/app_localizations.dart';
import '../auth/biometric_controller.dart';
import '../l10n/app_lang.dart';

export 'camp_stream_providers.dart';

const _kLangPrefKey = 'pdf_points_lang';
const _kThemePrefKey = 'pdf_points_theme';
const _kLastCampPrefKey = 'pdf_points_last_camp_id';

/// Overridden in main() after Firebase.initializeApp() attempt.
final firebaseReadyProvider = Provider<bool>((ref) => false);

/// Toggled when the user chooses offline Demo Mode.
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
      await prefs.setString(_kLangPrefKey, lang.code);
    } catch (_) {}
  }

  void toggle() => setLang(state == AppLang.ro ? AppLang.en : AppLang.ro);
}

final appLangProvider = StateNotifierProvider<AppLangNotifier, AppLang>(
  (ref) => AppLangNotifier(),
);

/// Official Flutter gen-l10n localizations synced reactively with [appLangProvider].
final l10nProvider = Provider<AppLocalizations>((ref) {
  return ref.watch(appLangProvider).l10n;
});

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

final demoStoreProvider = Provider<LocalDemoStore>((ref) => LocalDemoStore());

final _demoAuthRepoProvider = Provider<LocalDemoAuthRepository>(
  (ref) => LocalDemoAuthRepository(),
);

/// Set to true when a pending user's account doc is deleted by an Admin/Manager during their session.
final authDeletedBannerProvider = StateProvider<bool>((ref) => false);

final authRepositoryProvider = Provider<AuthRepository?>((ref) {
  if (ref.watch(isDemoModeProvider)) return ref.watch(_demoAuthRepoProvider);
  if (!ref.watch(firebaseReadyProvider)) return null;
  return FirebaseAuthRepository(
    onAccountDeleted: () {
      ref.read(authDeletedBannerProvider.notifier).state = true;
    },
  );
});

bool _useDemoBackend(Ref ref) =>
    ref.watch(isDemoModeProvider) || !ref.watch(firebaseReadyProvider);

final campRepositoryProvider = Provider<CampRepository>((ref) {
  if (_useDemoBackend(ref)) {
    return LocalDemoCampRepository(ref.watch(demoStoreProvider));
  }
  return FirebaseCampRepository();
});

final userAdminRepositoryProvider = Provider<UserAdminRepository>((ref) {
  if (_useDemoBackend(ref)) {
    return LocalDemoUserAdminRepository(ref.watch(demoStoreProvider));
  }
  return FirebaseUserAdminRepository();
});

final groupLiftRepositoryProvider = Provider<GroupLiftRepository>((ref) {
  if (_useDemoBackend(ref)) {
    return LocalDemoGroupLiftRepository(ref.watch(demoStoreProvider));
  }
  return FirebaseGroupLiftRepository();
});

final trackingAlertRepositoryProvider = Provider<TrackingAlertRepository>((ref) {
  if (_useDemoBackend(ref)) {
    return LocalDemoTrackingAlertRepository(ref.watch(demoStoreProvider));
  }
  return FirebaseTrackingAlertRepository();
});

/// Current authenticated user stream (null when signed out).
final currentUserProvider = StreamProvider<AppUser?>((ref) {
  if (ref.watch(isDemoModeProvider)) {
    return ref.watch(_demoAuthRepoProvider).watchCurrentUser();
  }
  final repo = ref.watch(authRepositoryProvider);
  if (repo == null) return Stream.value(null);
  return repo.watchCurrentUser();
});

/// Currently selected camp ID.
final activeCampIdProvider = StateProvider<String?>((ref) => null);

/// Currently selected ski day (YYYY-MM-DD).
final selectedSkiDayProvider = StateProvider<String?>((ref) => null);

/// All visible camps for the current user, sorted LIVE -> Upcoming -> Past.
final enrolledCampsProvider = StreamProvider<List<Camp>>((ref) {
  final user = ref.watch(currentUserProvider).valueOrNull;
  if (user == null ||
      user.blocked ||
      user.deactivated ||
      (!user.active && user.role != UserRole.admin)) {
    return Stream.value(const []);
  }
  return ref
      .watch(campRepositoryProvider)
      .watchEnrolledCamps(user.uid, isAdmin: user.role == UserRole.admin)
      .map((camps) => CampLogic.sortCampsForDisplay(camps));
});

/// Live map of `uid -> AppUser` for account status badges across camps & user admin.
final allUsersMapProvider = StreamProvider<Map<String, AppUser>>((ref) {
  final user = ref.watch(currentUserProvider).valueOrNull;
  if (user == null ||
      user.blocked ||
      user.deactivated ||
      (!user.active && !user.isAdmin)) {
    return Stream.value(const {});
  }
  return ref.watch(userAdminRepositoryProvider).watchUserProfiles();
});

/// Pending instructor verification requests visible to the current Admin / Camp Manager.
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

  return ref.watch(userAdminRepositoryProvider).watchPendingCampRequests().map(
    (requests) {
      if (user.isAdmin) return requests;
      return requests
          .where(
            (u) =>
                u.requestedCampId != null &&
                managedCampIds.contains(u.requestedCampId),
          )
          .toList();
    },
  );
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
  // Clear active camp selection BEFORE dropping Firebase Auth so active camp
  // listeners detach cleanly instead of racing into permission-denied errors.
  ref.read(activeCampIdProvider.notifier).state = null;
  ref.read(selectedSkiDayProvider.notifier).state = null;
  ref.read(isDemoModeProvider.notifier).state = false;
  await persistActiveCampId(null);
  if (!isDemo) {
    await ref.read(authRepositoryProvider)?.signOut();
  }
}
