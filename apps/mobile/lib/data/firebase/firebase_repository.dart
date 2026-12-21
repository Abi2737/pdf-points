import 'dart:async';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/poiana_constants.dart';
import '../../domain/models/camp_models.dart';
import '../../domain/models/lift_models.dart';
import '../../domain/models/tracking_models.dart';
import '../../domain/repositories/camp_repository.dart';

/// Normalizes Firestore Timestamp values to ISO-8601 strings before Freezed JSON parsing
/// so domain models stay 100% Firebase-free (NAS/Docker portable).
Map<String, dynamic> _normalizeDoc(String id, Map<String, dynamic> raw) {
  final out = <String, dynamic>{'id': id};
  raw.forEach((key, value) {
    if (value is Timestamp) {
      out[key] = value.toDate().toUtc().toIso8601String();
    } else if (value is Map<String, dynamic>) {
      out[key] = _normalizeMap(value);
    } else {
      out[key] = value;
    }
  });
  return out;
}

Map<String, dynamic> _normalizeMap(Map<String, dynamic> raw) {
  final out = <String, dynamic>{};
  raw.forEach((key, value) {
    if (value is Timestamp) {
      out[key] = value.toDate().toUtc().toIso8601String();
    } else if (value is Map<String, dynamic>) {
      out[key] = _normalizeMap(value);
    } else {
      out[key] = value;
    }
  });
  return out;
}

class FirebaseAuthRepository implements AuthRepository {
  final FirebaseAuth _auth;
  final FirebaseFirestore _db;
  final FirebaseStorage _storage;
  AppUser? _cached;

  FirebaseAuthRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? db,
    FirebaseStorage? storage,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _db = db ?? FirebaseFirestore.instance,
        _storage = storage ?? FirebaseStorage.instance;

  @override
  AppUser? get currentUser => _cached;

  @override
  Stream<AppUser?> watchCurrentUser() {
    return _auth.authStateChanges().switchMapUser(_db, (u) => _cached = u);
  }

  @override
  Future<AppUser> signInWithEmail({required String email, required String password}) async {
    final cred = await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
    final fbUser = cred.user!;
    return _syncFirebaseUserProfile(fbUser);
  }

  @override
  Future<AppUser?> signInWithGoogle() async {
    final provider = GoogleAuthProvider()
      ..addScope('email')
      ..addScope('profile')
      ..setCustomParameters({'prompt': 'select_account'});

    UserCredential? cred;
    if (kIsWeb) {
      try {
        cred = await _auth.signInWithPopup(provider);
      } on FirebaseAuthException catch (e) {
        if (e.code == 'popup-closed-by-user' ||
            e.code == 'cancelled-popup-request') {
          return null;
        }
        if (e.code == 'popup-blocked' ||
            e.code == 'operation-not-supported-in-this-environment') {
          // Mobile standalone PWAs sometimes block popups — gracefully fall back to redirect
          await _auth.signInWithRedirect(provider);
          return null;
        }
        rethrow;
      }
    } else {
      try {
        cred = await _auth.signInWithProvider(provider);
      } on FirebaseAuthException catch (e) {
        if (e.code == 'web-context-canceled' ||
            e.code == 'canceled' ||
            e.code == 'user-cancelled') {
          return null;
        }
        rethrow;
      }
    }

    final fbUser = cred.user;
    if (fbUser == null) return null;
    return _syncFirebaseUserProfile(fbUser);
  }

  Future<AppUser> _syncFirebaseUserProfile(User fbUser) async {
    final uid = fbUser.uid;
    final docRef = _db.collection('users').doc(uid);
    final snap = await docRef.get();
    if (snap.exists && snap.data() != null) {
      final raw = snap.data()!;
      final parsed = _parseUserDoc(uid, raw, fbUser: fbUser);
      // Gently backfill missing v2 fields (e.g. role / firstName / photoUrl) on legacy v1 user docs
      final patch = <String, dynamic>{};
      if (raw['role'] == null) {
        patch['role'] = parsed.role == UserRole.admin ? 'admin' : 'instructor';
      }
      if (raw['firstName'] == null) patch['firstName'] = parsed.firstName;
      if (raw['lastName'] == null) patch['lastName'] = parsed.lastName;
      if (raw['active'] == null) patch['active'] = true;
      if ((raw['photoUrl'] == null || raw['photoUrl'] == '') &&
          parsed.photoUrl != null &&
          parsed.photoUrl!.isNotEmpty) {
        patch['photoUrl'] = parsed.photoUrl;
      }
      if (patch.isNotEmpty) {
        unawaited(docRef.set(patch, SetOptions(merge: true)).catchError((_) {}));
      }
      _cached = parsed;
      return parsed;
    }

    final (firstName, lastName) = _splitDisplayName(
      fbUser.displayName,
      fbUser.email,
    );
    final created = AppUser(
      uid: uid,
      role: UserRole.instructor,
      firstName: firstName,
      lastName: lastName,
      email: fbUser.email ?? '',
      photoUrl: fbUser.photoURL,
    );
    await docRef.set(created.toJson(), SetOptions(merge: true));
    _cached = created;
    return created;
  }

  @override
  Future<AppUser> registerInstructor({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = AppUser(
      uid: cred.user!.uid,
      role: UserRole.instructor,
      firstName: firstName.trim(),
      lastName: lastName.trim(),
      email: email.trim(),
    );
    await _db.collection('users').doc(user.uid).set(user.toJson());
    _cached = user;
    return user;
  }

  @override
  Future<String?> updateProfilePhoto({required Uint8List bytes}) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return null;
    final ref = _storage.ref('users/$uid/avatar.jpg');
    await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
    final url = await ref.getDownloadURL();
    await _db.collection('users').doc(uid).set(
      {'photoUrl': url},
      SetOptions(merge: true),
    );
    if (_cached != null) {
      _cached = _cached!.copyWith(photoUrl: url);
    }
    return url;
  }

  @override
  Future<void> signOut() async {
    await _auth.signOut();
    _cached = null;
  }
}

/// Parses both v2 `users/{uid}` docs and legacy v1 docs (`is_super`, `username`, `image_url`).
AppUser _parseUserDoc(
  String uid,
  Map<String, dynamic> raw, {
  User? fbUser,
}) {
  final data = _normalizeMap(raw);
  final rawRole = data['role']?.toString().toLowerCase();
  final isLegacySuper = data['is_super'] != null && data['is_super'] != false;
  final role = (rawRole == 'admin' || isLegacySuper)
      ? UserRole.admin
      : UserRole.instructor;

  final email = (data['email'] as String?)?.trim().isNotEmpty == true
      ? (data['email'] as String).trim()
      : (fbUser?.email ?? '');

  String firstName = (data['firstName'] as String?)?.trim() ?? '';
  String lastName = (data['lastName'] as String?)?.trim() ?? '';
  if (firstName.isEmpty && lastName.isEmpty) {
    final legacyName = (data['username'] as String?)?.trim();
    final (fn, ln) = _splitDisplayName(
      (legacyName != null && legacyName.isNotEmpty)
          ? legacyName
          : fbUser?.displayName,
      email,
    );
    firstName = fn;
    lastName = ln;
  }

  final rawPhoto = (data['photoUrl'] as String?)?.trim() ??
      (data['image_url'] as String?)?.trim() ??
      fbUser?.photoURL;

  return AppUser(
    uid: uid,
    role: role,
    firstName: firstName,
    lastName: lastName,
    email: email,
    phone: data['phone'] as String?,
    photoUrl: (rawPhoto != null && rawPhoto.isNotEmpty) ? rawPhoto : null,
    preferredLanguage: (data['preferredLanguage'] as String?) ?? 'ro',
    active: data['active'] is bool ? data['active'] as bool : true,
  );
}

(String, String) _splitDisplayName(String? displayName, String? email) {
  final cleaned = (displayName ?? '').trim();
  if (cleaned.isNotEmpty) {
    final parts = cleaned.split(RegExp(r'\s+'));
    if (parts.length == 1) return (parts.first, '');
    return (parts.first, parts.sublist(1).join(' '));
  }
  final fallback = (email ?? '').split('@').first.trim();
  return (fallback.isNotEmpty ? fallback : 'Instructor', '');
}

extension _UserDocStream on Stream<User?> {
  Stream<AppUser?> switchMapUser(
    FirebaseFirestore db,
    void Function(AppUser?) onValue,
  ) {
    final ctrl = StreamController<AppUser?>();
    StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? docSub;
    late final StreamSubscription<User?> authSub;

    authSub = listen((fbUser) {
      docSub?.cancel();
      if (fbUser == null) {
        onValue(null);
        ctrl.add(null);
        return;
      }
      docSub = db.collection('users').doc(fbUser.uid).snapshots().listen((snap) {
        if (snap.exists && snap.data() != null) {
          final u = _parseUserDoc(fbUser.uid, snap.data()!, fbUser: fbUser);
          onValue(u);
          ctrl.add(u);
        } else {
          final (firstName, lastName) = _splitDisplayName(
            fbUser.displayName,
            fbUser.email,
          );
          final u = AppUser(
            uid: fbUser.uid,
            role: UserRole.instructor,
            firstName: firstName,
            lastName: lastName,
            email: fbUser.email ?? '',
            photoUrl: fbUser.photoURL,
          );
          // Auto-provision Firestore profile if signed in via Google redirect
          unawaited(
            db
                .collection('users')
                .doc(fbUser.uid)
                .set(u.toJson(), SetOptions(merge: true))
                .catchError((_) {}),
          );
          onValue(u);
          ctrl.add(u);
        }
      });
    }, onError: ctrl.addError);

    ctrl.onCancel = () async {
      await docSub?.cancel();
      await authSub.cancel();
      await ctrl.close();
    };
    return ctrl.stream;
  }
}

/// Offline-first Firestore implementation of CampDataRepository.
class FirebaseCampRepository implements CampDataRepository {
  final FirebaseFirestore _db;
  static const _uuid = Uuid();

  FirebaseCampRepository({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  @override
  bool get isDemoMode => false;

  @override
  Stream<List<Camp>> watchEnrolledCamps(String userUid) {
    return _db
        .collection('camps')
        .where('instructorIds', arrayContains: userUid)
        .snapshots()
        .map((snap) {
          final camps = <Camp>[];
          for (final d in snap.docs) {
            try {
              final camp = Camp.fromJson(_normalizeDoc(d.id, d.data()));
              camps.add(
                camp.lifts.isEmpty
                    ? camp.copyWith(lifts: kPoianaDefaultLifts)
                    : camp,
              );
            } catch (_) {
              // Skip incompatible legacy v1 camp documents cleanly
            }
          }
          return camps;
        });
  }

  @override
  Future<Camp?> joinCampByCode({required String joinCode, required AppUser user}) async {
    final snap = await _db
        .collection('camps')
        .where('joinCode', isEqualTo: joinCode.trim())
        .limit(1)
        .get();
    if (snap.docs.isEmpty) return null;
    final doc = snap.docs.first;
    await doc.reference.update({
      'instructorIds': FieldValue.arrayUnion([user.uid]),
    });
    final camp = Camp.fromJson(_normalizeDoc(doc.id, doc.data()));
    return camp.lifts.isEmpty ? camp.copyWith(lifts: kPoianaDefaultLifts) : camp;
  }

  @override
  Stream<CampBundle?> watchCampBundle(String campId) {
    final campRef = _db.collection('camps').doc(campId);
    final ctrl = StreamController<CampBundle?>();

    Camp? camp;
    List<Participant> participants = const [];
    List<SkiGroup> groups = const [];
    List<LiftEvent> lifts = const [];
    List<SkiCard> cards = const [];
    List<CampAlert> alerts = const [];
    List<GroupTransferNotice> transferNotices = const [];
    List<LiveLocation> liveLocations = const [];
    List<GpxTrack> gpxTracks = const [];
    Map<String, ({int? points, String? verifiedDay})> globalLiftPoints = const {};

    void emit() {
      if (camp == null || ctrl.isClosed) return;
      final effectiveLifts = camp!.lifts.map((l) {
        final ov = globalLiftPoints[l.id];
        if (ov == null) return l;
        return l.copyWith(
          defaultPoints: ov.points ?? l.defaultPoints,
          verifiedDay: ov.verifiedDay ?? l.verifiedDay,
        );
      }).toList();
      ctrl.add(CampBundle(
        camp: camp!.copyWith(lifts: effectiveLifts),
        participants: participants,
        groups: groups,
        liftEvents: lifts,
        cards: cards,
        alerts: alerts,
        transferNotices: transferNotices,
        liveLocations: liveLocations,
        gpxTracks: gpxTracks,
      ));
    }

    final subs = <StreamSubscription<dynamic>>[
      campRef.snapshots().listen((snap) {
        if (!snap.exists || snap.data() == null) {
          ctrl.add(null);
          return;
        }
        final parsed = Camp.fromJson(_normalizeDoc(snap.id, snap.data()!));
        camp = parsed.lifts.isEmpty ? parsed.copyWith(lifts: kPoianaDefaultLifts) : parsed;
        emit();
      }),
      campRef.collection('participants').snapshots().listen((snap) {
        participants = snap.docs
            .map((d) => Participant.fromJson(_normalizeDoc(d.id, d.data())))
            .toList()
          ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
        emit();
      }),
      campRef.collection('groups').snapshots().listen((snap) {
        groups = snap.docs
            .map((d) => SkiGroup.fromJson(_normalizeDoc(d.id, d.data())))
            .toList();
        emit();
      }),
      campRef.collection('liftEvents').snapshots().listen((snap) {
        lifts = snap.docs
            .map((d) => LiftEvent.fromJson(_normalizeDoc(d.id, d.data())))
            .toList()
          ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
        emit();
      }),
      campRef.collection('cards').snapshots().listen((snap) {
        cards = snap.docs
            .map((d) => SkiCard.fromJson(_normalizeDoc(d.id, d.data())))
            .toList();
        emit();
      }),
      campRef.collection('alerts').snapshots().listen((snap) {
        alerts = snap.docs
            .map((d) => CampAlert.fromJson(_normalizeDoc(d.id, d.data())))
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        emit();
      }),
      campRef.collection('groupTransfers').snapshots().listen((snap) {
        transferNotices = snap.docs
            .map((d) => GroupTransferNotice.fromJson(_normalizeDoc(d.id, d.data())))
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        emit();
      }),
      campRef.collection('liveLocations').snapshots().listen((snap) {
        liveLocations = snap.docs.map((d) {
          final m = _normalizeDoc(d.id, d.data());
          m['instructorUid'] ??= d.id;
          return LiveLocation.fromJson(m);
        }).toList()
          ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
        emit();
      }),
      campRef.collection('gpxTracks').snapshots().listen((snap) {
        gpxTracks = snap.docs
            .map((d) => GpxTrack.fromJson(_normalizeDoc(d.id, d.data())))
            .toList()
          ..sort((a, b) => b.uploadedAt.compareTo(a.uploadedAt));
        emit();
      }),
      _db.collection('lift-points').snapshots().listen((snap) {
        final next = <String, ({int? points, String? verifiedDay})>{};
        for (final d in snap.docs) {
          final data = d.data();
          final pts = data['points'] ?? data['defaultPoints'];
          final vDay = data['verifiedDay'] as String?;
          next[d.id] = (
            points: (pts is num && pts.toInt() > 0) ? pts.toInt() : null,
            verifiedDay: vDay,
          );
        }
        globalLiftPoints = next;
        emit();
      }),
    ];

    ctrl.onCancel = () async {
      for (final s in subs) {
        await s.cancel();
      }
      await ctrl.close();
    };

    return ctrl.stream;
  }

  @override
  Future<void> assignParticipantToGroup({
    required String campId,
    required String participantId,
    required String groupId,
    required String groupName,
    required String actorUid,
    required String actorName,
  }) async {
    final campRef = _db.collection('camps').doc(campId);
    final participantRef = campRef.collection('participants').doc(participantId);
    final now = DateTime.now().toUtc().toIso8601String();

    String? oldGroupId;
    String? oldGroupName;
    String? oldInstructorUid;
    String participantName = participantId;

    try {
      final pSnap = await participantRef.get();
      if (pSnap.exists && pSnap.data() != null) {
        final p = Participant.fromJson(_normalizeDoc(pSnap.id, pSnap.data()!));
        oldGroupId = p.currentGroupId;
        oldGroupName = p.currentGroupName;
        participantName = p.fullName;
        if (oldGroupId != null && oldGroupId != groupId) {
          final gSnap = await campRef.collection('groups').doc(oldGroupId).get();
          if (gSnap.exists && gSnap.data() != null) {
            oldInstructorUid = gSnap.data()!['instructorUid'] as String?;
          }
        }
      }
    } catch (_) {}

    final batch = _db.batch();
    batch.update(participantRef, {
      'currentGroupId': groupId,
      'currentGroupName': groupName,
    });

    if (oldGroupId != null && oldGroupId != groupId) {
      final noticeId = 'tr-${_uuid.v4().substring(0, 8)}';
      final notice = GroupTransferNotice(
        id: noticeId,
        participantId: participantId,
        participantName: participantName,
        fromGroupId: oldGroupId,
        fromGroupName: oldGroupName,
        fromInstructorUid: oldInstructorUid,
        toGroupId: groupId,
        toGroupName: groupName,
        movedByUid: actorUid,
        movedByName: actorName,
        createdAt: now,
      );
      batch.set(campRef.collection('groupTransfers').doc(noticeId), notice.toJson());
    }

    await batch.commit();
  }

  @override
  Future<void> removeParticipantFromGroup({
    required String campId,
    required String participantId,
    required String actorUid,
    required String actorName,
  }) async {
    await _db
        .collection('camps')
        .doc(campId)
        .collection('participants')
        .doc(participantId)
        .update({
      'currentGroupId': null,
      'currentGroupName': null,
    });
  }

  @override
  Future<void> acknowledgeTransferNotice({
    required String campId,
    required String noticeId,
  }) async {
    await _db
        .collection('camps')
        .doc(campId)
        .collection('groupTransfers')
        .doc(noticeId)
        .update({
      'acknowledged': true,
      'acknowledgedAt': DateTime.now().toUtc().toIso8601String(),
    });
  }

  @override
  Future<SkiGroup> createSkiGroup({
    required String campId,
    required String name,
    required String instructorUid,
    required String instructorName,
    Uint8List? photoBytes,
  }) async {
    final campRef = _db.collection('camps').doc(campId);
    final groupId = 'grp-${_uuid.v4().substring(0, 8)}';
    String? photoUrl;
    if (photoBytes != null) {
      final storageRef =
          FirebaseStorage.instance.ref('camps/$campId/groups/$groupId/cover.jpg');
      await storageRef.putData(photoBytes, SettableMetadata(contentType: 'image/jpeg'));
      photoUrl = await storageRef.getDownloadURL();
    }
    final group = SkiGroup(
      id: groupId,
      name: name.trim(),
      instructorUid: instructorUid,
      instructorName: instructorName,
      photoUrl: photoUrl,
      createdAt: DateTime.now().toUtc().toIso8601String(),
    );
    await campRef.collection('groups').doc(groupId).set(group.toJson());
    return group;
  }

  @override
  Future<String?> updateGroupPhoto({
    required String campId,
    required String groupId,
    required Uint8List photoBytes,
  }) async {
    final storageRef =
        FirebaseStorage.instance.ref('camps/$campId/groups/$groupId/cover.jpg');
    await storageRef.putData(photoBytes, SettableMetadata(contentType: 'image/jpeg'));
    final url = await storageRef.getDownloadURL();
    await _db
        .collection('camps')
        .doc(campId)
        .collection('groups')
        .doc(groupId)
        .update({'photoUrl': url});
    return url;
  }

  @override
  Future<Participant> addParticipantByInstructor({
    required String campId,
    required String firstName,
    required String lastName,
    String? phone,
    String? comment,
    required String groupId,
    required String groupName,
    required String actorUid,
    required String actorName,
  }) async {
    final campRef = _db.collection('camps').doc(campId);
    final pid = 'p-inst-${_uuid.v4().substring(0, 8)}';
    final participant = Participant(
      id: pid,
      sortOrder: 900,
      firstName: firstName.trim(),
      lastName: lastName.trim(),
      phone: phone?.trim().isNotEmpty == true ? phone!.trim() : null,
      comment: comment?.trim().isNotEmpty == true ? comment!.trim() : null,
      currentGroupId: groupId,
      currentGroupName: groupName,
      addedByInstructor: true,
    );
    await campRef.collection('participants').doc(pid).set(participant.toJson());
    return participant;
  }

  @override
  Future<void> updateParticipantDetails({
    required String campId,
    required String participantId,
    String? phone,
    String? comment,
  }) async {
    await _db
        .collection('camps')
        .doc(campId)
        .collection('participants')
        .doc(participantId)
        .update({
      'phone': phone?.trim().isNotEmpty == true ? phone!.trim() : null,
      'comment': comment?.trim().isNotEmpty == true ? comment!.trim() : null,
    });
  }

  @override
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
    final logId = 'aud-${_uuid.v4().substring(0, 8)}';
    batch.set(campRef.collection('auditLogs').doc(logId), {
      'id': logId,
      'actorUid': events.isNotEmpty ? events.first.recordedByUid : 'instructor',
      'actorName': actorName,
      'actorRole': 'instructor',
      'action': 'LIFTS_ADDED',
      'entityType': 'liftEvent',
      'entityId': events.isNotEmpty ? events.first.id : 'batch',
      'after': {'count': events.length, 'lift': events.isNotEmpty ? events.first.liftName : null},
      'timestamp': DateTime.now().toUtc().toIso8601String(),
    });
    await batch.commit();
  }

  @override
  Future<void> softDeleteLiftEvent({
    required String campId,
    required String eventId,
    required String actorUid,
    required String actorName,
  }) async {
    final campRef = _db.collection('camps').doc(campId);
    final now = DateTime.now().toUtc().toIso8601String();
    await campRef.collection('liftEvents').doc(eventId).update({
      'deleted': true,
      'updatedAt': now,
      'updatedByUid': actorUid,
    });
    final logId = 'aud-${_uuid.v4().substring(0, 8)}';
    await campRef.collection('auditLogs').doc(logId).set({
      'id': logId,
      'actorUid': actorUid,
      'actorName': actorName,
      'actorRole': 'instructor',
      'action': 'LIFT_DELETED',
      'entityType': 'liftEvent',
      'entityId': eventId,
      'timestamp': now,
    });
  }

  @override
  Future<void> addAlert({required String campId, required CampAlert alert}) async {
    await _db
        .collection('camps')
        .doc(campId)
        .collection('alerts')
        .doc(alert.id)
        .set(alert.toJson());
  }

  @override
  Future<void> resolveAlert({required String campId, required String alertId}) async {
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
    final storageRef = FirebaseStorage.instance.ref(track.storagePath);
    await storageRef.putString(
      gpxXmlContent,
      metadata: SettableMetadata(contentType: 'application/gpx+xml'),
    );
    await _db
        .collection('camps')
        .doc(campId)
        .collection('gpxTracks')
        .doc(track.id)
        .set(track.toJson());
  }

  @override
  Future<AdminCleanupSummary> cleanupLegacyV1Data({
    required AppUser adminUser,
  }) async {
    int usersCleaned = 0;
    int legacyCampsDeleted = 0;
    int pendingUpdatesDeleted = 0;
    int liftPointsSeeded = 0;

    // 1. Clean legacy v1 fields from `users` collection while preserving v2 profile & role
    final usersSnap = await _db.collection('users').get();
    for (final doc in usersSnap.docs) {
      final raw = doc.data();
      final hasLegacy = raw.containsKey('groupId') ||
          raw.containsKey('isInstructor') ||
          raw.containsKey('is_super') ||
          raw.containsKey('id') ||
          raw.containsKey('username') ||
          raw.containsKey('image_url') ||
          raw['role'] == null;
      if (!hasLegacy) continue;
      final parsed = _parseUserDoc(doc.id, raw);
      await doc.reference.update({
        'role': parsed.role == UserRole.admin ? 'admin' : 'instructor',
        'firstName': parsed.firstName,
        'lastName': parsed.lastName,
        'email': parsed.email,
        'active': parsed.active,
        'preferredLanguage': parsed.preferredLanguage,
        if (parsed.photoUrl != null) 'photoUrl': parsed.photoUrl,
        'groupId': FieldValue.delete(),
        'isInstructor': FieldValue.delete(),
        'is_super': FieldValue.delete(),
        'id': FieldValue.delete(),
        'username': FieldValue.delete(),
        'image_url': FieldValue.delete(),
      });
      usersCleaned++;
    }

    // 2. Delete all docs in legacy `todays-pending-lifts-update`
    try {
      final pendingSnap =
          await _db.collection('todays-pending-lifts-update').get();
      for (final doc in pendingSnap.docs) {
        await doc.reference.delete();
        pendingUpdatesDeleted++;
      }
    } catch (_) {}

    // 3. Clean old v1 lift-points docs and seed clean v2 global Poiana Brașov `lift-points`
    final validIds = kPoianaDefaultLifts.map((l) => l.id).toSet();
    final existingLiftsSnap = await _db.collection('lift-points').get();
    for (final doc in existingLiftsSnap.docs) {
      if (!validIds.contains(doc.id)) {
        await doc.reference.delete();
      }
    }
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final todayIso = nowIso.substring(0, 10);
    for (final lift in kPoianaDefaultLifts) {
      await _db.collection('lift-points').doc(lift.id).set(
        {
          'id': lift.id,
          'name': lift.name,
          'code': lift.code,
          'type': lift.type.name,
          'locationName': lift.locationName,
          'verticalMeters': lift.verticalMeters,
          'points': lift.defaultPoints,
          'defaultPoints': lift.defaultPoints,
          'verifiedDay': todayIso,
          'updatedByUid': adminUser.uid,
          'updatedByName': adminUser.fullName,
          'updatedAt': nowIso,
        },
        SetOptions(merge: true),
      );
      liftPointsSeeded++;
    }

    // 4. Delete ONLY legacy v1 camps (docs missing v2 `campType` & `instructorIds`) + their subcollections
    final campsSnap = await _db.collection('camps').get();
    for (final doc in campsSnap.docs) {
      final data = doc.data();
      final isV2Camp =
          data.containsKey('campType') && data.containsKey('instructorIds');
      if (isV2Camp) continue;
      for (final sub in const ['lifts', 'skiGroups', 'participants', 'liftOverrides']) {
        try {
          final subSnap = await doc.reference.collection(sub).get();
          for (final sDoc in subSnap.docs) {
            await sDoc.reference.delete();
          }
        } catch (_) {}
      }
      await doc.reference.delete();
      legacyCampsDeleted++;
    }

    return AdminCleanupSummary(
      usersCleaned: usersCleaned,
      legacyCampsDeleted: legacyCampsDeleted,
      pendingUpdatesDeleted: pendingUpdatesDeleted,
      liftPointsSeeded: liftPointsSeeded,
    );
  }

  @override
  Future<Camp> seedV2TestCamp({required AppUser adminUser}) async {
    final now = DateTime.now().toUtc();
    final nowIso = now.toIso8601String();
    final campId = 'camp-test-v2-${now.millisecondsSinceEpoch.toString().substring(7)}';
    final skiDays = List.generate(
      4,
      (i) => now.add(Duration(days: i)).toIso8601String().substring(0, 10),
    );
    final camp = Camp(
      id: campId,
      name: 'Schi Adulți — Test v2 Poiana Brașov',
      campCode: 'test-v2',
      joinCode: 'pdftest',
      campType: CampType.adultSki,
      pricingCategory: PricingCategory.adult,
      skiDays: skiDays,
      lifts: kPoianaDefaultLifts,
      instructorIds: [adminUser.uid],
    );

    final campRef = _db.collection('camps').doc(campId);
    final batch = _db.batch();
    batch.set(campRef, camp.toJson());

    final grpId = 'grp-${adminUser.uid.substring(0, 6)}';
    final group = SkiGroup(
      id: grpId,
      name: adminUser.firstName.isNotEmpty ? adminUser.firstName : 'Grupa Mea',
      instructorUid: adminUser.uid,
      instructorName: adminUser.fullName,
      discipline: 'ski',
      createdAt: nowIso,
    );
    batch.set(campRef.collection('groups').doc(grpId), group.toJson());

    final sampleParticipants = [
      Participant(
        id: 'p-test-1',
        sortOrder: 1,
        firstName: 'Andrei',
        lastName: 'Test',
        phone: '0722000111',
        currentGroupId: grpId,
        currentGroupName: group.name,
        deposit: 300,
      ),
      Participant(
        id: 'p-test-2',
        sortOrder: 2,
        firstName: 'Maria',
        lastName: 'Test',
        phone: '0722000222',
        currentGroupId: grpId,
        currentGroupName: group.name,
        deposit: 300,
      ),
      Participant(
        id: adminUser.uid,
        sortOrder: 1001,
        firstName: adminUser.firstName,
        lastName: adminUser.lastName,
        phone: adminUser.phone,
        email: adminUser.email,
        isInstructor: true,
        linkedUserId: adminUser.uid,
        currentGroupId: grpId,
        currentGroupName: group.name,
      ),
    ];
    for (final p in sampleParticipants) {
      batch.set(campRef.collection('participants').doc(p.id), p.toJson());
    }

    final card = SkiCard(
      id: 'card-test-a1',
      serialNumber: '2026-1',
      cardType: PricingCategory.adult,
      assignedInstructorUid: adminUser.uid,
      assignedInstructorName: adminUser.fullName,
      pointsBeforeCamp: 0,
      pointsLoadedInCamp: 240,
    );
    batch.set(campRef.collection('cards').doc(card.id), card.toJson());

    await batch.commit();
    return camp;
  }

  @override
  Future<void> resetDemoData() async {
    // No-op in Firebase mode
  }
}
