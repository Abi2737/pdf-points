import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/poiana_constants.dart';
import '../../core/l10n/app_lang.dart';
import '../../core/validation/form_validators.dart';
import '../../domain/logic/excel_camp_parser.dart';
import '../../domain/models/camp_models.dart';
import '../../domain/models/lift_models.dart';
import '../../domain/models/tracking_models.dart';
import '../../domain/repositories/camp_repository.dart';

const _kDemoStoreKey = 'pdf_points_mobile_demo_v3';
const _kDemoAvatarKey = 'pdf_points_mobile_demo_avatar_v2';

const kDemoInstructorUser = AppUser(
  uid: 'instr-alex',
  role: UserRole.instructor,
  firstName: 'Alex',
  lastName: 'Munteanu',
  email: 'alex.demo@pdf-camps.ro',
  phone: '0744100200',
);

class LocalDemoAuthRepository implements AuthRepository {
  AppUser? _user = kDemoInstructorUser;
  bool _loadedAvatar = false;
  final _ctrl = StreamController<AppUser?>.broadcast();

  @override
  AppUser? get currentUser => _user;

  Future<void> _loadSavedAvatar() async {
    if (_loadedAvatar) return;
    _loadedAvatar = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedUrl = prefs.getString(_kDemoAvatarKey);
      if (savedUrl != null && savedUrl.isNotEmpty && _user != null) {
        _user = _user!.copyWith(photoUrl: savedUrl);
      }
    } catch (_) {}
  }

  @override
  Stream<AppUser?> watchCurrentUser() async* {
    yield _user;
    final before = _user;
    await _loadSavedAvatar();
    if (_user != before) {
      yield _user;
    }
    yield* _ctrl.stream;
  }

  @override
  Future<AppUser> signInWithEmail({required String email, required String password}) async {
    _user = kDemoInstructorUser.copyWith(email: email);
    _ctrl.add(_user);
    return _user!;
  }

  @override
  Future<AppUser> signInWithEmailOrPhone({
    required String identifier,
    required String password,
  }) async {
    final trimmed = identifier.trim();
    if (FormValidators.looksLikePhone(trimmed)) {
      _user = kDemoInstructorUser.copyWith(
        phone: FormValidators.normalizePhone(trimmed),
      );
      _ctrl.add(_user);
      return _user!;
    }
    return signInWithEmail(email: trimmed, password: password);
  }

  @override
  Future<AppUser?> signInWithGoogle() async {
    _user = kDemoInstructorUser;
    _ctrl.add(_user);
    return _user;
  }

  @override
  Future<AppUser> registerInstructor({
    required String firstName,
    required String lastName,
    required String phone,
    required String email,
    required String password,
  }) async {
    _user = kDemoInstructorUser.copyWith(
      firstName: FormValidators.normalizeName(firstName),
      lastName: FormValidators.normalizeName(lastName),
      phone: FormValidators.normalizePhone(phone),
      email: email.trim(),
    );
    _ctrl.add(_user);
    return _user!;
  }

  @override
  Future<String?> updateProfilePhoto({required Uint8List bytes}) async {
    final dataUri = 'data:image/jpeg;base64,${base64Encode(bytes)}';
    _user = (_user ?? kDemoInstructorUser).copyWith(photoUrl: dataUri);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kDemoAvatarKey, dataUri);
    } catch (_) {}
    _ctrl.add(_user);
    return dataUri;
  }

  @override
  Future<void> updateSelfProfile({
    required String firstName,
    required String lastName,
    String? phone,
  }) async {
    final current = _user ?? kDemoInstructorUser;
    _user = current.copyWith(
      firstName: FormValidators.normalizeName(firstName),
      lastName: FormValidators.normalizeName(lastName),
      phone: phone?.trim().isEmpty ?? true
          ? null
          : FormValidators.normalizePhone(phone!),
    );
    _ctrl.add(_user);
  }

  @override
  Future<void> signOut() async {
    _user = null;
    _ctrl.add(null);
  }
}

/// Offline-first demo repository persisted in SharedPreferences for immediate phone/simulator testing.
class LocalDemoCampRepository implements CampDataRepository {
  @override
  bool get isDemoMode => true;

  Map<String, CampBundle> _bundles = {};
  final List<AppUser> _pendingUsers = [];
  Future<void>? _loadFuture;
  final _ctrl = StreamController<void>.broadcast();

  /// Seed/inject pending users in tests or demo scenarios.
  void setPendingUsersForTesting(List<AppUser> users) {
    _pendingUsers
      ..clear()
      ..addAll(users);
    _ctrl.add(null);
  }

  Future<void> _ensureLoaded() => _loadFuture ??= _doLoad();

  Future<void> _doLoad() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kDemoStoreKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        _bundles = decoded.map((k, v) => MapEntry(k, _bundleFromJson(v as Map<String, dynamic>)));
        return;
      }
    } catch (_) {
      // Fall back to fresh seed
    }
    _bundles = _buildSeedBundles();
    await _persist();
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(_bundles.map((k, v) => MapEntry(k, _bundleToJson(v))));
      await prefs.setString(_kDemoStoreKey, encoded);
    } catch (_) {
      // Ignore in unit tests without platform channel
    }
    _ctrl.add(null);
  }

  @override
  Stream<List<Camp>> watchEnrolledCamps(String userUid, {bool isAdmin = false}) async* {
    await _ensureLoaded();
    yield _bundles.values.map((b) => b.camp).toList();
    await for (final _ in _ctrl.stream) {
      yield _bundles.values.map((b) => b.camp).toList();
    }
  }

  @override
  Future<Camp?> joinCampByCode({required String joinCode, required AppUser user}) async {
    await _ensureLoaded();
    final code = joinCode.trim().toLowerCase();
    for (final b in _bundles.values) {
      if (b.camp.joinCode.toLowerCase() == code) {
        return b.camp;
      }
    }
    return null;
  }

  @override
  Future<({String campId, String campName, bool autoApproved})>
      submitCampVerificationRequest({
    required String joinCode,
    required AppUser user,
    String? firstName,
    String? lastName,
    String? phone,
  }) async {
    await _ensureLoaded();
    if (user.blocked) {
      throw const FormatException('ACCOUNT_BLOCKED');
    }
    if (user.deactivated) {
      throw const FormatException('ACCOUNT_DEACTIVATED');
    }
    final code = joinCode.trim().toLowerCase();
    if (code == 'expired') {
      throw const FormatException('EXPIRED_CODE');
    }
    for (final b in _bundles.values) {
      if (b.camp.joinCode.toLowerCase() == code) {
        final now = DateTime.now().toUtc().toIso8601String();
        final normFirst = firstName?.trim().isNotEmpty == true
            ? FormValidators.normalizeName(firstName!)
            : user.firstName;
        final normLast = lastName?.trim().isNotEmpty == true
            ? FormValidators.normalizeName(lastName!)
            : user.lastName;
        final normPhone =
            phone?.trim().isEmpty ?? true ? user.phone : phone!.trim();

        if (b.camp.allowDirectInstructorJoin) {
          final nextInstructors = {...b.camp.instructorIds, user.uid}.toList();
          final alreadyParticipant =
              b.participants.any((p) => p.id == user.uid);
          final nextParticipants = alreadyParticipant
              ? b.participants
              : [
                  ...b.participants,
                  Participant(
                    id: user.uid,
                    sortOrder: 1050,
                    firstName: normFirst,
                    lastName: normLast,
                    email: user.email,
                    phone: normPhone,
                    isInstructor: true,
                    linkedUserId: user.uid,
                  ),
                ];
          _bundles[b.camp.id] = b.copyWith(
            camp: b.camp.copyWith(instructorIds: nextInstructors),
            participants: nextParticipants,
          );
          _pendingUsers.removeWhere((u) => u.uid == user.uid);
          await _persist();
          return (campId: b.camp.id, campName: b.camp.name, autoApproved: true);
        }

        final updated = user.copyWith(
          firstName: normFirst,
          lastName: normLast,
          phone: normPhone,
          requestedCampId: b.camp.id,
          requestedCampName: b.camp.name,
          requestedJoinCode: code,
          requestedAt: now,
          rejectedCampName: null,
          rejectedAt: null,
        );
        _pendingUsers.removeWhere((u) => u.uid == user.uid);
        _pendingUsers.add(updated);
        _ctrl.add(null);
        return (campId: b.camp.id, campName: b.camp.name, autoApproved: false);
      }
    }
    throw const FormatException('INVALID_CODE');
  }

  @override
  Stream<List<AppUser>> watchPendingCampRequests() async* {
    await _ensureLoaded();
    yield List<AppUser>.unmodifiable(
      _pendingUsers.where((u) => u.hasPendingCampRequest),
    );
    await for (final _ in _ctrl.stream) {
      yield List<AppUser>.unmodifiable(
        _pendingUsers.where((u) => u.hasPendingCampRequest),
      );
    }
  }

  @override
  Future<void> approvePendingUser({
    required AppUser pendingUser,
    required AppUser actor,
  }) async {
    await _ensureLoaded();
    _pendingUsers.removeWhere((u) => u.uid == pendingUser.uid);
    final campId = pendingUser.requestedCampId;
    if (campId != null && _bundles.containsKey(campId)) {
      final b = _bundles[campId]!;
      final nextInstructors = {...b.camp.instructorIds, pendingUser.uid}.toList();
      final alreadyParticipant = b.participants.any((p) => p.id == pendingUser.uid);
      final nextParticipants = alreadyParticipant
          ? b.participants
          : [
              ...b.participants,
              Participant(
                id: pendingUser.uid,
                sortOrder: 1001,
                firstName: pendingUser.firstName,
                lastName: pendingUser.lastName,
                email: pendingUser.email,
                phone: pendingUser.phone,
                isInstructor: true,
                linkedUserId: pendingUser.uid,
              ),
            ];
      _bundles[campId] = b.copyWith(
        camp: b.camp.copyWith(instructorIds: nextInstructors),
        participants: nextParticipants,
      );
      await _persist();
      return;
    }
    _ctrl.add(null);
  }

  @override
  Future<void> rejectPendingUser({
    required String uid,
    required String campName,
  }) async {
    await _ensureLoaded();
    final idx = _pendingUsers.indexWhere((u) => u.uid == uid);
    if (idx != -1) {
      final now = DateTime.now().toUtc().toIso8601String();
      _pendingUsers[idx] = _pendingUsers[idx].copyWith(
        requestedCampId: null,
        requestedCampName: null,
        requestedJoinCode: null,
        requestedAt: null,
        rejectedCampName: campName,
        rejectedAt: now,
      );
    }
    _ctrl.add(null);
  }

  @override
  Future<void> blockPendingUser({
    required String uid,
    String? phone,
  }) async {
    await _ensureLoaded();
    final idx = _pendingUsers.indexWhere((u) => u.uid == uid);
    if (idx != -1) {
      _pendingUsers[idx] = _pendingUsers[idx].copyWith(
        active: false,
        blocked: true,
        deactivated: false,
        deactivatedAt: null,
        deactivatedByUid: null,
        deactivatedByName: null,
        requestedCampId: null,
        requestedCampName: null,
        requestedJoinCode: null,
        requestedAt: null,
      );
    } else if (uid == kDemoInstructorUser.uid) {
      _pendingUsers.add(
        kDemoInstructorUser.copyWith(active: false, blocked: true, deactivated: false),
      );
    }
    _ctrl.add(null);
  }

  @override
  Future<void> unblockUser({required String uid}) async {
    await _ensureLoaded();
    final idx = _pendingUsers.indexWhere((u) => u.uid == uid);
    if (idx != -1) {
      _pendingUsers[idx] = _pendingUsers[idx].copyWith(
        blocked: false,
        active: false,
        deactivated: false,
        deactivatedAt: null,
        deactivatedByUid: null,
        deactivatedByName: null,
        requestedCampId: null,
        requestedCampName: null,
        requestedJoinCode: null,
        requestedAt: null,
      );
    }
    _ctrl.add(null);
  }

  @override
  Future<void> deleteUserProfile({
    required String uid,
    String? phone,
  }) async {
    await _ensureLoaded();
    _pendingUsers.removeWhere((u) => u.uid == uid);
    _ctrl.add(null);
  }

  @override
  Stream<CampBundle?> watchCampBundle(String campId) async* {
    await _ensureLoaded();
    yield _bundles[campId];
    await for (final _ in _ctrl.stream) {
      yield _bundles[campId];
    }
  }

  @override
  Future<SkiGroup> createSkiGroup({
    required String campId,
    required String name,
    required String instructorUid,
    required String instructorName,
    Uint8List? photoBytes,
  }) async {
    await _ensureLoaded();
    final b = _bundles[campId]!;
    final now = DateTime.now().toUtc().toIso8601String();
    final id = 'grp-${DateTime.now().microsecondsSinceEpoch}';
    final photoUrl = photoBytes != null
        ? 'data:image/jpeg;base64,${base64Encode(photoBytes)}'
        : null;
    final group = SkiGroup(
      id: id,
      name: name.trim(),
      instructorUid: instructorUid,
      instructorName: instructorName,
      photoUrl: photoUrl,
      createdAt: now,
    );
    final nextParticipants = b.participants.map((p) {
      if (p.isInstructor && (p.linkedUserId == instructorUid || p.id == instructorUid)) {
        return p.copyWith(currentGroupId: id, currentGroupName: group.name);
      }
      return p;
    }).toList();
    _bundles[campId] = b.copyWith(
      groups: [...b.groups, group],
      participants: nextParticipants,
    );
    await _persist();
    return group;
  }

  @override
  Future<String?> updateGroupPhoto({
    required String campId,
    required String groupId,
    required Uint8List photoBytes,
  }) async {
    await _ensureLoaded();
    final b = _bundles[campId];
    if (b == null) return null;
    final dataUri = 'data:image/jpeg;base64,${base64Encode(photoBytes)}';
    final nextGroups = b.groups
        .map((g) => g.id == groupId ? g.copyWith(photoUrl: dataUri) : g)
        .toList();
    _bundles[campId] = b.copyWith(groups: nextGroups);
    await _persist();
    return dataUri;
  }

  @override
  Future<void> assignParticipantToGroup({
    required String campId,
    required String participantId,
    required String groupId,
    required String groupName,
    required String actorUid,
    required String actorName,
    String? phone,
  }) async {
    await _ensureLoaded();
    final b = _bundles[campId];
    if (b == null) return;

    Participant? moving;
    for (final p in b.participants) {
      if (p.id == participantId) {
        moving = p;
        break;
      }
    }

    final nextNotices = List<GroupTransferNotice>.from(b.transferNotices);
    if (moving != null &&
        moving.currentGroupId != null &&
        moving.currentGroupId != groupId) {
      String? fromInstructorUid;
      for (final g in b.groups) {
        if (g.id == moving.currentGroupId) {
          fromInstructorUid = g.instructorUid;
          break;
        }
      }
      final now = DateTime.now().toUtc().toIso8601String();
      nextNotices.insert(
        0,
        GroupTransferNotice(
          id: 'tr-${DateTime.now().microsecondsSinceEpoch}',
          participantId: moving.id,
          participantName: moving.fullName,
          fromGroupId: moving.currentGroupId,
          fromGroupName: moving.currentGroupName,
          fromInstructorUid: fromInstructorUid,
          toGroupId: groupId,
          toGroupName: groupName,
          movedByUid: actorUid,
          movedByName: actorName,
          createdAt: now,
        ),
      );
    }

    final nextParticipants = b.participants.map((p) {
      if (p.id != participantId) return p;
      return p.copyWith(
        currentGroupId: groupId,
        currentGroupName: groupName,
        phone: (phone != null && phone.trim().isNotEmpty)
            ? phone.trim()
            : p.phone,
      );
    }).toList();
    _bundles[campId] = b.copyWith(
      participants: nextParticipants,
      transferNotices: nextNotices,
    );
    await _persist();
  }

  @override
  Future<void> removeParticipantFromGroup({
    required String campId,
    required String participantId,
    required String actorUid,
    required String actorName,
  }) async {
    await _ensureLoaded();
    final b = _bundles[campId];
    if (b == null) return;
    final nextParticipants = b.participants.map((p) {
      if (p.id != participantId) return p;
      return p.copyWith(currentGroupId: null, currentGroupName: null);
    }).toList();
    _bundles[campId] = b.copyWith(participants: nextParticipants);
    await _persist();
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
    await _ensureLoaded();
    final b = _bundles[campId]!;
    final maxSort = b.participants
        .where((p) => !p.isInstructor)
        .fold<int>(0, (m, p) => p.sortOrder > m ? p.sortOrder : m);
    final participant = Participant(
      id: 'p-inst-${DateTime.now().microsecondsSinceEpoch}',
      sortOrder: maxSort + 1,
      firstName: firstName.trim(),
      lastName: lastName.trim(),
      phone: phone?.trim().isNotEmpty == true ? phone!.trim() : null,
      comment: comment?.trim().isNotEmpty == true ? comment!.trim() : null,
      currentGroupId: groupId,
      currentGroupName: groupName,
      addedByInstructor: true,
      createdByUid: actorUid,
    );
    _bundles[campId] = b.copyWith(participants: [...b.participants, participant]);
    await _persist();
    return participant;
  }

  @override
  Future<void> updateParticipantDetails({
    required String campId,
    required String participantId,
    String? phone,
    String? comment,
    String? actorUid,
    String? actorName,
  }) async {
    await _ensureLoaded();
    final b = _bundles[campId];
    if (b == null) return;
    final nextParticipants = b.participants.map((p) {
      if (p.id != participantId) return p;
      return p.copyWith(
        phone: phone?.trim().isNotEmpty == true ? phone!.trim() : null,
        comment: comment?.trim().isNotEmpty == true ? comment!.trim() : null,
      );
    }).toList();
    _bundles[campId] = b.copyWith(participants: nextParticipants);
    await _persist();
  }

  @override
  Future<void> acknowledgeTransferNotice({
    required String campId,
    required String noticeId,
  }) async {
    await _ensureLoaded();
    final b = _bundles[campId];
    if (b == null) return;
    final now = DateTime.now().toUtc().toIso8601String();
    final nextNotices = b.transferNotices
        .map((n) => n.id == noticeId
            ? n.copyWith(acknowledged: true, acknowledgedAt: now)
            : n)
        .toList();
    _bundles[campId] = b.copyWith(transferNotices: nextNotices);
    await _persist();
  }

  @override
  Future<void> addLiftEvents({
    required String campId,
    required List<LiftEvent> events,
    required String actorName,
  }) async {
    await _ensureLoaded();
    final b = _bundles[campId];
    if (b == null) return;
    _bundles[campId] = b.copyWith(liftEvents: [...events, ...b.liftEvents]);
    await _persist();
  }

  @override
  Future<void> softDeleteLiftEvent({
    required String campId,
    required String eventId,
    required String actorUid,
    required String actorName,
  }) async {
    await _ensureLoaded();
    final b = _bundles[campId];
    if (b == null) return;
    final now = DateTime.now().toIso8601String();
    final next = b.liftEvents
        .map((e) => e.id == eventId ? e.copyWith(deleted: true, updatedAt: now) : e)
        .toList();
    _bundles[campId] = b.copyWith(liftEvents: next);
    await _persist();
  }

  @override
  Future<void> addAlert({required String campId, required CampAlert alert}) async {
    await _ensureLoaded();
    final b = _bundles[campId];
    if (b == null) return;
    _bundles[campId] = b.copyWith(alerts: [alert, ...b.alerts]);
    await _persist();
  }

  @override
  Future<void> resolveAlert({required String campId, required String alertId}) async {
    await _ensureLoaded();
    final b = _bundles[campId];
    if (b == null) return;
    final now = DateTime.now().toIso8601String();
    final next = b.alerts
        .map((a) => a.id == alertId ? a.copyWith(status: 'resolved', resolvedAt: now) : a)
        .toList();
    _bundles[campId] = b.copyWith(alerts: next);
    await _persist();
  }

  @override
  Future<void> updateLiftDefaultPoints({
    required String campId,
    required String liftId,
    required int newPoints,
    required String actorUid,
    required String actorName,
  }) async {
    await _ensureLoaded();
    final todayIso = DateTime.now().toUtc().toIso8601String().substring(0, 10);
    // Global Poiana Brașov lift-points update applies across all camps + marks verifiedDay
    for (final entry in _bundles.entries.toList()) {
      final b = entry.value;
      final nextLifts = b.camp.lifts
          .map((l) => l.id == liftId
              ? l.copyWith(defaultPoints: newPoints, verifiedDay: todayIso)
              : l)
          .toList();
      _bundles[entry.key] = b.copyWith(camp: b.camp.copyWith(lifts: nextLifts));
    }
    await _persist();
  }

  @override
  Future<void> upsertLiveLocation({
    required String campId,
    required LiveLocation location,
  }) async {
    await _ensureLoaded();
    final b = _bundles[campId];
    if (b == null) return;
    final next = b.liveLocations
        .where((l) => l.instructorUid != location.instructorUid)
        .toList()
      ..insert(0, location);
    _bundles[campId] = b.copyWith(liveLocations: next);
    await _persist();
  }

  @override
  Future<void> saveGpxTrack({
    required String campId,
    required GpxTrack track,
    required String gpxXmlContent,
  }) async {
    await _ensureLoaded();
    final b = _bundles[campId];
    if (b == null) return;
    final next = [track, ...b.gpxTracks.where((t) => t.id != track.id)];
    _bundles[campId] = b.copyWith(gpxTracks: next);
    await _persist();
  }

  @override
  Future<Camp> importExcelCamp({
    required ParsedExcelCamp parsed,
    required AppUser adminUser,
  }) async {
    await _ensureLoaded();
    final camp = parsed.camp.copyWith(
      instructorIds: [adminUser.uid],
      managerIds: [adminUser.uid],
    );
    _bundles[camp.id] = CampBundle(
      camp: camp,
      participants: parsed.participants,
      groups: const [],
      liftEvents: parsed.liftEvents,
      cards: parsed.cards,
      alerts: const [],
    );
    await _persist();
    return camp;
  }

  @override
  Future<Camp> createManualCamp({
    required Camp camp,
    required DateTime inviteExpiresAt,
    required AppUser creator,
  }) async {
    await _ensureLoaded();
    final finalCamp = camp.copyWith(
      lifts: camp.lifts.isEmpty ? kPoianaDefaultLifts : camp.lifts,
      instructorIds: {...camp.instructorIds, creator.uid}.toList(),
      managerIds: {...camp.managerIds, creator.uid}.toList(),
    );
    _bundles[finalCamp.id] = CampBundle(
      camp: finalCamp,
      participants: [
        Participant(
          id: creator.uid,
          sortOrder: 1001,
          firstName: creator.firstName,
          lastName: creator.lastName,
          email: creator.email,
          isInstructor: true,
          linkedUserId: creator.uid,
        ),
      ],
      groups: const [],
      liftEvents: const [],
      cards: const [],
      alerts: const [],
    );
    await _persist();
    return finalCamp;
  }

  @override
  Future<DateTime?> getCampInviteExpiry(String joinCode) async {
    return DateTime.now().toUtc().add(const Duration(days: 14));
  }

  @override
  Future<void> updateCamp({
    required Camp updatedCamp,
    String? previousJoinCode,
    DateTime? inviteExpiresAt,
    required AppUser adminUser,
  }) async {
    await _ensureLoaded();
    final newCode = FormValidators.normalizeCampInviteCode(updatedCamp.joinCode);
    if (newCode.isNotEmpty) {
      final err = FormValidators.validateCampInviteCode(
        newCode,
        l10n: AppLangX.fromCode(adminUser.preferredLanguage).l10n,
      );
      if (err != null) {
        throw FormatException(err);
      }
    }
    final b = _bundles[updatedCamp.id];
    if (b == null) return;
    _bundles[updatedCamp.id] = b.copyWith(
      camp: updatedCamp.copyWith(joinCode: newCode),
    );
    await _persist();
  }

  @override
  Future<void> deleteCamp({
    required String campId,
    String? joinCode,
  }) async {
    await _ensureLoaded();
    _bundles.remove(campId);
    await _persist();
  }

  @override
  Future<List<AppUser>> listAllUsers() async {
    final byUid = <String, AppUser>{
      kDemoInstructorUser.uid: kDemoInstructorUser,
      for (final u in _pendingUsers) u.uid: u,
    };
    return byUid.values
        .where(
          (u) => u.active || u.hasPendingCampRequest || u.isDeactivated || u.blocked,
        )
        .toList();
  }

  @override
  Stream<Map<String, AppUser>> watchUserProfiles() async* {
    Map<String, AppUser> snapshot() => {
          kDemoInstructorUser.uid: kDemoInstructorUser,
          for (final u in _pendingUsers) u.uid: u,
        };
    yield snapshot();
    await for (final _ in _ctrl.stream) {
      yield snapshot();
    }
  }

  @override
  Future<void> setUserActiveStatus({
    required String uid,
    required bool active,
    AppUser? actor,
  }) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    AppUser apply(AppUser u) => active
        ? u.copyWith(
            active: true,
            blocked: false,
            deactivated: false,
            deactivatedAt: null,
            deactivatedByUid: null,
            deactivatedByName: null,
          )
        : u.copyWith(
            active: false,
            deactivated: true,
            deactivatedAt: nowIso,
            deactivatedByUid: actor?.uid,
            deactivatedByName: actor?.fullName,
          );

    final idx = _pendingUsers.indexWhere((u) => u.uid == uid);
    if (idx != -1) {
      _pendingUsers[idx] = apply(_pendingUsers[idx]);
    } else if (uid == kDemoInstructorUser.uid) {
      _pendingUsers.add(apply(kDemoInstructorUser));
    }
    _ctrl.add(null);
  }

  @override
  Future<void> setUserRole({
    required String uid,
    required UserRole role,
  }) async {
    final idx = _pendingUsers.indexWhere((u) => u.uid == uid);
    if (idx != -1) {
      _pendingUsers[idx] = _pendingUsers[idx].copyWith(role: role);
    } else if (uid == kDemoInstructorUser.uid) {
      _pendingUsers.add(kDemoInstructorUser.copyWith(role: role));
    }
    _ctrl.add(null);
  }

  @override
  Future<void> resetDemoData() async {
    _bundles = _buildSeedBundles();
    _loadFuture = Future.value();
    await _persist();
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
                .map((e) => GroupTransferNotice.fromJson(e as Map<String, dynamic>))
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

  static const _kDemoPoianaPolyline =
      '[[45.59140,25.55220],[45.58610,25.55610],[45.57920,25.56120],[45.57010,25.56730],[45.57380,25.56980],[45.57780,25.57050],[45.58150,25.56650],[45.58440,25.56120],[45.58720,25.55780],[45.58980,25.55420],[45.59140,25.55220]]';

  Map<String, CampBundle> _buildSeedBundles() {
    final nowDt = DateTime.now().toUtc();
    final now = nowDt.toIso8601String();
    final twoMinAgo = nowDt.subtract(const Duration(minutes: 2)).toIso8601String();
    final fiveMinAgo = nowDt.subtract(const Duration(minutes: 5)).toIso8601String();
    return {
      'camp-adulti-2027': CampBundle(
        camp: const Camp(
          id: 'camp-adulti-2027',
          name: 'Schi Adulți 1 — Poiana Brașov',
          campCode: 'adulti1-2027',
          joinCode: 'pdfiarna',
          campType: CampType.adultSki,
          pricingCategory: PricingCategory.adult,
          skiDays: ['2027-01-14', '2027-01-15', '2027-01-16', '2027-01-17'],
          lifts: kPoianaDefaultLifts,
          instructorIds: ['instr-alex', 'instr-elena'],
        ),
        groups: [
          SkiGroup(
            id: 'grp-alex',
            name: 'Alex',
            instructorUid: 'instr-alex',
            instructorName: 'Alex Munteanu',
            discipline: 'ski',
            createdAt: now,
          ),
          SkiGroup(
            id: 'grp-elena',
            name: 'Elena',
            instructorUid: 'instr-elena',
            instructorName: 'Elena Radu',
            discipline: 'ski',
            createdAt: now,
          ),
        ],
        participants: const [
          Participant(id: 'p-a1', sortOrder: 1, firstName: 'Andrei', lastName: 'Popescu', phone: '0722111222', currentGroupId: 'grp-alex', currentGroupName: 'Alex', deposit: 400),
          Participant(id: 'p-a2', sortOrder: 2, firstName: 'Maria', lastName: 'Ionescu', phone: '0722333444', currentGroupId: 'grp-alex', currentGroupName: 'Alex', deposit: 300),
          Participant(id: 'p-a3', sortOrder: 3, firstName: 'Radu', lastName: 'Dumitrescu', phone: '0722555666', currentGroupId: 'grp-elena', currentGroupName: 'Elena', deposit: 300),
          Participant(id: 'p-a4', sortOrder: 4, firstName: 'Sofia', lastName: 'Marinescu', phone: '0722777888', pricingCategoryOverride: PricingCategory.child, currentGroupId: 'grp-elena', currentGroupName: 'Elena', deposit: 200),
          Participant(id: 'instr-alex', sortOrder: 1001, firstName: 'Alex', lastName: 'Munteanu', phone: '0744100200', isInstructor: true, linkedUserId: 'instr-alex', currentGroupId: 'grp-alex', currentGroupName: 'Alex'),
          Participant(id: 'instr-elena', sortOrder: 1002, firstName: 'Elena', lastName: 'Radu', phone: '0744300400', isInstructor: true, linkedUserId: 'instr-elena', currentGroupId: 'grp-elena', currentGroupName: 'Elena'),
        ],
        liftEvents: [
          LiftEvent(id: 'ev-1', day: '2027-01-14', timestamp: '2027-01-14T09:30:00Z', personId: 'p-a1', recordedByUid: 'instr-alex', liftId: 'postavaru-express-c', liftName: 'Postăvarul Express (C)', liftType: LiftType.gondola, locationName: kPoianaBrasovLocation, points: 6, cardId: 'card-a1', cardType: PricingCategory.adult, createdAt: now),
          LiftEvent(id: 'ev-2', day: '2027-01-14', timestamp: '2027-01-14T09:30:00Z', personId: 'p-a2', recordedByUid: 'instr-alex', liftId: 'postavaru-express-c', liftName: 'Postăvarul Express (C)', liftType: LiftType.gondola, locationName: kPoianaBrasovLocation, points: 6, cardId: 'card-a1', cardType: PricingCategory.adult, createdAt: now),
          LiftEvent(id: 'ev-3', day: '2027-01-14', timestamp: '2027-01-14T09:30:00Z', personId: 'instr-alex', personIsInstructor: true, recordedByUid: 'instr-alex', liftId: 'postavaru-express-c', liftName: 'Postăvarul Express (C)', liftType: LiftType.gondola, locationName: kPoianaBrasovLocation, points: 6, cardId: 'card-a1', cardType: PricingCategory.adult, createdAt: now),
        ],
        cards: const [
          SkiCard(id: 'card-a1', serialNumber: '1640-1', cardType: PricingCategory.adult, assignedInstructorUid: 'instr-alex', assignedInstructorName: 'Alex Munteanu', pointsBeforeCamp: 40, pointsLoadedInCamp: 240),
          SkiCard(id: 'card-a2', serialNumber: '1639-3', cardType: PricingCategory.adult, assignedInstructorUid: 'instr-elena', assignedInstructorName: 'Elena Radu', pointsBeforeCamp: 0, pointsLoadedInCamp: 240),
        ],
        alerts: [
          CampAlert(
            id: 'al-1',
            type: AlertType.meetup,
            createdByUid: 'instr-elena',
            createdByName: 'Elena Radu',
            message: 'Ne vedem la 13:00 la Cabana Postăvarul pentru prânz!',
            lat: 45.5718,
            lng: 25.5648,
            createdAt: now,
          ),
        ],
        transferNotices: [
          GroupTransferNotice(
            id: 'tr-demo-1',
            participantId: 'p-a3',
            participantName: 'Radu Dumitrescu',
            fromGroupId: 'grp-alex',
            fromGroupName: 'Alex',
            fromInstructorUid: 'instr-alex',
            toGroupId: 'grp-elena',
            toGroupName: 'Elena',
            movedByUid: 'instr-elena',
            movedByName: 'Elena Radu',
            createdAt: now,
          ),
        ],
        liveLocations: [
          LiveLocation(
            instructorUid: 'instr-elena',
            instructorName: 'Elena Radu',
            groupName: 'Elena',
            lat: 45.5701,
            lng: 25.5673,
            altitudeMeters: 1604,
            batteryPercent: 78,
            mode: TrackingMode.hybrid,
            lastLiftName: 'Postăvarul Express (C)',
            updatedAt: twoMinAgo,
          ),
          LiveLocation(
            instructorUid: 'instr-florin',
            instructorName: 'Florin Ionescu',
            groupName: 'Florin',
            lat: 45.5815,
            lng: 25.5665,
            altitudeMeters: 1340,
            batteryPercent: 64,
            mode: TrackingMode.highAccuracyGpx,
            lastLiftName: 'Ruia (J)',
            updatedAt: fiveMinAgo,
          ),
        ],
        gpxTracks: [
          GpxTrack(
            id: 'gpx-demo-1',
            instructorUid: 'instr-alex',
            instructorName: 'Alex Munteanu',
            groupId: 'grp-alex',
            groupName: 'Alex',
            day: '2027-01-14',
            storagePath: 'camps/camp-adulti-2027/gpx/2027-01-14/gpx-demo-1.gpx',
            simplifiedPolyline: _kDemoPoianaPolyline,
            stats: const GpxTrackStats(
              distanceKm: 7.4,
              verticalDropM: 584,
              verticalAscentM: 584,
              maxSpeedKmh: 48.2,
              durationMinutes: 42,
              liftCount: 1,
            ),
            associatedParticipantIds: const ['p-a1', 'p-a2'],
            startedAt: '2027-01-14T09:15:00Z',
            endedAt: '2027-01-14T09:57:00Z',
            uploadedAt: now,
          ),
        ],
      ),
      'camp-copii-2027': CampBundle(
        camp: const Camp(
          id: 'camp-copii-2027',
          name: 'Copii 1 — Poiana Brașov (A + C)',
          campCode: 'copii1-2027',
          joinCode: 'pdfcopii',
          campType: CampType.kids,
          pricingCategory: PricingCategory.child,
          skiDays: ['2027-01-04', '2027-01-05', '2027-01-06', '2027-01-07'],
          lifts: kPoianaDefaultLifts,
          instructorIds: ['instr-alex'],
        ),
        groups: [
          SkiGroup(id: 'grp-kids-alex', name: 'Alex (Copii)', instructorUid: 'instr-alex', instructorName: 'Alex Munteanu', createdAt: now),
        ],
        participants: const [
          Participant(id: 'p-c1', sortOrder: 1, firstName: 'Luca', lastName: 'Stan', phone: '0733111222', currentGroupId: 'grp-kids-alex', currentGroupName: 'Alex (Copii)', deposit: 150),
          Participant(id: 'p-c2', sortOrder: 2, firstName: 'Emma', lastName: 'Stan', phone: '0733111222', currentGroupId: 'grp-kids-alex', currentGroupName: 'Alex (Copii)', deposit: 200),
          Participant(id: 'p-c3', sortOrder: 3, firstName: 'Teodor', lastName: 'Roșu', phone: '0733444555', currentGroupId: 'grp-other', currentGroupName: 'Florin', deposit: 150),
          Participant(id: 'instr-alex', sortOrder: 1001, firstName: 'Alex', lastName: 'Munteanu', isInstructor: true, linkedUserId: 'instr-alex', currentGroupId: 'grp-kids-alex', currentGroupName: 'Alex (Copii)'),
        ],
        liftEvents: [
          LiftEvent(id: 'evc-1', day: '2027-01-04', timestamp: '2027-01-04T10:00:00Z', personId: 'p-c1', recordedByUid: 'instr-alex', liftId: 'bradul-d', liftName: 'Bradul (D)', liftType: LiftType.skilift, locationName: kPoianaBrasovLocation, points: 24, cardId: 'card-kc1', cardType: PricingCategory.child, createdAt: now),
          LiftEvent(id: 'evc-2', day: '2027-01-04', timestamp: '2027-01-04T10:00:00Z', personId: 'p-c2', recordedByUid: 'instr-alex', liftId: 'postavaru-express-c', liftName: 'Postăvarul Express (C)', liftType: LiftType.gondola, locationName: kPoianaBrasovLocation, points: 42, cardId: 'card-kc1', cardType: PricingCategory.child, createdAt: now),
          LiftEvent(id: 'evc-3', day: '2027-01-04', timestamp: '2027-01-04T10:00:00Z', personId: 'instr-alex', personIsInstructor: true, recordedByUid: 'instr-alex', liftId: 'postavaru-express-c', liftName: 'Postăvarul Express (C)', liftType: LiftType.gondola, locationName: kPoianaBrasovLocation, points: 36, cardId: 'card-ka1', cardType: PricingCategory.adult, createdAt: now),
        ],
        cards: const [
          SkiCard(id: 'card-ka1', serialNumber: '0403-5', cardType: PricingCategory.adult, assignedInstructorUid: 'instr-alex', assignedInstructorName: 'Alex Munteanu', pointsBeforeCamp: 0, pointsLoadedInCamp: 240),
          SkiCard(id: 'card-kc1', serialNumber: '6090-8', cardType: PricingCategory.child, assignedInstructorUid: 'instr-alex', assignedInstructorName: 'Alex Munteanu', pointsBeforeCamp: 0, pointsLoadedInCamp: 80),
        ],
        alerts: const [],
      ),
      'camp-tura-2027': CampBundle(
        camp: const Camp(
          id: 'camp-tura-2027',
          name: 'Ski de Tură — Postăvarul & Bucegi',
          campCode: 'skitura-2027',
          joinCode: 'pdftura',
          campType: CampType.skiTouring,
          pricingCategory: PricingCategory.adult,
          locationMode: 'multi_location',
          skiDays: ['2027-02-20', '2027-02-21', '2027-02-22'],
          lifts: kPoianaDefaultLifts,
          instructorIds: ['instr-alex'],
        ),
        groups: [
          SkiGroup(id: 'grp-tour', name: 'Echipa Tură', instructorUid: 'instr-alex', instructorName: 'Alex Munteanu', createdAt: now),
        ],
        participants: const [
          Participant(id: 'p-t1', sortOrder: 1, firstName: 'Cristian', lastName: 'Vasile', phone: '0755123456', currentGroupId: 'grp-tour', currentGroupName: 'Echipa Tură', deposit: 150),
          Participant(id: 'p-t2', sortOrder: 2, firstName: 'Ioana', lastName: 'Neagu', phone: '0755654321', currentGroupId: 'grp-tour', currentGroupName: 'Echipa Tură', deposit: 150),
          Participant(id: 'instr-alex', sortOrder: 1001, firstName: 'Alex', lastName: 'Munteanu', isInstructor: true, linkedUserId: 'instr-alex', currentGroupId: 'grp-tour', currentGroupName: 'Echipa Tură'),
        ],
        liftEvents: [
          LiftEvent(id: 'evt-1', day: '2027-02-20', timestamp: '2027-02-20T09:00:00Z', personId: 'p-t1', recordedByUid: 'instr-alex', liftId: 'postavaru-express-c', liftName: 'Postăvarul Express (C)', liftType: LiftType.gondola, locationName: kPoianaBrasovLocation, points: 6, createdAt: now),
          LiftEvent(id: 'evt-2', day: '2027-02-21', timestamp: '2027-02-21T08:45:00Z', personId: 'p-t1', recordedByUid: 'instr-alex', pricingMode: LiftPricingMode.directRon, liftId: 'sinaia-gondola', liftName: 'Telegondola Sinaia', liftType: LiftType.gondola, locationName: 'Sinaia', directCostRon: 85, paidDirectlyByParticipant: false, createdAt: now),
          LiftEvent(id: 'evt-3', day: '2027-02-22', timestamp: '2027-02-22T09:15:00Z', personId: 'p-t1', recordedByUid: 'instr-alex', pricingMode: LiftPricingMode.directRon, liftId: 'balea-telecabina', liftName: 'Telecabina Bâlea Lac', liftType: LiftType.cableCar, locationName: 'Bâlea Lac', directCostRon: 120, paidDirectlyByParticipant: true, createdAt: now),
        ],
        cards: const [],
        alerts: const [],
      ),
    };
  }
}
