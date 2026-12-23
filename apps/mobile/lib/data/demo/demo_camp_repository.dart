import '../../core/constants/poiana_constants.dart';
import '../../core/l10n/app_lang.dart';
import '../../core/validation/form_validators.dart';
import '../../domain/logic/excel_camp_parser.dart';
import '../../domain/models/camp_models.dart';
import '../../domain/repositories/camp_repository.dart';
import 'demo_store.dart';

class LocalDemoCampRepository implements CampRepository {
  final LocalDemoStore _store;

  LocalDemoCampRepository([LocalDemoStore? store])
      : _store = store ?? LocalDemoStore();

  LocalDemoStore get store => _store;

  @override
  bool get isDemoMode => true;

  @override
  Stream<List<Camp>> watchEnrolledCamps(
    String userUid, {
    bool isAdmin = false,
  }) async* {
    await _store.ensureLoaded();
    yield _store.bundles.values.map((b) => b.camp).toList();
    await for (final _ in _store.changes) {
      yield _store.bundles.values.map((b) => b.camp).toList();
    }
  }

  @override
  Stream<Camp?> watchCamp(String campId) async* {
    await _store.ensureLoaded();
    yield _store.bundles[campId]?.camp;
    await for (final _ in _store.changes) {
      yield _store.bundles[campId]?.camp;
    }
  }

  @override
  Future<Camp?> joinCampByCode({
    required String joinCode,
    required AppUser user,
  }) async {
    await _store.ensureLoaded();
    final code = joinCode.trim().toLowerCase();
    for (final b in _store.bundles.values) {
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
    await _store.ensureLoaded();
    if (user.blocked) throw const FormatException('ACCOUNT_BLOCKED');
    if (user.deactivated) throw const FormatException('ACCOUNT_DEACTIVATED');

    final code = joinCode.trim().toLowerCase();
    if (code == 'expired') throw const FormatException('EXPIRED_CODE');

    for (final b in _store.bundles.values) {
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
          _store.bundles[b.camp.id] = b.copyWith(
            camp: b.camp.copyWith(instructorIds: nextInstructors),
            participants: nextParticipants,
          );
          _store.pendingUsers.removeWhere((u) => u.uid == user.uid);
          await _store.persist();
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
        _store.pendingUsers.removeWhere((u) => u.uid == user.uid);
        _store.pendingUsers.add(updated);
        _store.notify();
        return (campId: b.camp.id, campName: b.camp.name, autoApproved: false);
      }
    }
    throw const FormatException('INVALID_CODE');
  }

  @override
  Future<Camp> importExcelCamp({
    required ParsedExcelCamp parsed,
    required AppUser adminUser,
  }) async {
    await _store.ensureLoaded();
    final camp = parsed.camp.copyWith(
      instructorIds: [adminUser.uid],
      managerIds: [adminUser.uid],
    );
    _store.bundles[camp.id] = CampBundle(
      camp: camp,
      participants: parsed.participants,
      groups: const [],
      liftEvents: parsed.liftEvents,
      cards: parsed.cards,
      alerts: const [],
    );
    await _store.persist();
    return camp;
  }

  @override
  Future<Camp> createManualCamp({
    required Camp camp,
    required DateTime inviteExpiresAt,
    required AppUser creator,
  }) async {
    await _store.ensureLoaded();
    final finalCamp = camp.copyWith(
      lifts: camp.lifts.isEmpty ? kPoianaDefaultLifts : camp.lifts,
      instructorIds: {...camp.instructorIds, creator.uid}.toList(),
      managerIds: {...camp.managerIds, creator.uid}.toList(),
    );
    _store.bundles[finalCamp.id] = CampBundle(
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
    await _store.persist();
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
    await _store.ensureLoaded();
    final newCode = FormValidators.normalizeCampInviteCode(updatedCamp.joinCode);
    if (newCode.isNotEmpty) {
      final err = FormValidators.validateCampInviteCode(
        newCode,
        l10n: AppLangX.fromCode(adminUser.preferredLanguage).l10n,
      );
      if (err != null) throw FormatException(err);
    }
    final b = _store.bundles[updatedCamp.id];
    if (b == null) return;
    _store.bundles[updatedCamp.id] = b.copyWith(
      camp: updatedCamp.copyWith(joinCode: newCode),
    );
    await _store.persist();
  }

  @override
  Future<void> deleteCamp({required String campId, String? joinCode}) async {
    await _store.ensureLoaded();
    _store.bundles.remove(campId);
    await _store.persist();
  }

  @override
  Future<void> resetDemoData() => _store.reset();
}
