import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/camp_models.dart';
import '../../domain/models/lift_models.dart';
import '../../domain/models/tracking_models.dart';
import '../../domain/repositories/camp_repository.dart';
import 'demo_seed_data.dart';

const _kDemoStoreKey = 'pdf_points_mobile_demo_v3';

/// Shared offline-first in-memory + SharedPreferences store powering all
/// split Demo domain repositories (`LocalDemoCampRepository`, `LocalDemoUserAdminRepository`,
/// `LocalDemoGroupLiftRepository`, `LocalDemoTrackingAlertRepository`).
class LocalDemoStore {
  Map<String, CampBundle> bundles = {};
  final List<AppUser> pendingUsers = [];
  final Map<String, GlobalLiftPointOverride> globalLiftPoints = {};
  Future<void>? _loadFuture;
  final _ctrl = StreamController<void>.broadcast();

  Stream<void> get changes => _ctrl.stream;

  void notify() => _ctrl.add(null);

  /// Seed/inject pending, blocked, or deactivated users in tests or demo scenarios.
  void setPendingUsersForTesting(List<AppUser> users) {
    pendingUsers
      ..clear()
      ..addAll(users);
    notify();
  }

  Future<void> ensureLoaded() => _loadFuture ??= _doLoad();

  Future<void> _doLoad() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kDemoStoreKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        bundles = decoded.map(
          (k, v) => MapEntry(k, _bundleFromJson(v as Map<String, dynamic>)),
        );
        return;
      }
    } catch (_) {
      // Fall back to fresh seed
    }
    bundles = buildDemoSeedBundles();
    await persist();
  }

  Future<void> persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(
        bundles.map((k, v) => MapEntry(k, _bundleToJson(v))),
      );
      await prefs.setString(_kDemoStoreKey, encoded);
    } catch (_) {
      // Ignore in unit tests without platform channel
    }
    notify();
  }

  Future<void> reset() async {
    bundles = buildDemoSeedBundles();
    globalLiftPoints.clear();
    _loadFuture = Future.value();
    await persist();
  }

  Map<String, dynamic> _bundleToJson(CampBundle b) => {
        'camp': b.camp.toJson(),
        'participants': b.participants.map((p) => p.toJson()).toList(),
        'groups': b.groups.map((g) => g.toJson()).toList(),
        'liftEvents': b.liftEvents.map((e) => e.toJson()).toList(),
        'cards': b.cards.map((c) => c.toJson()).toList(),
        'alerts': b.alerts.map((a) => a.toJson()).toList(),
        'transferNotices': b.transferNotices.map((t) => t.toJson()).toList(),
        'liveLocations': b.liveLocations.map((l) => l.toJson()).toList(),
        'gpxTracks': b.gpxTracks.map((g) => g.toJson()).toList(),
      };

  CampBundle _bundleFromJson(Map<String, dynamic> j) => CampBundle(
        camp: Camp.fromJson(j['camp'] as Map<String, dynamic>),
        participants: (j['participants'] as List)
            .map((e) => Participant.fromJson(e as Map<String, dynamic>))
            .toList(),
        groups: (j['groups'] as List)
            .map((e) => SkiGroup.fromJson(e as Map<String, dynamic>))
            .toList(),
        liftEvents: (j['liftEvents'] as List)
            .map((e) => LiftEvent.fromJson(e as Map<String, dynamic>))
            .toList(),
        cards: (j['cards'] as List)
            .map((e) => SkiCard.fromJson(e as Map<String, dynamic>))
            .toList(),
        alerts: (j['alerts'] as List)
            .map((e) => CampAlert.fromJson(e as Map<String, dynamic>))
            .toList(),
        transferNotices: j['transferNotices'] is List
            ? (j['transferNotices'] as List)
                .map(
                  (e) =>
                      GroupTransferNotice.fromJson(e as Map<String, dynamic>),
                )
                .toList()
            : const [],
        liveLocations: j['liveLocations'] is List
            ? (j['liveLocations'] as List)
                .map((e) => LiveLocation.fromJson(e as Map<String, dynamic>))
                .toList()
            : const [],
        gpxTracks: j['gpxTracks'] is List
            ? (j['gpxTracks'] as List)
                .map((e) => GpxTrack.fromJson(e as Map<String, dynamic>))
                .toList()
            : const [],
      );
}
