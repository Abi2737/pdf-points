import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../domain/models/camp_models.dart';
import 'firebase_doc_helpers.dart';

/// Maps a Firebase Auth `User?` stream to a live Firestore `users/{uid}` [AppUser] stream,
/// cleanly handling admin deletions and concurrent registration writes.
extension UserDocStreamX on Stream<User?> {
  Stream<AppUser?> switchMapUser(
    FirebaseFirestore db,
    FirebaseAuth auth,
    void Function(AppUser?) onValue, {
    VoidCallback? onAccountDeleted,
    bool Function()? isRegistering,
  }) {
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
      bool hadExistingDoc = false;
      docSub = db.collection('users').doc(fbUser.uid).snapshots().listen(
        (snap) {
          if (snap.exists && snap.data() != null) {
            hadExistingDoc = true;
            final u = parseUserDoc(fbUser.uid, snap.data()!, fbUser: fbUser);
            onValue(u);
            ctrl.add(u);
          } else if (hadExistingDoc) {
            // Document existed during this session and was deleted by an Admin/Camp Manager:
            // sign out cleanly without recreating the doc.
            onValue(null);
            ctrl.add(null);
            onAccountDeleted?.call();
            unawaited(auth.signOut().catchError((_) {}));
          } else if (isRegistering?.call() == true) {
            // registerInstructor() is actively writing users/{uid} with full Name & Phone.
            return;
          } else {
            final (firstName, lastName) = splitDisplayName(fbUser.displayName);
            final u = AppUser(
              uid: fbUser.uid,
              role: UserRole.instructor,
              firstName: firstName,
              lastName: lastName,
              email: fbUser.email ?? '',
              photoUrl: fbUser.photoURL,
              active: false,
            );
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
        },
        onError: (Object err) {
          debugPrint('users/${fbUser.uid} snapshot error: $err');
        },
      );
    }, onError: ctrl.addError);

    ctrl.onCancel = () async {
      await docSub?.cancel();
      await authSub.cancel();
      await ctrl.close();
    };
    return ctrl.stream;
  }
}
