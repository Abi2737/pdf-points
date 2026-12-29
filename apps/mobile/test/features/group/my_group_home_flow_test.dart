import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_points/core/providers/app_providers.dart';
import 'package:pdf_points/core/providers/map_style_providers.dart';
import 'package:pdf_points/core/providers/tracking_controller.dart';
import 'package:pdf_points/data/demo/demo_seed_data.dart';
import 'package:pdf_points/data/demo/demo_store.dart';
import 'package:pdf_points/domain/logic/camp_logic.dart';
import 'package:pdf_points/domain/models/camp_models.dart';
import 'package:pdf_points/domain/repositories/camp_repository.dart';

import '../../helpers/test_app_helpers.dart';

List<String> _liveSkiDays() {
  final today = DateTime.now();
  return [
    for (var i = 0; i < 4; i++)
      CampLogic.formatIsoDate(today.add(Duration(days: i))),
  ];
}

List<String> _futureSkiDays() {
  final start = DateTime.now().add(const Duration(days: 20));
  return [
    for (var i = 0; i < 4; i++)
      CampLogic.formatIsoDate(start.add(Duration(days: i))),
  ];
}

Future<void> _clearActiveCamp(WidgetTester tester) async {
  final ctx = tester.element(find.byType(Scaffold).first);
  ProviderScope.containerOf(ctx).read(activeCampIdProvider.notifier).state =
      null;
  await tester.pumpAndSettle();
}

void main() {
  final admin = kDemoInstructorUser.copyWith(role: UserRole.admin);

  testWidgets(
    'My Group with 1 LIVE camp & no group: 2-step create-group modal preselects LIVE camp, auto-enrolls Admin, and opens GroupScreen',
    (tester) async {
      configureTestViewport(tester);
      final store = LocalDemoStore();
      await store.ensureLoaded();

      final liveCamp = Camp(
        id: 'camp-live-1',
        campCode: 'LIVE1',
        name: 'Poiana Live',
        campType: CampType.adultSki,
        joinCode: 'live1',
        skiDays: _liveSkiDays(),
        instructorIds: const ['other-instr'],
        managerIds: const ['other-mgr'],
      );
      store.bundles
        ..clear()
        ..['camp-live-1'] = CampBundle(
          camp: liveCamp,
          participants: const [],
          groups: const [],
          liftEvents: const [],
          cards: const [],
          alerts: const [],
        );

      await pumpPdfPointsApp(
        tester,
        overrides: [
          firebaseReadyProvider.overrideWithValue(false),
          isDemoModeProvider.overrideWith((ref) => true),
          currentUserProvider.overrideWith((ref) => Stream.value(admin)),
          demoStoreProvider.overrideWithValue(store),
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          mapTileProviderProvider.overrideWithValue(TransparentTileProvider()),
          vectorMapEnabledProvider.overrideWithValue(false),
          forceSimulatedGpsProvider.overrideWithValue(true),
        ],
      );

      await _clearActiveCamp(tester);

      // GroupTabRoot shows the new Create My Group prompt
      expect(find.byKey(const Key('my_group_create_prompt')), findsOneWidget);
      expect(find.text('Nu ai încă o grupă'), findsOneWidget);

      // Tap "Creează grupa mea" -> Step 1 opens with Poiana Live preselected
      await tester.tap(find.text('Creează grupa mea'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('create_group_camp_option_camp-live-1')),
        findsOneWidget,
      );

      // Tap Continue -> Step 2 (name + photo)
      await tester.tap(find.byKey(const Key('create_group_continue_btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('create_group_name_field')), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('create_group_name_field')),
        'SB Avansați',
      );
      await tester.pump();

      // Confirm -> creates group, auto-enrolls Admin, and activates Poiana Live!
      await tester.tap(find.byKey(const Key('confirm_create_group_btn')));
      await tester.pumpAndSettle();

      final updated = store.bundles['camp-live-1']!;
      expect(updated.groups.length, 1);
      expect(updated.groups.first.name, 'SB Avansați');
      expect(updated.camp.instructorIds, contains(admin.uid));
      expect(
        updated.participants
            .any((p) => p.isInstructor && p.linkedUserId == admin.uid),
        isTrue,
      );
      expect(find.textContaining('SB Avansați'), findsWidgets);
    },
  );

  testWidgets(
    'My Group with 1 LIVE camp where user already has a group auto-opens that group directly',
    (tester) async {
      configureTestViewport(tester);
      final store = LocalDemoStore();
      await store.ensureLoaded();
      const nowIso = '2026-12-29T08:00:00Z';

      store.bundles
        ..clear()
        ..['camp-live-own'] = CampBundle(
          camp: Camp(
            id: 'camp-live-own',
            campCode: 'LOWN',
            name: 'Tabăra Live',
            campType: CampType.adultSki,
            joinCode: 'lown',
            skiDays: _liveSkiDays(),
            instructorIds: [admin.uid],
          ),
          participants: const [],
          groups: [
            SkiGroup(
              id: 'grp-own',
              name: 'Grupa Auto',
              instructorUid: admin.uid,
              instructorName: admin.fullName,
              createdAt: nowIso,
            ),
          ],
          liftEvents: const [],
          cards: const [],
          alerts: const [],
        );

      await pumpPdfPointsApp(
        tester,
        overrides: [
          firebaseReadyProvider.overrideWithValue(false),
          isDemoModeProvider.overrideWith((ref) => true),
          currentUserProvider.overrideWith((ref) => Stream.value(admin)),
          demoStoreProvider.overrideWithValue(store),
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          mapTileProviderProvider.overrideWithValue(TransparentTileProvider()),
          vectorMapEnabledProvider.overrideWithValue(false),
          forceSimulatedGpsProvider.overrideWithValue(true),
        ],
      );

      await _clearActiveCamp(tester);
      // GroupTabRoot automatically re-activates camp-live-own and shows Grupa Auto!
      expect(find.textContaining('Grupa Auto'), findsWidgets);
      expect(find.byKey(const Key('my_group_create_prompt')), findsNothing);
    },
  );

  testWidgets(
    'My Group with 2 LIVE camps where user has groups shows MyGroupLivePicker',
    (tester) async {
      configureTestViewport(tester);
      final store = LocalDemoStore();
      await store.ensureLoaded();
      final days = _liveSkiDays();
      const nowIso = '2026-12-29T08:00:00Z';

      store.bundles
        ..clear()
        ..['live-a'] = CampBundle(
          camp: Camp(
            id: 'live-a',
            campCode: 'LA',
            name: 'Tabăra A',
            campType: CampType.adultSki,
            joinCode: 'livea',
            skiDays: days,
            instructorIds: [admin.uid],
          ),
          participants: const [],
          groups: [
            SkiGroup(
              id: 'grp-a',
              name: 'Grupa Alfa',
              instructorUid: admin.uid,
              instructorName: admin.fullName,
              createdAt: nowIso,
            ),
          ],
          liftEvents: const [],
          cards: const [],
          alerts: const [],
        )
        ..['live-b'] = CampBundle(
          camp: Camp(
            id: 'live-b',
            campCode: 'LB',
            name: 'Tabăra B',
            campType: CampType.kids,
            joinCode: 'liveb',
            skiDays: days,
            instructorIds: [admin.uid],
          ),
          participants: const [],
          groups: [
            SkiGroup(
              id: 'grp-b',
              name: 'Grupa Beta',
              instructorUid: admin.uid,
              instructorName: admin.fullName,
              createdAt: nowIso,
            ),
          ],
          liftEvents: const [],
          cards: const [],
          alerts: const [],
        );

      await pumpPdfPointsApp(
        tester,
        overrides: [
          firebaseReadyProvider.overrideWithValue(false),
          isDemoModeProvider.overrideWith((ref) => true),
          currentUserProvider.overrideWith((ref) => Stream.value(admin)),
          demoStoreProvider.overrideWithValue(store),
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          mapTileProviderProvider.overrideWithValue(TransparentTileProvider()),
          vectorMapEnabledProvider.overrideWithValue(false),
          forceSimulatedGpsProvider.overrideWithValue(true),
        ],
      );

      await _clearActiveCamp(tester);

      expect(find.byKey(const Key('pick_live_group_live-a')), findsOneWidget);
      expect(find.byKey(const Key('pick_live_group_live-b')), findsOneWidget);

      await tester.tap(find.byKey(const Key('pick_live_group_live-b')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Grupa Beta'), findsWidgets);
    },
  );

  testWidgets(
    'My Group with only upcoming camps shows No live camp message + next camp info',
    (tester) async {
      configureTestViewport(tester);
      final store = LocalDemoStore();
      await store.ensureLoaded();

      store.bundles
        ..clear()
        ..['future-1'] = CampBundle(
          camp: Camp(
            id: 'future-1',
            campCode: 'FEB27',
            name: 'Tabăra Februarie',
            campType: CampType.adultSki,
            joinCode: 'feb2027',
            skiDays: _futureSkiDays(),
            instructorIds: [admin.uid],
          ),
          participants: const [],
          groups: const [],
          liftEvents: const [],
          cards: const [],
          alerts: const [],
        );

      await pumpPdfPointsApp(
        tester,
        overrides: [
          firebaseReadyProvider.overrideWithValue(false),
          isDemoModeProvider.overrideWith((ref) => true),
          currentUserProvider.overrideWith((ref) => Stream.value(admin)),
          demoStoreProvider.overrideWithValue(store),
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          mapTileProviderProvider.overrideWithValue(TransparentTileProvider()),
          vectorMapEnabledProvider.overrideWithValue(false),
          forceSimulatedGpsProvider.overrideWithValue(true),
        ],
      );

      await tester.tap(find.text('Grupa Mea'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('my_group_no_live_camp')), findsOneWidget);
      expect(find.text('Nicio tabără în curs'), findsOneWidget);
      expect(find.textContaining('Tabăra Februarie'), findsOneWidget);
    },
  );
}
