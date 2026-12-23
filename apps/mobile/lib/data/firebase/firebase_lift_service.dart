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
        next[d.id] = (
          points: (pts is num && pts.toInt() > 0) ? pts.toInt() : null,
          verifiedDay: vDay,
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

  Future<void> updateLiftDefaultPoints({
    required String campId,
    required String liftId,
    required int newPoints,
    required String actorUid,
    required String actorName,
  }) async {
    final now = DateTime.now().toUtc();
    final todayIso = now.toIso8601String().substring(0, 10);
    final def = kPoianaDefaultLifts.where((l) => l.id == liftId).firstOrNull;
    await _db.collection('lift-points').doc(liftId).set(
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
        'updatedByName': actorName,
        'updatedAt': now.toIso8601String(),
      },
      SetOptions(merge: true),
    );
  }
}
