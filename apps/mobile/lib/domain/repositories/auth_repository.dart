import 'dart:typed_data';

import '../models/camp_models.dart';

/// Backend-agnostic Authentication interface (Firebase now, NAS/Docker API later).
abstract class AuthRepository {
  Stream<AppUser?> watchCurrentUser();
  AppUser? get currentUser;

  Future<AppUser> signInWithEmail({
    required String email,
    required String password,
  });

  Future<AppUser> signInWithEmailOrPhone({
    required String identifier,
    required String password,
  });

  Future<AppUser?> signInWithGoogle();

  Future<AppUser> registerInstructor({
    required String firstName,
    required String lastName,
    required String phone,
    required String email,
    required String password,
  });

  Future<String?> updateProfilePhoto({required Uint8List bytes});

  Future<void> updateSelfProfile({
    required String firstName,
    required String lastName,
    String? phone,
  });

  Future<void> signOut();
}
