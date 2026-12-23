import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_points/core/providers/app_providers.dart';
import 'package:pdf_points/data/demo/demo_camp_repository.dart';
import 'package:pdf_points/data/demo/demo_store.dart';
import 'package:pdf_points/domain/models/camp_models.dart';

class _ErrorThenRecoverCampRepo extends LocalDemoCampRepository {
  int watchCampCalls = 0;
  bool failNextWatchCamp = false;

  _ErrorThenRecoverCampRepo(super.store);

  @override
  Stream<Camp?> watchCamp(String campId) {
    watchCampCalls++;
    if (failNextWatchCamp) {
      failNextWatchCamp = false;
      return Stream<Camp?>.error(
        Exception('[cloud_firestore/permission-denied] Simulated sign-out error'),
      );
    }
    return super.watchCamp(campId);
  }
}

void main() {
  group('camp_stream_providers auth lifecycle & error recovery', () {
    test(
      'does not subscribe to camp streams when signed out or pending, and recovers cleanly on account switch',
      () async {
        final store = LocalDemoStore();
        final campRepo = _ErrorThenRecoverCampRepo(store);
        final userCtrl = StreamController<AppUser?>.broadcast();
        addTearDown(userCtrl.close);

        final container = ProviderContainer(
          overrides: [
            firebaseReadyProvider.overrideWithValue(true),
            isDemoModeProvider.overrideWith((ref) => false),
            demoStoreProvider.overrideWithValue(store),
            campRepositoryProvider.overrideWithValue(campRepo),
            currentUserProvider.overrideWith((ref) => userCtrl.stream),
          ],
        );
        addTearDown(container.dispose);

        // 1. Signed-out state: must NEVER subscribe to Firestore watchCamp
        userCtrl.add(null);
        await Future<void>.delayed(const Duration(milliseconds: 20));
        final signedOutSub = container.listen(
          campCoreBundleByIdProvider('camp-adulti-2027'),
          (_, __) {},
        );
        addTearDown(signedOutSub.close);
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(campRepo.watchCampCalls, 0);
        expect(
          container.read(campCoreBundleByIdProvider('camp-adulti-2027')).valueOrNull,
          isNull,
        );

        // 2. Account 1 logs in, then simulates a permission-denied stream error on sign-out
        campRepo.failNextWatchCamp = true;
        userCtrl.add(
          const AppUser(
            uid: 'admin-1',
            role: UserRole.admin,
            firstName: 'Admin',
            lastName: 'One',
            email: 'admin@pdf.ro',
            active: true,
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 30));
        expect(campRepo.watchCampCalls, 1);
        expect(
          container.read(campCoreBundleByIdProvider('camp-adulti-2027')).hasError,
          isTrue,
        );

        // 3. Sign out -> clears error cleanly without re-subscribing
        userCtrl.add(null);
        await Future<void>.delayed(const Duration(milliseconds: 30));
        expect(campRepo.watchCampCalls, 1);
        expect(
          container.read(campCoreBundleByIdProvider('camp-adulti-2027')).hasError,
          isFalse,
        );

        // 4. Account 2 (a@a.com) logs in -> freshly re-subscribes and loads camp cleanly!
        userCtrl.add(
          const AppUser(
            uid: 'instr-a',
            role: UserRole.instructor,
            firstName: 'Instructor',
            lastName: 'A',
            email: 'a@a.com',
            active: true,
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(campRepo.watchCampCalls, 2);
        final recovered =
            container.read(campCoreBundleByIdProvider('camp-adulti-2027'));
        expect(recovered.hasError, isFalse);
        expect(recovered.valueOrNull?.camp.id, 'camp-adulti-2027');
      },
    );
  });
}
