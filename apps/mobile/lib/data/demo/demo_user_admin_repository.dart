import '../../domain/models/camp_models.dart';
import '../../domain/repositories/user_admin_repository.dart';
import 'demo_seed_data.dart';
import 'demo_store.dart';

class LocalDemoUserAdminRepository implements UserAdminRepository {
  final LocalDemoStore _store;

  LocalDemoUserAdminRepository(this._store);

  @override
  Stream<List<AppUser>> watchPendingCampRequests() async* {
    await _store.ensureLoaded();
    yield List<AppUser>.unmodifiable(
      _store.pendingUsers.where((u) => u.hasPendingCampRequest),
    );
    await for (final _ in _store.changes) {
      yield List<AppUser>.unmodifiable(
        _store.pendingUsers.where((u) => u.hasPendingCampRequest),
      );
    }
  }

  @override
  Future<void> approvePendingUser({
    required AppUser pendingUser,
    required AppUser actor,
  }) async {
    await _store.ensureLoaded();
    _store.pendingUsers.removeWhere((u) => u.uid == pendingUser.uid);
    final campId = pendingUser.requestedCampId;
    if (campId != null && _store.bundles.containsKey(campId)) {
      final b = _store.bundles[campId]!;
      final nextInstructors = {...b.camp.instructorIds, pendingUser.uid}.toList();
      final alreadyParticipant =
          b.participants.any((p) => p.id == pendingUser.uid);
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
      _store.bundles[campId] = b.copyWith(
        camp: b.camp.copyWith(instructorIds: nextInstructors),
        participants: nextParticipants,
      );
      await _store.persist();
      return;
    }
    _store.notify();
  }

  @override
  Future<void> rejectPendingUser({
    required String uid,
    required String campName,
  }) async {
    await _store.ensureLoaded();
    final idx = _store.pendingUsers.indexWhere((u) => u.uid == uid);
    if (idx != -1) {
      final now = DateTime.now().toUtc().toIso8601String();
      _store.pendingUsers[idx] = _store.pendingUsers[idx].copyWith(
        requestedCampId: null,
        requestedCampName: null,
        requestedJoinCode: null,
        requestedAt: null,
        rejectedCampName: campName,
        rejectedAt: now,
      );
    }
    _store.notify();
  }

  @override
  Future<void> blockPendingUser({
    required String uid,
    String? phone,
  }) async {
    await _store.ensureLoaded();
    final idx = _store.pendingUsers.indexWhere((u) => u.uid == uid);
    if (idx != -1) {
      _store.pendingUsers[idx] = _store.pendingUsers[idx].copyWith(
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
      _store.pendingUsers.add(
        kDemoInstructorUser.copyWith(
          active: false,
          blocked: true,
          deactivated: false,
        ),
      );
    }
    _store.notify();
  }

  @override
  Future<void> unblockUser({required String uid}) async {
    await _store.ensureLoaded();
    final idx = _store.pendingUsers.indexWhere((u) => u.uid == uid);
    if (idx != -1) {
      _store.pendingUsers[idx] = _store.pendingUsers[idx].copyWith(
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
    _store.notify();
  }

  @override
  Future<void> deleteUserProfile({
    required String uid,
    String? phone,
  }) async {
    await _store.ensureLoaded();
    _store.pendingUsers.removeWhere((u) => u.uid == uid);
    _store.notify();
  }

  @override
  Future<List<AppUser>> listAllUsers() async {
    final byUid = <String, AppUser>{
      kDemoInstructorUser.uid: kDemoInstructorUser,
      for (final u in _store.pendingUsers) u.uid: u,
    };
    return byUid.values
        .where(
          (u) =>
              u.active || u.hasPendingCampRequest || u.isDeactivated || u.blocked,
        )
        .toList();
  }

  @override
  Stream<Map<String, AppUser>> watchUserProfiles() async* {
    Map<String, AppUser> snapshot() => {
          kDemoInstructorUser.uid: kDemoInstructorUser,
          for (final u in _store.pendingUsers) u.uid: u,
        };
    yield snapshot();
    await for (final _ in _store.changes) {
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

    final idx = _store.pendingUsers.indexWhere((u) => u.uid == uid);
    if (idx != -1) {
      _store.pendingUsers[idx] = apply(_store.pendingUsers[idx]);
    } else if (uid == kDemoInstructorUser.uid) {
      _store.pendingUsers.add(apply(kDemoInstructorUser));
    }
    _store.notify();
  }

  @override
  Future<void> setUserRole({
    required String uid,
    required UserRole role,
  }) async {
    final idx = _store.pendingUsers.indexWhere((u) => u.uid == uid);
    if (idx != -1) {
      _store.pendingUsers[idx] = _store.pendingUsers[idx].copyWith(role: role);
    } else if (uid == kDemoInstructorUser.uid) {
      _store.pendingUsers.add(kDemoInstructorUser.copyWith(role: role));
    }
    _store.notify();
  }
}
