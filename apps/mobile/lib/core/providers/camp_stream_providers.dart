import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/camp_models.dart';
import '../../domain/models/lift_models.dart';
import '../../domain/models/tracking_models.dart';
import '../../domain/repositories/camp_repository.dart';
import '../constants/poiana_constants.dart';
import 'app_providers.dart';

/// Canonical UTC `YYYY-MM-DD` date key used for `verifiedDay` on global lift points.
String todayLiftVerificationIso() =>
    DateTime.now().toUtc().toIso8601String().substring(0, 10);

/// Emits a non-null session key only while Demo Mode or an active authenticated user
/// is authorized to read camp data. Watching this inside every camp/subcollection
/// StreamProvider guarantees:
/// 1. Zero unauthenticated Firestore listeners before login or during sign-out.
/// 2. Automatic listener teardown & fresh re-subscription on account switch
///    (prevents streams from staying stuck in `AsyncError(permission-denied)`).
final _campAuthSessionProvider = Provider<String?>((ref) {
  if (ref.watch(isDemoModeProvider)) return 'demo';
  final user = ref.watch(currentUserProvider).valueOrNull;
  if (user == null ||
      user.blocked ||
      user.deactivated ||
      (!user.active && !user.isAdmin)) {
    return null;
  }
  return '${user.uid}:${user.role.name}:${user.active}';
});

/// Shared global Poiana Brașov lift-point overrides stream (single listener app-wide).
final globalLiftPointsProvider =
    StreamProvider<Map<String, GlobalLiftPointOverride>>((ref) {
  if (ref.watch(_campAuthSessionProvider) == null) return Stream.value(const {});
  return ref.watch(groupLiftRepositoryProvider).watchGlobalLiftPoints();
});

/// Effective Poiana Brașov lift catalog with live global point overrides & daily
/// verification metadata merged (available even when no camp is selected).
final poianaLiftsStatusProvider = Provider<List<LiftDefinition>>((ref) {
  final overrides = ref.watch(globalLiftPointsProvider).valueOrNull ?? const {};
  return kPoianaDefaultLifts.map((l) {
    final ov = overrides[l.id];
    if (ov == null) return l;
    return l.copyWith(
      defaultPoints: ov.points ?? l.defaultPoints,
      verifiedDay: ov.verifiedDay ?? l.verifiedDay,
      verifiedByName: ov.verifiedByName ?? l.verifiedByName,
    );
  }).toList(growable: false);
});

/// Raw camp document stream for [campId].
final _rawCampDocProvider = StreamProvider.family<Camp?, String>((ref, campId) {
  if (campId.isEmpty || ref.watch(_campAuthSessionProvider) == null) {
    return Stream.value(null);
  }
  return ref.watch(campRepositoryProvider).watchCamp(campId);
});

/// Effective [Camp] for [campId] with global `lift-points` overrides merged.
final campDocProvider = Provider.family<AsyncValue<Camp?>, String>((ref, campId) {
  final campAsync = ref.watch(_rawCampDocProvider(campId));
  final overrides = ref.watch(globalLiftPointsProvider).valueOrNull ?? const {};
  return campAsync.whenData((camp) {
    if (camp == null || overrides.isEmpty) return camp;
    final effectiveLifts = camp.lifts.map((l) {
      final ov = overrides[l.id];
      if (ov == null) return l;
      return l.copyWith(
        defaultPoints: ov.points ?? l.defaultPoints,
        verifiedDay: ov.verifiedDay ?? l.verifiedDay,
        verifiedByName: ov.verifiedByName ?? l.verifiedByName,
      );
    }).toList();
    return camp.copyWith(lifts: effectiveLifts);
  });
});

/// Granular per-subcollection stream providers (single shared Firestore listener per campId).
final campParticipantsProvider =
    StreamProvider.family<List<Participant>, String>((ref, campId) {
  if (campId.isEmpty || ref.watch(_campAuthSessionProvider) == null) {
    return Stream.value(const []);
  }
  return ref.watch(groupLiftRepositoryProvider).watchParticipants(campId);
});

final campGroupsProvider =
    StreamProvider.family<List<SkiGroup>, String>((ref, campId) {
  if (campId.isEmpty || ref.watch(_campAuthSessionProvider) == null) {
    return Stream.value(const []);
  }
  return ref.watch(groupLiftRepositoryProvider).watchGroups(campId);
});

final campLiftEventsProvider =
    StreamProvider.family<List<LiftEvent>, String>((ref, campId) {
  if (campId.isEmpty || ref.watch(_campAuthSessionProvider) == null) {
    return Stream.value(const []);
  }
  return ref.watch(groupLiftRepositoryProvider).watchLiftEvents(campId);
});

final campCardsProvider =
    StreamProvider.family<List<SkiCard>, String>((ref, campId) {
  if (campId.isEmpty || ref.watch(_campAuthSessionProvider) == null) {
    return Stream.value(const []);
  }
  return ref.watch(groupLiftRepositoryProvider).watchCards(campId);
});

final campTransferNoticesProvider =
    StreamProvider.family<List<GroupTransferNotice>, String>((ref, campId) {
  if (campId.isEmpty || ref.watch(_campAuthSessionProvider) == null) {
    return Stream.value(const []);
  }
  return ref.watch(groupLiftRepositoryProvider).watchTransferNotices(campId);
});

final campAlertsProvider =
    StreamProvider.family<List<CampAlert>, String>((ref, campId) {
  if (campId.isEmpty || ref.watch(_campAuthSessionProvider) == null) {
    return Stream.value(const []);
  }
  return ref.watch(trackingAlertRepositoryProvider).watchAlerts(campId);
});

final campLiveLocationsProvider =
    StreamProvider.family<List<LiveLocation>, String>((ref, campId) {
  if (campId.isEmpty || ref.watch(_campAuthSessionProvider) == null) {
    return Stream.value(const []);
  }
  return ref.watch(trackingAlertRepositoryProvider).watchLiveLocations(campId);
});

final campGpxTracksProvider =
    StreamProvider.family<List<GpxTrack>, String>((ref, campId) {
  if (campId.isEmpty || ref.watch(_campAuthSessionProvider) == null) {
    return Stream.value(const []);
  }
  return ref.watch(trackingAlertRepositoryProvider).watchGpxTracks(campId);
});

/// Lightweight active-camp open alerts counter for the navigation dock
/// (never rebuilds on GPS pings, lift events, or GPX uploads).
final activeCampOpenAlertsCountProvider = Provider<int>((ref) {
  final campId = ref.watch(activeCampIdProvider);
  if (campId == null || campId.isEmpty) return 0;
  final alerts = ref.watch(campAlertsProvider(campId)).valueOrNull ?? const [];
  return alerts.where((a) => a.status == 'open').length;
});

/// Derived [CampBundle] for Group & Lifts screens ONLY (watches camp, participants,
/// groups, liftEvents, cards, transferNotices — NEVER liveLocations, alerts, or gpxTracks,
/// so high-frequency GPS pings never rebuild GroupScreen or CampDetailScreen).
final campCoreBundleByIdProvider =
    Provider.family<AsyncValue<CampBundle?>, String>((ref, campId) {
  if (campId.isEmpty) return const AsyncData(null);
  final campAsync = ref.watch(campDocProvider(campId));
  return campAsync.whenData((camp) {
    if (camp == null) return null;
    return CampBundle(
      camp: camp,
      participants:
          ref.watch(campParticipantsProvider(campId)).valueOrNull ?? const [],
      groups: ref.watch(campGroupsProvider(campId)).valueOrNull ?? const [],
      liftEvents:
          ref.watch(campLiftEventsProvider(campId)).valueOrNull ?? const [],
      cards: ref.watch(campCardsProvider(campId)).valueOrNull ?? const [],
      alerts: const [],
      transferNotices:
          ref.watch(campTransferNoticesProvider(campId)).valueOrNull ?? const [],
    );
  });
});

/// Full derived [CampBundle] for [campId] reusing the granular stream providers
/// (zero duplicate Firestore listeners).
final campBundleByIdProvider =
    Provider.family<AsyncValue<CampBundle?>, String>((ref, campId) {
  if (campId.isEmpty) return const AsyncData(null);
  final coreAsync = ref.watch(campCoreBundleByIdProvider(campId));
  return coreAsync.whenData((core) {
    if (core == null) return null;
    return core.copyWith(
      alerts: ref.watch(campAlertsProvider(campId)).valueOrNull ?? const [],
      liveLocations:
          ref.watch(campLiveLocationsProvider(campId)).valueOrNull ?? const [],
      gpxTracks:
          ref.watch(campGpxTracksProvider(campId)).valueOrNull ?? const [],
    );
  });
});

/// Core active camp bundle (without GPS/GPX/alerts) for GroupScreen.
final activeCampCoreBundleProvider = Provider<AsyncValue<CampBundle?>>((ref) {
  final campId = ref.watch(activeCampIdProvider);
  if (campId == null || campId.isEmpty) return const AsyncData(null);
  return ref.watch(campCoreBundleByIdProvider(campId));
});

/// Full active camp bundle reusing [campBundleByIdProvider] (zero duplicate listeners).
final activeCampBundleProvider = Provider<AsyncValue<CampBundle?>>((ref) {
  final campId = ref.watch(activeCampIdProvider);
  if (campId == null || campId.isEmpty) return const AsyncData(null);
  return ref.watch(campBundleByIdProvider(campId));
});

/// Resolves the active ski day for the current camp (prefers today if inside skiDays, else first day).
final effectiveSkiDayProvider = Provider<String>((ref) {
  final selected = ref.watch(selectedSkiDayProvider);
  final campId = ref.watch(activeCampIdProvider);
  final camp = (campId != null && campId.isNotEmpty)
      ? ref.watch(campDocProvider(campId)).valueOrNull
      : null;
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
