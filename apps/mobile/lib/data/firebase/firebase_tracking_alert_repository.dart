import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../../domain/models/tracking_models.dart';
import '../../domain/repositories/tracking_alert_repository.dart';
import 'firebase_doc_helpers.dart';

class FirebaseTrackingAlertRepository implements TrackingAlertRepository {
  final FirebaseFirestore _db;
  final FirebaseStorage _storage;

  FirebaseTrackingAlertRepository({
    FirebaseFirestore? db,
    FirebaseStorage? storage,
  })  : _db = db ?? FirebaseFirestore.instance,
        _storage = storage ?? FirebaseStorage.instance;

  @override
  Stream<List<CampAlert>> watchAlerts(String campId) {
    return _db
        .collection('camps')
        .doc(campId)
        .collection('alerts')
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((d) => CampAlert.fromJson(normalizeFirestoreDoc(d.id, d.data())))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  @override
  Stream<List<LiveLocation>> watchLiveLocations(String campId) {
    return _db
        .collection('camps')
        .doc(campId)
        .collection('liveLocations')
        .snapshots()
        .map((snap) {
      final list = snap.docs.map((d) {
        final m = normalizeFirestoreDoc(d.id, d.data());
        m['instructorUid'] ??= d.id;
        return LiveLocation.fromJson(m);
      }).toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return list;
    });
  }

  @override
  Stream<List<GpxTrack>> watchGpxTracks(String campId) {
    return _db
        .collection('camps')
        .doc(campId)
        .collection('gpxTracks')
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((d) => GpxTrack.fromJson(normalizeFirestoreDoc(d.id, d.data())))
          .toList()
        ..sort((a, b) => b.uploadedAt.compareTo(a.uploadedAt));
      return list;
    });
  }

  @override
  Future<void> addAlert({
    required String campId,
    required CampAlert alert,
  }) async {
    await _db
        .collection('camps')
        .doc(campId)
        .collection('alerts')
        .doc(alert.id)
        .set(alert.toJson());
  }

  @override
  Future<void> resolveAlert({
    required String campId,
    required String alertId,
  }) async {
    await _db
        .collection('camps')
        .doc(campId)
        .collection('alerts')
        .doc(alertId)
        .update({
      'status': 'resolved',
      'resolvedAt': DateTime.now().toUtc().toIso8601String(),
    });
  }

  @override
  Future<void> upsertLiveLocation({
    required String campId,
    required LiveLocation location,
  }) async {
    await _db
        .collection('camps')
        .doc(campId)
        .collection('liveLocations')
        .doc(location.instructorUid)
        .set(location.toJson(), SetOptions(merge: true));
  }

  @override
  Future<void> saveGpxTrack({
    required String campId,
    required GpxTrack track,
    required String gpxXmlContent,
  }) async {
    // 1. Persist metadata + polyline in Firestore first. On mobile, Firestore
    // queues writes in local offline persistence immediately; do not hang if
    // offline on the slope waiting for server acknowledgement.
    try {
      await _db
          .collection('camps')
          .doc(campId)
          .collection('gpxTracks')
          .doc(track.id)
          .set(track.toJson())
          .timeout(const Duration(seconds: 4));
    } on TimeoutException {
      // Queued locally by Firestore persistence; will sync when back online.
    }

    // 2. Upload full XML to Firebase Storage best-effort so Storage rules,
    // quota, or offline state never block saving or sharing the local GPX file.
    try {
      final storageRef = _storage.ref(track.storagePath);
      await storageRef
          .putString(
            gpxXmlContent,
            metadata: SettableMetadata(contentType: 'application/gpx+xml'),
          )
          .timeout(const Duration(seconds: 5));
    } catch (_) {
      // Non-fatal: full points are also cached locally and polyline is in Firestore.
    }
  }

  @override
  Future<void> deleteGpxTrack({
    required String campId,
    required String trackId,
    String? storagePath,
  }) async {
    await _db
        .collection('camps')
        .doc(campId)
        .collection('gpxTracks')
        .doc(trackId)
        .delete();
    if (storagePath != null && storagePath.isNotEmpty) {
      try {
        await _storage.ref(storagePath).delete();
      } catch (_) {
        // Storage object may already be missing or offline; Firestore doc is removed.
      }
    }
  }
}
