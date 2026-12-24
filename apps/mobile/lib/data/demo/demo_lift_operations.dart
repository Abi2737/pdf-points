import '../../domain/models/lift_models.dart';
import 'demo_store.dart';

/// Demo persistence helper for lift event mutations and global lift-point confirmation.
class LocalDemoLiftOperations {
  final LocalDemoStore _store;

  LocalDemoLiftOperations(this._store);

  Future<void> addLiftEvents({
    required String campId,
    required List<LiftEvent> events,
  }) async {
    await _store.ensureLoaded();
    final b = _store.bundles[campId];
    if (b == null) return;
    _store.bundles[campId] = b.copyWith(
      liftEvents: [...events, ...b.liftEvents],
    );
    await _store.persist();
  }

  Future<void> softDeleteLiftEvents({
    required String campId,
    required List<String> eventIds,
  }) async {
    if (eventIds.isEmpty) return;
    await _store.ensureLoaded();
    final b = _store.bundles[campId];
    if (b == null) return;
    final idSet = eventIds.toSet();
    final now = DateTime.now().toIso8601String();
    final next = b.liftEvents
        .map(
          (e) => idSet.contains(e.id)
              ? e.copyWith(deleted: true, updatedAt: now)
              : e,
        )
        .toList();
    _store.bundles[campId] = b.copyWith(liftEvents: next);
    await _store.persist();
  }

  Future<int> confirmAllLiftPoints({
    required String campId,
    required Map<String, int> liftPointsById,
    required String actorName,
    bool updateTodaysCampEvents = false,
    String? dayIso,
  }) async {
    if (liftPointsById.isEmpty) return 0;
    await _store.ensureLoaded();
    final now = DateTime.now().toUtc();
    final todayIso = now.toIso8601String().substring(0, 10);
    final nowIso = now.toIso8601String();
    final cleanActor = actorName.trim().isNotEmpty ? actorName.trim() : null;

    for (final entry in liftPointsById.entries) {
      _store.globalLiftPoints[entry.key] = (
        points: entry.value,
        verifiedDay: todayIso,
        verifiedByName: cleanActor,
      );
    }

    int updatedEventsCount = 0;
    for (final entry in _store.bundles.entries.toList()) {
      final b = entry.value;
      final nextLifts = b.camp.lifts.map((l) {
        final nextPts = liftPointsById[l.id];
        if (nextPts == null) return l;
        return l.copyWith(
          defaultPoints: nextPts,
          verifiedDay: todayIso,
          verifiedByName: cleanActor,
        );
      }).toList();

      List<LiftEvent> nextEvents = b.liftEvents;
      if (updateTodaysCampEvents &&
          entry.key == campId &&
          dayIso != null &&
          dayIso.isNotEmpty) {
        nextEvents = b.liftEvents.map((ev) {
          if (ev.deleted ||
              ev.day != dayIso ||
              ev.pricingMode != LiftPricingMode.points) {
            return ev;
          }
          final targetPts = liftPointsById[ev.liftId];
          if (targetPts == null || ev.points == targetPts) return ev;
          updatedEventsCount++;
          return ev.copyWith(points: targetPts, updatedAt: nowIso);
        }).toList();
      }

      _store.bundles[entry.key] = b.copyWith(
        camp: b.camp.copyWith(lifts: nextLifts),
        liftEvents: nextEvents,
      );
    }
    await _store.persist();
    return updatedEventsCount;
  }
}
