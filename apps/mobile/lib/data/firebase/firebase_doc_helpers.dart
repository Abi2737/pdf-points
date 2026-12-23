import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/validation/form_validators.dart';
import '../../domain/models/camp_models.dart';

/// Normalizes Firestore Timestamp values to ISO-8601 strings before Freezed JSON parsing
/// so domain models stay 100% Firebase-free (NAS/Docker portable).
Map<String, dynamic> normalizeFirestoreDoc(
  String id,
  Map<String, dynamic> raw,
) {
  final out = <String, dynamic>{'id': id};
  raw.forEach((key, value) {
    if (value is Timestamp) {
      out[key] = value.toDate().toUtc().toIso8601String();
    } else if (value is Map<String, dynamic>) {
      out[key] = normalizeFirestoreMap(value);
    } else {
      out[key] = value;
    }
  });
  return out;
}

Map<String, dynamic> normalizeFirestoreMap(Map<String, dynamic> raw) {
  final out = <String, dynamic>{};
  raw.forEach((key, value) {
    if (value is Timestamp) {
      out[key] = value.toDate().toUtc().toIso8601String();
    } else if (value is Map<String, dynamic>) {
      out[key] = normalizeFirestoreMap(value);
    } else {
      out[key] = value;
    }
  });
  return out;
}

(String, String) splitDisplayName(String? displayName) {
  final cleaned = FormValidators.normalizeName(displayName ?? '');
  if (cleaned.isNotEmpty) {
    final parts = cleaned.split(RegExp(r'\s+'));
    if (parts.length == 1) {
      return (parts.first, '');
    }
    return (parts.first, parts.sublist(1).join(' '));
  }
  return ('', '');
}

/// Parses v2 `users/{uid}` docs including optional pending/rejected/deactivated fields.
AppUser parseUserDoc(
  String uid,
  Map<String, dynamic> raw, {
  User? fbUser,
}) {
  final data = normalizeFirestoreMap(raw);
  final rawRole = data['role']?.toString().toLowerCase();
  final role = rawRole == 'admin'
      ? UserRole.admin
      : (rawRole == 'camp_manager'
          ? UserRole.campManager
          : UserRole.instructor);

  final email = (data['email'] as String?)?.trim().isNotEmpty == true
      ? (data['email'] as String).trim()
      : (fbUser?.email ?? '');

  String firstName = (data['firstName'] as String?)?.trim() ?? '';
  String lastName = (data['lastName'] as String?)?.trim() ?? '';
  if (firstName.isEmpty && lastName.isEmpty) {
    final legacyName = (data['username'] as String?)?.trim();
    final (fn, ln) = splitDisplayName(
      (legacyName != null && legacyName.isNotEmpty)
          ? legacyName
          : fbUser?.displayName,
    );
    firstName = fn;
    lastName = ln;
  }

  final rawPhoto = (data['photoUrl'] as String?)?.trim() ??
      (data['image_url'] as String?)?.trim() ??
      fbUser?.photoURL;

  String? nonEmpty(String key) {
    final v = (data[key] as String?)?.trim();
    return (v != null && v.isNotEmpty) ? v : null;
  }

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
    blocked: data['blocked'] is bool ? data['blocked'] as bool : false,
    deactivated:
        data['deactivated'] is bool ? data['deactivated'] as bool : false,
    deactivatedAt: nonEmpty('deactivatedAt'),
    deactivatedByUid: nonEmpty('deactivatedByUid'),
    deactivatedByName: nonEmpty('deactivatedByName'),
    requestedCampId: nonEmpty('requestedCampId'),
    requestedCampName: nonEmpty('requestedCampName'),
    requestedJoinCode: nonEmpty('requestedJoinCode'),
    requestedAt: nonEmpty('requestedAt'),
    rejectedCampName: nonEmpty('rejectedCampName'),
    rejectedAt: nonEmpty('rejectedAt'),
  );
}
