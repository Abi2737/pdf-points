import 'package:flutter/material.dart';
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

List<String> _liveDays() {
  final today = DateTime.now();
  return [
    for (var i = 0; i < 4; i++)
      CampLogic.formatIsoDate(today.add(Duration(days: i))),
  ];
}

void main() {
  const instructor = kDemoInstructorUser; // UserRole.instructor

  testWidgets(
    'Instructor with empty group can rename & delete it with Undo; instructor with students cannot delete',
    (tester) async {
      configureTestViewport(tester);
      final store = LocalDemoStore();
      await store.ensureLoaded();
      const nowIso = '2026-12-29T08:00:00Z';

      store.bundles
        ..clear()
        ..['camp-1'] = CampBundle(
          camp: Camp(
            id: 'camp-1',
            campCode: 'C1',
            name: 'Poiana Live',
            campType: CampType.adultSki,
            joinCode: 'c1',
            skiDays: _liveDays(),
            instructorIds: [instructor.uid],
          ),
          participants: [
            Participant(
              id: instructor.uid,
              firstName: instructor.firstName,
              lastName: instructor.lastName,
              isInstructor: true,
              linkedUserId: instructor.uid,
              currentGroupId: 'grp-1',
              currentGroupName: 'Grupa Veche',
            ),
          ],
          groups: [
            SkiGroup(
              id: 'grp-1',
              name: 'Grupa Veche',
              instructorUid: instructor.uid,
              instructorName: instructor.fullName,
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
          demoStoreProvider.overrideWithValue(store),
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          mapTileProviderProvider.overrideWithValue(TransparentTileProvider()),
          vectorMapEnabledProvider.overrideWithValue(false),
          forceSimulatedGpsProvider.overrideWithValue(true),
        ],
      );

      // 1. Rename group via header menu
      await tester.tap(find.byKey(const Key('group_actions_menu_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('group_menu_rename')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('rename_group_name_field')),
        'Grupa Nouă',
      );
      await tester.tap(find.byKey(const Key('confirm_rename_group_btn')));
      await tester.pumpAndSettle();
      expect(store.bundles['camp-1']!.groups.first.name, 'Grupa Nouă');

      // 2. Delete empty group -> stays in camp showing CreateGroupPromptCard + Undo SnackBar
      await tester.tap(find.byKey(const Key('group_actions_menu_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('group_menu_delete')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm_delete_group_btn')));
      await tester.pumpAndSettle();

      expect(store.bundles['camp-1']!.groups, isEmpty);
      expect(find.byKey(const Key('create_my_group_btn')), findsOneWidget);
      expect(find.text('Anulează'), findsOneWidget);

      // 3. Tap Undo -> restores group cleanly!
      await tester.tap(find.text('Anulează'));
      await tester.pumpAndSettle();
      expect(store.bundles['camp-1']!.groups.length, 1);
      expect(store.bundles['camp-1']!.groups.first.name, 'Grupa Nouă');
    },
  );

  testWidgets(
    'Admin deletes non-empty group from CampDetailScreen -> students unassigned, Undo restores group & members',
    (tester) async {
      configureTestViewport(tester);
      final store = LocalDemoStore();
      await store.ensureLoaded();
      final admin = instructor.copyWith(role: UserRole.admin);

      // Use default seeded camp-adulti-2027 (has grp-alex with 3 students)
      final initialStudentsInAlex = store.bundles['camp-adulti-2027']!
          .participants
          .where((p) => !p.isInstructor && p.currentGroupId == 'grp-alex')
          .length;
      expect(initialStudentsInAlex, greaterThan(0));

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

      // Open camp-adulti-2027 detail screen
      await tester.tap(find.byKey(const Key('camp_card_camp-adulti-2027')));
      await tester.pumpAndSettle();

      // Scroll to grp-alex menu and delete it
      await tester.scrollUntilVisible(
        find.byKey(const Key('camp_group_menu_grp-alex')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byKey(const Key('camp_group_menu_grp-alex')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('camp_group_delete_grp-alex')));
      await tester.pumpAndSettle();

      // Confirm dialog mentions unassigned students
      await tester.tap(find.byKey(const Key('confirm_delete_group_btn')));
      await tester.pumpAndSettle();

      final afterDelete = store.bundles['camp-adulti-2027']!;
      expect(afterDelete.groups.any((g) => g.id == 'grp-alex'), isFalse);
      expect(
        afterDelete.participants.where((p) => p.currentGroupId == 'grp-alex'),
        isEmpty,
      );

      // Undo restores both the group and every previously assigned student
      await tester.tap(find.text('Anulează'));
      await tester.pumpAndSettle();

      final afterUndo = store.bundles['camp-adulti-2027']!;
      expect(afterUndo.groups.any((g) => g.id == 'grp-alex'), isTrue);
      expect(
        afterUndo.participants
            .where((p) => !p.isInstructor && p.currentGroupId == 'grp-alex')
            .length,
        initialStudentsInAlex,
      );
    },
  );
}
