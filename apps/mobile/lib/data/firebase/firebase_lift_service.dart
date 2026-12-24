import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/poiana_constants.dart';
import '../../domain/models/lift_models.dart';
import '../../domain/repositories/group_lift_repository.dart';
import 'firebase_doc_helpers.dart';

/// Handles Firestore lift events, ski cards, global `lift-points`, and shared audit writes.
class FirebaseLiftService {
  final FirebaseFirestore _db;
  static const _uuid = Uuid();

  FirebaseLiftService(this._db);

  void addAudit(
    WriteBatch batch,
    DocumentReference<Map<String, dynamic>> campRef, {
    required String actorUid,
    required String actorName,
    required String action,
    required String entityType,
    required String entityId,
    Map<String, dynamic>? before,
    Map<String, dynamic>? after,
    required String timestamp,
  }) {
    final logId = 'aud-${_uuid.v4().substring(0, 8)}';
    batch.set(campRef.collection('auditLogs').doc(logId), {
      'id': logId,
      'actorUid': actorUid,
      'actorName': actorName,
      'actorRole': 'instructor',
      'action': action,
      'entityType': entityType,
      'entityId': entityId,
      if (before != null) 'before': before,
      if (after != null) 'after': after,
      'timestamp': timestamp,
    });
  }

  Stream<List<LiftEvent>> watchLiftEvents(String campId) {
    return _db
        .collection('camps')
        .doc(campId)
        .collection('liftEvents')
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((d) => LiftEvent.fromJson(normalizeFirestoreDoc(d.id, d.data())))
          .toList()
        ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return list;
    });
  }

  Stream<List<SkiCard>> watchCards(String campId) {
    return _db
        .collection('camps')
        .doc(campId)
        .collection('cards')
        .snapshots()
        .map(
          (snap) => snap.docs
              .map(
                (d) => SkiCard.fromJson(normalizeFirestoreDoc(d.id, d.data())),
              )
              .toList(),
        );
  }

  Stream<Map<String, GlobalLiftPointOverride>> watchGlobalLiftPoints() {
    return _db.collection('lift-points').snapshots().map((snap) {
      final next = <String, GlobalLiftPointOverride>{};
      for (final d in snap.docs) {
        final data = d.data();
        final pts = data['points'] ?? data['defaultPoints'];
        final vDay = data['verifiedDay'] as String?;
        final vByRaw =
            (data['updatedByName'] ?? data['verifiedByName']) as String?;
        final vBy =
            (vByRaw != null && vByRaw.trim().isNotEmpty) ? vByRaw.trim() : null;
        next[d.id] = (
          points: (pts is num && pts.toInt() > 0) ? pts.toInt() : null,
          verifiedDay: vDay,
          verifiedByName: vBy,
        );
      }
      return next;
    });
  }

  Future<void> addLiftEvents({
    required String campId,
    required List<LiftEvent> events,
    required String actorName,
  }) async {
    final batch = _db.batch();
    final campRef = _db.collection('camps').doc(campId);
    for (final ev in events) {
      batch.set(campRef.collection('liftEvents').doc(ev.id), ev.toJson());
    }
    addAudit(
      batch,
      campRef,
      actorUid: events.isNotEmpty ? events.first.recordedByUid : 'instructor',
      actorName: actorName,
      action: 'LIFTS_ADDED',
      entityType: 'liftEvent',
      entityId: events.isNotEmpty ? events.first.id : 'batch',
      after: {
        'count': events.length,
        'lift': events.isNotEmpty ? events.first.liftName : null,
      },
      timestamp: DateTime.now().toUtc().toIso8601String(),
    );
    await batch.commit();
  }

  Future<void> softDeleteLiftEvent({
    required String campId,
    required String eventId,
    required String actorUid,
    required String actorName,
  }) async {
    final campRef = _db.collection('camps').doc(campId);
    final now = DateTime.now().toUtc().toIso8601String();
    final batch = _db.batch();
    batch.update(campRef.collection('liftEvents').doc(eventId), {
      'deleted': true,
      'updatedAt': now,
      'updatedByUid': actorUid,
    });
    addAudit(
      batch,
      campRef,
      actorUid: actorUid,
      actorName: actorName,
      action: 'LIFT_DELETED',
      entityType: 'liftEvent',
      entityId: eventId,
      timestamp: now,
    );
    await batch.commit();
  }

  Future<void> softDeleteLiftEvents({
    required String campId,
    required List<String> eventIds,
    required String actorUid,
    required String actorName,
  }) async {
    if (eventIds.isEmpty) return;
    final campRef = _db.collection('camps').doc(campId);
    final now = DateTime.now().toUtc().toIso8601String();
    final batch = _db.batch();
    for (final eventId in eventIds) {
      batch.update(campRef.collection('liftEvents').doc(eventId), {
        'deleted': true,
        'updatedAt': now,
        'updatedByUid': actorUid,
      });
    }
    addAudit(
      batch,
      campRef,
      actorUid: actorUid,
      actorName: actorName,
      action: 'LIFTS_UNDONE',
      entityType: 'liftEvent',
      entityId: eventIds.first,
      after: {'count': eventIds.length, 'eventIds': eventIds},
      timestamp: now,
    );
    await batch.commit();
  }

  Future<int> updateLiftDefaultPoints({
    required String campId,
    required String liftId,
    required int newPoints,
    required String actorUid,
    required String actorName,
    bool updateTodaysCampEvents = false,
    String? dayIso,
  }) =>
      confirmAllLiftPoints(
        campId: campId,
        liftPointsById: {liftId: newPoints},
        actorUid: actorUid,
        actorName: actorName,
        updateTodaysCampEvents: updateTodaysCampEvents,
        dayIso: dayIso,
      );

  Future<int> confirmAllLiftPoints({
    required String campId,
    required Map<String, int> liftPointsById,
    required String actorUid,
    required String actorName,
    bool updateTodaysCampEvents = false,
    String? dayIso,
  }) async {
    if (liftPointsById.isEmpty) return 0;
    final now = DateTime.now().toUtc();
    final todayIso = now.toIso8601String().substring(0, 10);
    final nowIso = now.toIso8601String();
    final cleanActorName = actorName.trim();

    final catalogBatch = _db.batch();
    for (final entry in liftPointsById.entries) {
      final liftId = entry.key;
      final newPoints = entry.value;
      final def = kPoianaDefaultLifts.where((l) => l.id == liftId).firstOrNull;
      catalogBatch.set(
        _db.collection('lift-points').doc(liftId),
        {
          'id': liftId,
          if (def != null) 'name': def.name,
          if (def != null) 'code': def.code,
          if (def != null) 'type': def.type.name,
          if (def != null) 'locationName': def.locationName,
          'points': newPoints,
          'defaultPoints': newPoints,
          'verifiedDay': todayIso,
          'updatedByUid': actorUid,
          'updatedByName': cleanActorName,
          'updatedAt': nowIso,
        },
        SetOptions(merge: true),
      );
    }
    await catalogBatch.commit();

    if (!updateTodaysCampEvents ||
        campId.isEmpty ||
        dayIso == null ||
        dayIso.isEmpty) {
      return 0;
    }

    final campRef = _db.collection('camps').doc(campId);
    final snap = await campRef
        .collection('liftEvents')
        .where('day', isEqualTo: dayIso)
        .get();

    final docsToUpdate = <({DocumentReference<Map<String, dynamic>> ref, int pts})>[];
    for (final doc in snap.docs) {
      final data = doc.data();
      if (data['deleted'] == true) continue;
      final pricingMode = data['pricingMode'] as String? ?? 'points';
      if (pricingMode != 'points') continue;
      final liftId = data['liftId'] as String?;
      if (liftId == null || !liftPointsById.containsKey(liftId)) continue;
      final targetPts = liftPointsById[liftId]!;
      final currentPts = (data['points'] as num?)?.toInt();
      if (currentPts == targetPts) continue;
      docsToUpdate.add((ref: doc.reference, pts: targetPts));
    }

    if (docsToUpdate.isEmpty) return 0;

    // Commit in chunks of 400 to stay safely below Firestore's 500-op batch limit.
    for (int i = 0; i < docsToUpdate.length; i += 400) {
      final end = (i + 400 > docsToUpdate.length) ? docsToUpdate.length : i + 400;
      final chunk = docsToUpdate.sublist(i, end);
      final evBatch = _db.batch();
      for (final item in chunk) {
        evBatch.update(item.ref, {
          'points': item.pts,
          'updatedAt': nowIso,
          'updatedByUid': actorUid,
        });
      }
      if (i == 0) {
        addAudit(
          evBatch,
          campRef,
          actorUid: actorUid,
          actorName: cleanActorName,
          action: 'LIFT_POINTS_RETROACTIVE_UPDATE',
          entityType: 'liftEvent',
          entityId: liftPointsById.keys.first,
          after: {
            'day': dayIso,
            'updatedCount': docsToUpdate.length,
            'lifts': liftPointsById,
          },
          timestamp: nowIso,
        );
      }
      await evBatch.commit();
    }
    return docsToUpdate.length;
  }
}
