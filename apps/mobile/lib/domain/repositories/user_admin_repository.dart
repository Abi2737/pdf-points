import '../models/camp_models.dart';

/// Backend-agnostic User Administration & Pending Verification Requests interface.
abstract class UserAdminRepository {
  /// Live stream of all unverified accounts that submitted a valid camp invite code
  /// (`active == false && requestedCampId != null`).
  Stream<List<AppUser>> watchPendingCampRequests();

  /// Approves a pending instructor request (`active: true`, clears `requested*`,
  /// and auto-enrolls them in `requestedCampId`).
  Future<void> approvePendingUser({
    required AppUser pendingUser,
    required AppUser actor,
  });

  /// Rejects a pending camp verification request while preserving the user's
  /// account and personal details (first name, last name, phone).
  Future<void> rejectPendingUser({
    required String uid,
    required String campName,
  });

  /// Admin-only: blocks a non-instructor/participant account (`blocked: true`),
  /// clears pending camp request fields, and releases its phone lookup entry.
  Future<void> blockPendingUser({
    required String uid,
    String? phone,
  });

  /// Admin-only: unblocks a blocked account (`blocked: false`, keeps `active: false`
  /// so the user returns to the unverified screen and can re-submit a camp invite code).
  Future<void> unblockUser({required String uid});

  /// Admin-only: deletes a user's Firestore profile (`users/{uid}`) and releases
  /// their `phoneLookup` entry.
  Future<void> deleteUserProfile({
    required String uid,
    String? phone,
  });

  /// Admin or Camp Manager: lists all users (pending, active, deactivated, blocked).
  Future<List<AppUser>> listAllUsers();

  /// Live map of `uid -> AppUser` for displaying real-time account status badges
  /// across camps, groups, and user management screens.
  Stream<Map<String, AppUser>> watchUserProfiles();

  /// Admin-only: activates/reactivates (`active: true, deactivated: false`) or
  /// deactivates (`active: false, deactivated: true`) an account.
  Future<void> setUserActiveStatus({
    required String uid,
    required bool active,
    AppUser? actor,
  });

  /// Admin-only: changes a user's global role (`admin`, `camp_manager`, `instructor`).
  Future<void> setUserRole({
    required String uid,
    required UserRole role,
  });
}
