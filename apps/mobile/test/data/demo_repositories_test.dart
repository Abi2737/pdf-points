import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_points/core/constants/poiana_constants.dart';
import 'package:pdf_points/data/demo/demo_camp_repository.dart';
import 'package:pdf_points/data/demo/demo_group_lift_repository.dart';
import 'package:pdf_points/data/demo/demo_seed_data.dart';
import 'package:pdf_points/data/demo/demo_store.dart';
import 'package:pdf_points/data/demo/demo_tracking_alert_repository.dart';
import 'package:pdf_points/data/demo/demo_user_admin_repository.dart';
import 'package:pdf_points/domain/models/camp_models.dart';
import 'package:pdf_points/domain/models/lift_models.dart';
import 'package:pdf_points/domain/models/tracking_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late LocalDemoStore store;
  late LocalDemoCampRepository campRepo;
  late LocalDemoUserAdminRepository userAdminRepo;
  late LocalDemoGroupLiftRepository groupLiftRepo;
  late LocalDemoTrackingAlertRepository trackingAlertRepo;

  const adminActor = AppUser(
    uid: 'admin-1',
    role: UserRole.admin,
    firstName: 'Andrei',
    lastName: 'Admin',
    email: 'admin@pdf-camps.ro',
  );

  const applicantUser = AppUser(
    uid: 'instr-new',
    role: UserRole.instructor,
    firstName: 'Vlad',
    lastName: 'Popa',
    email: 'vlad@pdf-camps.ro',
    phone: '0744999000',
    active: false,
  );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    store = LocalDemoStore();
    campRepo = LocalDemoCampRepository(store);
    userAdminRepo = LocalDemoUserAdminRepository(store);
    groupLiftRepo = LocalDemoGroupLiftRepository(store);
    trackingAlertRepo = LocalDemoTrackingAlertRepository(store);
  });

  group('LocalDemoCampRepository', () {
    test('watches enrolled camps and joins camp by case-insensitive code', () async {
      final camps = await campRepo.watchEnrolledCamps(kDemoInstructorUser.uid).first;
      expect(camps.map((c) => c.id), containsAll([
        'camp-adulti-2027',
        'camp-copii-2027',
        'camp-tura-2027',
      ]));

      final found = await campRepo.joinCampByCode(
        joinCode: '  PDFIARNA  ',
        user: kDemoInstructorUser,
      );
      expect(found, isNotNull);
      expect(found!.id, 'camp-adulti-2027');

      final missing = await campRepo.joinCampByCode(
        joinCode: 'unknown-code',
        user: kDemoInstructorUser,
      );
      expect(missing, isNull);
    });

    test('submitCampVerificationRequest handles manual approval vs direct auto-approve', () async {
      // Manual approval path (allowDirectInstructorJoin == false by default)
      final manual = await campRepo.submitCampVerificationRequest(
        joinCode: 'pdfiarna',
        user: applicantUser,
        firstName: '  Vlad   Ion ',
        lastName: '  Popa-Ionescu  ',
        phone: '0744111222',
      );
      expect(manual.campId, 'camp-adulti-2027');
      expect(manual.autoApproved, isFalse);
      expect(store.pendingUsers, hasLength(1));
      expect(store.pendingUsers.first.firstName, 'Vlad Ion');
      expect(store.pendingUsers.first.lastName, 'Popa-Ionescu');
      expect(store.pendingUsers.first.phone, '0744111222');
      expect(store.pendingUsers.first.requestedCampId, 'camp-adulti-2027');

      // Enable allowDirectInstructorJoin on camp-copii-2027
      final kidsCamp = store.bundles['camp-copii-2027']!.camp;
      await campRepo.updateCamp(
        updatedCamp: kidsCamp.copyWith(allowDirectInstructorJoin: true),
        adminUser: adminActor,
      );

      final autoRes = await campRepo.submitCampVerificationRequest(
        joinCode: 'pdfcopii',
        user: applicantUser,
      );
      expect(autoRes.campId, 'camp-copii-2027');
      expect(autoRes.autoApproved, isTrue);
      expect(store.pendingUsers, isEmpty);
      expect(
        store.bundles['camp-copii-2027']!.camp.instructorIds,
        contains(applicantUser.uid),
      );
      expect(
        store.bundles['camp-copii-2027']!.participants
            .any((p) => p.id == applicantUser.uid && p.isInstructor),
        isTrue,
      );
    });

    test('submitCampVerificationRequest throws expected error codes for blocked/deactivated/expired/invalid', () async {
      await expectLater(
        campRepo.submitCampVerificationRequest(
          joinCode: 'pdfiarna',
          user: applicantUser.copyWith(blocked: true),
        ),
        throwsA(
          isA<FormatException>()
              .having((e) => e.message, 'message', 'ACCOUNT_BLOCKED'),
        ),
      );

      await expectLater(
        campRepo.submitCampVerificationRequest(
          joinCode: 'pdfiarna',
          user: applicantUser.copyWith(deactivated: true),
        ),
        throwsA(
          isA<FormatException>()
              .having((e) => e.message, 'message', 'ACCOUNT_DEACTIVATED'),
        ),
      );

      await expectLater(
        campRepo.submitCampVerificationRequest(
          joinCode: 'expired',
          user: applicantUser,
        ),
        throwsA(
          isA<FormatException>()
              .having((e) => e.message, 'message', 'EXPIRED_CODE'),
        ),
      );

      await expectLater(
        campRepo.submitCampVerificationRequest(
          joinCode: 'does-not-exist',
          user: applicantUser,
        ),
        throwsA(
          isA<FormatException>()
              .having((e) => e.message, 'message', 'INVALID_CODE'),
        ),
      );
    });

    test('createManualCamp, updateCamp, deleteCamp, and resetDemoData work cleanly', () async {
      const manualCamp = Camp(
        id: 'camp-manual-1',
        name: 'Weekend Poiana',
        campCode: 'weekend-poiana',
        joinCode: 'weekend27',
        campType: CampType.adultSki,
        skiDays: ['2027-02-01', '2027-02-02'],
      );
      final created = await campRepo.createManualCamp(
        camp: manualCamp,
        inviteExpiresAt: DateTime.utc(2027, 2, 10),
        creator: adminActor,
      );
      expect(created.lifts, isNotEmpty);
      expect(created.instructorIds, contains(adminActor.uid));
      expect(created.managerIds, contains(adminActor.uid));
      expect(store.bundles['camp-manual-1']!.participants, hasLength(1));

      await campRepo.updateCamp(
        updatedCamp: created.copyWith(
          name: 'Weekend Poiana Updated',
          joinCode: '  NEWCODE-27  ',
        ),
        adminUser: adminActor,
      );
      expect(
        store.bundles['camp-manual-1']!.camp.name,
        'Weekend Poiana Updated',
      );
      expect(store.bundles['camp-manual-1']!.camp.joinCode, 'newcode-27');

      // Invalid short joinCode throws FormatException
      await expectLater(
        campRepo.updateCamp(
          updatedCamp: created.copyWith(joinCode: 'ab'),
          adminUser: adminActor,
        ),
        throwsFormatException,
      );

      await campRepo.deleteCamp(campId: 'camp-manual-1');
      expect(store.bundles.containsKey('camp-manual-1'), isFalse);

      await groupLiftRepo.updateLiftDefaultPoints(
        campId: 'camp-adulti-2027',
        liftId: 'postavaru-express-c',
        newPoints: 9,
        actorUid: adminActor.uid,
        actorName: adminActor.fullName,
      );
      expect(store.globalLiftPoints, isNotEmpty);

      await campRepo.resetDemoData();
      expect(store.globalLiftPoints, isEmpty);
      expect(store.bundles.keys, containsAll(['camp-adulti-2027', 'camp-copii-2027']));
    });
  });

  group('LocalDemoUserAdminRepository', () {
    test('watches pending requests and approves user into camp & participants', () async {
      await campRepo.submitCampVerificationRequest(
        joinCode: 'pdfiarna',
        user: applicantUser,
      );

      final pending = await userAdminRepo.watchPendingCampRequests().first;
      expect(pending, hasLength(1));
      expect(pending.first.uid, applicantUser.uid);

      await userAdminRepo.approvePendingUser(
        pendingUser: pending.first,
        actor: adminActor,
      );

      final afterApprove = await userAdminRepo.watchPendingCampRequests().first;
      expect(afterApprove, isEmpty);
      expect(
        store.bundles['camp-adulti-2027']!.camp.instructorIds,
        contains(applicantUser.uid),
      );
      expect(
        store.bundles['camp-adulti-2027']!.participants
            .any((p) => p.id == applicantUser.uid && p.isInstructor),
        isTrue,
      );
    });

    test('rejectPendingUser preserves profile details and records rejectedCampName', () async {
      await campRepo.submitCampVerificationRequest(
        joinCode: 'pdfiarna',
        user: applicantUser,
      );

      await userAdminRepo.rejectPendingUser(
        uid: applicantUser.uid,
        campName: 'Schi Adulți 1 — Poiana Brașov',
      );

      final pending = await userAdminRepo.watchPendingCampRequests().first;
      expect(pending, isEmpty);

      final stored = store.pendingUsers.firstWhere((u) => u.uid == applicantUser.uid);
      expect(stored.firstName, 'Vlad');
      expect(stored.email, applicantUser.email);
      expect(stored.requestedCampId, isNull);
      expect(stored.rejectedCampName, 'Schi Adulți 1 — Poiana Brașov');
      expect(stored.rejectedAt, isNotNull);
    });

    test('blockPendingUser, unblockUser, setUserActiveStatus, setUserRole, and deleteUserProfile', () async {
      await campRepo.submitCampVerificationRequest(
        joinCode: 'pdfiarna',
        user: applicantUser,
      );

      // Block
      await userAdminRepo.blockPendingUser(uid: applicantUser.uid);
      var profiles = await userAdminRepo.watchUserProfiles().first;
      expect(profiles[applicantUser.uid]!.blocked, isTrue);
      expect(profiles[applicantUser.uid]!.active, isFalse);
      expect(profiles[applicantUser.uid]!.requestedCampId, isNull);

      // Unblock
      await userAdminRepo.unblockUser(uid: applicantUser.uid);
      profiles = await userAdminRepo.watchUserProfiles().first;
      expect(profiles[applicantUser.uid]!.blocked, isFalse);
      expect(profiles[applicantUser.uid]!.active, isFalse);

      // Activate then deactivate with actor audit metadata
      await userAdminRepo.setUserActiveStatus(
        uid: applicantUser.uid,
        active: true,
        actor: adminActor,
      );
      profiles = await userAdminRepo.watchUserProfiles().first;
      expect(profiles[applicantUser.uid]!.active, isTrue);
      expect(profiles[applicantUser.uid]!.deactivated, isFalse);

      await userAdminRepo.setUserActiveStatus(
        uid: applicantUser.uid,
        active: false,
        actor: adminActor,
      );
      profiles = await userAdminRepo.watchUserProfiles().first;
      expect(profiles[applicantUser.uid]!.active, isFalse);
      expect(profiles[applicantUser.uid]!.deactivated, isTrue);
      expect(profiles[applicantUser.uid]!.deactivatedByUid, adminActor.uid);
      expect(profiles[applicantUser.uid]!.deactivatedByName, adminActor.fullName);

      // Change role
      await userAdminRepo.setUserRole(
        uid: applicantUser.uid,
        role: UserRole.admin,
      );
      final allUsers = await userAdminRepo.listAllUsers();
      expect(
        allUsers.firstWhere((u) => u.uid == applicantUser.uid).role,
        UserRole.admin,
      );

      // Delete user profile
      await userAdminRepo.deleteUserProfile(uid: applicantUser.uid);
      profiles = await userAdminRepo.watchUserProfiles().first;
      expect(profiles.containsKey(applicantUser.uid), isFalse);
    });
  });

  group('LocalDemoGroupLiftRepository', () {
    test('createSkiGroup, updateGroupPhoto, assignParticipantToGroup transfer notices, and acknowledge', () async {
      final newGroup = await groupLiftRepo.createSkiGroup(
        campId: 'camp-adulti-2027',
        name: '  Avansați  ',
        instructorUid: 'instr-alex',
        instructorName: 'Alex Munteanu',
        photoBytes: Uint8List.fromList([1, 2, 3, 4]),
      );
      expect(newGroup.name, 'Avansați');
      expect(newGroup.photoUrl, startsWith('data:image/jpeg;base64,'));

      final updatedPhoto = await groupLiftRepo.updateGroupPhoto(
        campId: 'camp-adulti-2027',
        groupId: newGroup.id,
        photoBytes: Uint8List.fromList([9, 8, 7]),
      );
      expect(updatedPhoto, startsWith('data:image/jpeg;base64,'));

      final noticesBefore =
          (await groupLiftRepo.watchTransferNotices('camp-adulti-2027').first).length;

      // Move p-a3 from grp-elena -> grp-alex -> creates GroupTransferNotice
      await groupLiftRepo.assignParticipantToGroup(
        campId: 'camp-adulti-2027',
        participantId: 'p-a3',
        groupId: 'grp-alex',
        groupName: 'Alex',
        actorUid: 'instr-alex',
        actorName: 'Alex Munteanu',
        phone: '0722000111',
      );

      final noticesAfter =
          await groupLiftRepo.watchTransferNotices('camp-adulti-2027').first;
      expect(noticesAfter.length, noticesBefore + 1);
      final latestNotice = noticesAfter.first;
      expect(latestNotice.participantId, 'p-a3');
      expect(latestNotice.fromGroupId, 'grp-elena');
      expect(latestNotice.fromInstructorUid, 'instr-elena');
      expect(latestNotice.toGroupId, 'grp-alex');
      expect(latestNotice.acknowledged, isFalse);

      // Acknowledge notice
      await groupLiftRepo.acknowledgeTransferNotice(
        campId: 'camp-adulti-2027',
        noticeId: latestNotice.id,
      );
      final afterAck =
          await groupLiftRepo.watchTransferNotices('camp-adulti-2027').first;
      final acked = afterAck.firstWhere((n) => n.id == latestNotice.id);
      expect(acked.acknowledged, isTrue);
      expect(acked.acknowledgedAt, isNotNull);

      // Remove participant from group clears currentGroupId/Name
      await groupLiftRepo.removeParticipantFromGroup(
        campId: 'camp-adulti-2027',
        participantId: 'p-a3',
        actorUid: 'instr-alex',
        actorName: 'Alex Munteanu',
      );
      final participants =
          await groupLiftRepo.watchParticipants('camp-adulti-2027').first;
      final removed = participants.firstWhere((p) => p.id == 'p-a3');
      expect(removed.currentGroupId, isNull);
      expect(removed.currentGroupName, isNull);
      expect(removed.phone, '0722000111');
    });

    test('addParticipantByInstructor and updateParticipantDetails persist cleanly', () async {
      final added = await groupLiftRepo.addParticipantByInstructor(
        campId: 'camp-adulti-2027',
        firstName: '  Mihai ',
        lastName: ' Enescu ',
        phone: '0711222333',
        comment: 'Începător',
        groupId: 'grp-alex',
        groupName: 'Alex',
        actorUid: 'instr-alex',
        actorName: 'Alex Munteanu',
      );
      expect(added.firstName, 'Mihai');
      expect(added.lastName, 'Enescu');
      expect(added.addedByInstructor, isTrue);
      expect(added.createdByUid, 'instr-alex');
      expect(added.sortOrder, 5);

      await groupLiftRepo.updateParticipantDetails(
        campId: 'camp-adulti-2027',
        participantId: added.id,
        phone: '0799888777',
        comment: '   ',
      );
      final participants =
          await groupLiftRepo.watchParticipants('camp-adulti-2027').first;
      final updated = participants.firstWhere((p) => p.id == added.id);
      expect(updated.phone, '0799888777');
      expect(updated.comment, isNull);
    });

    test('addLiftEvents, softDeleteLiftEvent, and global updateLiftDefaultPoints across camps', () async {
      const ev = LiftEvent(
        id: 'ev-new-1',
        day: '2027-01-15',
        timestamp: '2027-01-15T10:15:00Z',
        personId: 'p-a1',
        recordedByUid: 'instr-alex',
        liftId: 'ruia-j',
        liftName: 'Ruia (J)',
        liftType: LiftType.chairlift,
        locationName: kPoianaBrasovLocation,
        points: 4,
        createdAt: '2027-01-15T10:15:00Z',
      );

      await groupLiftRepo.addLiftEvents(
        campId: 'camp-adulti-2027',
        events: [ev],
        actorName: 'Alex Munteanu',
      );
      var events = await groupLiftRepo.watchLiftEvents('camp-adulti-2027').first;
      expect(events.first.id, 'ev-new-1');
      expect(events.first.deleted, isFalse);

      await groupLiftRepo.softDeleteLiftEvent(
        campId: 'camp-adulti-2027',
        eventId: 'ev-new-1',
        actorUid: 'instr-alex',
        actorName: 'Alex Munteanu',
      );
      events = await groupLiftRepo.watchLiftEvents('camp-adulti-2027').first;
      final softDeleted = events.firstWhere((e) => e.id == 'ev-new-1');
      expect(softDeleted.deleted, isTrue);
      expect(softDeleted.updatedAt, isNotNull);

      // Batch softDeleteLiftEvents (Undo) marks multiple events deleted atomically
      const evBatch1 = LiftEvent(
        id: 'ev-batch-1',
        day: '2027-01-15',
        timestamp: '2027-01-15T10:30:00Z',
        personId: 'p-a1',
        recordedByUid: 'instr-alex',
        liftId: 'ruia-j',
        liftName: 'Ruia (J)',
        liftType: LiftType.chairlift,
        locationName: kPoianaBrasovLocation,
        points: 4,
        createdAt: '2027-01-15T10:30:00Z',
      );
      const evBatch2 = LiftEvent(
        id: 'ev-batch-2',
        day: '2027-01-15',
        timestamp: '2027-01-15T10:30:00Z',
        personId: 'p-a2',
        recordedByUid: 'instr-alex',
        liftId: 'ruia-j',
        liftName: 'Ruia (J)',
        liftType: LiftType.chairlift,
        locationName: kPoianaBrasovLocation,
        points: 4,
        createdAt: '2027-01-15T10:30:00Z',
      );
      await groupLiftRepo.addLiftEvents(
        campId: 'camp-adulti-2027',
        events: [evBatch1, evBatch2],
        actorName: 'Alex Munteanu',
      );
      await groupLiftRepo.softDeleteLiftEvents(
        campId: 'camp-adulti-2027',
        eventIds: ['ev-batch-1', 'ev-batch-2'],
        actorUid: 'instr-alex',
        actorName: 'Alex Munteanu',
      );
      events = await groupLiftRepo.watchLiftEvents('camp-adulti-2027').first;
      expect(events.firstWhere((e) => e.id == 'ev-batch-1').deleted, isTrue);
      expect(events.firstWhere((e) => e.id == 'ev-batch-2').deleted, isTrue);

      // Update lift default points -> updates global map AND every camp bundle
      final todayIso = DateTime.now().toUtc().toIso8601String().substring(0, 10);
      await groupLiftRepo.updateLiftDefaultPoints(
        campId: 'camp-adulti-2027',
        liftId: 'postavaru-express-c',
        newPoints: 8,
        actorUid: 'instr-alex',
        actorName: 'Alex Munteanu',
      );

      final globals = await groupLiftRepo.watchGlobalLiftPoints().first;
      expect(globals['postavaru-express-c']?.points, 8);
      expect(globals['postavaru-express-c']?.verifiedDay, todayIso);
      expect(globals['postavaru-express-c']?.verifiedByName, 'Alex Munteanu');

      for (final campId in ['camp-adulti-2027', 'camp-copii-2027', 'camp-tura-2027']) {
        final lift = store.bundles[campId]!.camp.lifts
            .firstWhere((l) => l.id == 'postavaru-express-c');
        expect(lift.defaultPoints, 8);
        expect(lift.verifiedDay, todayIso);
        expect(lift.verifiedByName, 'Alex Munteanu');
      }

      // Retroactive update updates today's non-deleted points-mode lift events for that lift
      final updatedCount = await groupLiftRepo.updateLiftDefaultPoints(
        campId: 'camp-adulti-2027',
        liftId: 'postavaru-express-c',
        newPoints: 7,
        actorUid: 'instr-alex',
        actorName: 'Alex Munteanu',
        updateTodaysCampEvents: true,
        dayIso: '2027-01-14',
      );
      expect(updatedCount, 3);
      final retroEvents =
          await groupLiftRepo.watchLiftEvents('camp-adulti-2027').first;
      for (final e in retroEvents.where(
        (e) =>
            !e.deleted &&
            e.day == '2027-01-14' &&
            e.liftId == 'postavaru-express-c',
      )) {
        expect(e.points, 7);
      }
    });
  });

  group('LocalDemoTrackingAlertRepository', () {
    test('addAlert, resolveAlert, upsertLiveLocation, and saveGpxTrack update shared store', () async {
      const alert = CampAlert(
        id: 'al-new-1',
        type: AlertType.lostParticipant,
        createdByUid: 'instr-alex',
        createdByName: 'Alex Munteanu',
        participantId: 'p-a1',
        participantName: 'Andrei Popescu',
        message: 'S-a oprit la Lupului',
        lat: 45.575,
        lng: 25.568,
        createdAt: '2027-01-14T11:30:00Z',
      );
      await trackingAlertRepo.addAlert(campId: 'camp-adulti-2027', alert: alert);

      var alerts = await trackingAlertRepo.watchAlerts('camp-adulti-2027').first;
      expect(alerts.first.id, 'al-new-1');
      expect(alerts.first.status, 'open');

      await trackingAlertRepo.resolveAlert(
        campId: 'camp-adulti-2027',
        alertId: 'al-new-1',
      );
      alerts = await trackingAlertRepo.watchAlerts('camp-adulti-2027').first;
      final resolved = alerts.firstWhere((a) => a.id == 'al-new-1');
      expect(resolved.status, 'resolved');
      expect(resolved.resolvedAt, isNotNull);

      // Upsert live location inserts once, then replaces in place for same instructorUid
      const loc1 = LiveLocation(
        instructorUid: 'instr-alex',
        instructorName: 'Alex Munteanu',
        groupName: 'Alex',
        lat: 45.571,
        lng: 25.567,
        altitudeMeters: 1590,
        mode: TrackingMode.hybrid,
        updatedAt: '2027-01-14T12:00:00Z',
      );
      await trackingAlertRepo.upsertLiveLocation(
        campId: 'camp-adulti-2027',
        location: loc1,
      );
      final loc2 = loc1.copyWith(
        lat: 45.582,
        mode: TrackingMode.searchBoost,
        updatedAt: '2027-01-14T12:01:00Z',
      );
      await trackingAlertRepo.upsertLiveLocation(
        campId: 'camp-adulti-2027',
        location: loc2,
      );

      final locs =
          await trackingAlertRepo.watchLiveLocations('camp-adulti-2027').first;
      final alexLocs =
          locs.where((l) => l.instructorUid == 'instr-alex').toList();
      expect(alexLocs, hasLength(1));
      expect(alexLocs.first.lat, 45.582);
      expect(alexLocs.first.mode, TrackingMode.searchBoost);

      // Save GPX track inserts and replaces by id without duplicates
      const track = GpxTrack(
        id: 'gpx-new-1',
        instructorUid: 'instr-alex',
        instructorName: 'Alex Munteanu',
        groupId: 'grp-alex',
        groupName: 'Alex',
        day: '2027-01-14',
        storagePath: 'camps/camp-adulti-2027/gpx/2027-01-14/gpx-new-1.gpx',
        simplifiedPolyline: '[[45.571,25.567],[45.582,25.566]]',
        stats: GpxTrackStats(
          distanceKm: 2.5,
          verticalDropM: 320,
          verticalAscentM: 0,
          maxSpeedKmh: 44.0,
          durationMinutes: 6,
          liftCount: 1,
        ),
        startedAt: '2027-01-14T12:00:00Z',
        endedAt: '2027-01-14T12:06:00Z',
        uploadedAt: '2027-01-14T12:07:00Z',
      );
      await trackingAlertRepo.saveGpxTrack(
        campId: 'camp-adulti-2027',
        track: track,
        gpxXmlContent: '<gpx/>',
      );
      await trackingAlertRepo.saveGpxTrack(
        campId: 'camp-adulti-2027',
        track: track.copyWith(groupName: 'Alex Updated'),
        gpxXmlContent: '<gpx/>',
      );

      final tracks =
          await trackingAlertRepo.watchGpxTracks('camp-adulti-2027').first;
      final matching = tracks.where((t) => t.id == 'gpx-new-1').toList();
      expect(matching, hasLength(1));
      expect(matching.first.groupName, 'Alex Updated');
    });
  });
}
