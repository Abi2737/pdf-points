import '../../core/constants/poiana_constants.dart';
import '../../domain/models/camp_models.dart';
import '../../domain/models/lift_models.dart';
import '../../domain/models/tracking_models.dart';
import '../../domain/repositories/camp_repository.dart';

const kDemoInstructorUser = AppUser(
  uid: 'instr-alex',
  role: UserRole.instructor,
  firstName: 'Alex',
  lastName: 'Munteanu',
  email: 'alex.demo@pdf-camps.ro',
  phone: '0744100200',
);

const _kDemoPoianaPolyline =
    '[[45.59140,25.55220],[45.58610,25.55610],[45.57920,25.56120],[45.57010,25.56730],[45.57380,25.56980],[45.57780,25.57050],[45.58150,25.56650],[45.58440,25.56120],[45.58720,25.55780],[45.58980,25.55420],[45.59140,25.55220]]';

Map<String, CampBundle> buildDemoSeedBundles() {
  final nowDt = DateTime.now().toUtc();
  final now = nowDt.toIso8601String();
  final twoMinAgo = nowDt.subtract(const Duration(minutes: 2)).toIso8601String();
  final fiveMinAgo = nowDt.subtract(const Duration(minutes: 5)).toIso8601String();
  return {
    'camp-adulti-2027': CampBundle(
      camp: const Camp(
        id: 'camp-adulti-2027',
        name: 'Schi Adulți 1 — Poiana Brașov',
        campCode: 'adulti1-2027',
        joinCode: 'pdfiarna',
        campType: CampType.adultSki,
        pricingCategory: PricingCategory.adult,
        skiDays: ['2027-01-14', '2027-01-15', '2027-01-16', '2027-01-17'],
        lifts: kPoianaDefaultLifts,
        instructorIds: ['instr-alex', 'instr-elena'],
      ),
      groups: [
        SkiGroup(
          id: 'grp-alex',
          name: 'Alex',
          instructorUid: 'instr-alex',
          instructorName: 'Alex Munteanu',
          discipline: 'ski',
          createdAt: now,
        ),
        SkiGroup(
          id: 'grp-elena',
          name: 'Elena',
          instructorUid: 'instr-elena',
          instructorName: 'Elena Radu',
          discipline: 'ski',
          createdAt: now,
        ),
      ],
      participants: const [
        Participant(id: 'p-a1', sortOrder: 1, firstName: 'Andrei', lastName: 'Popescu', phone: '0722111222', currentGroupId: 'grp-alex', currentGroupName: 'Alex', deposit: 400),
        Participant(id: 'p-a2', sortOrder: 2, firstName: 'Maria', lastName: 'Ionescu', phone: '0722333444', currentGroupId: 'grp-alex', currentGroupName: 'Alex', deposit: 300),
        Participant(id: 'p-a3', sortOrder: 3, firstName: 'Radu', lastName: 'Dumitrescu', phone: '0722555666', currentGroupId: 'grp-elena', currentGroupName: 'Elena', deposit: 300),
        Participant(id: 'p-a4', sortOrder: 4, firstName: 'Sofia', lastName: 'Marinescu', phone: '0722777888', pricingCategoryOverride: PricingCategory.child, currentGroupId: 'grp-elena', currentGroupName: 'Elena', deposit: 200),
        Participant(id: 'instr-alex', sortOrder: 1001, firstName: 'Alex', lastName: 'Munteanu', phone: '0744100200', isInstructor: true, linkedUserId: 'instr-alex', currentGroupId: 'grp-alex', currentGroupName: 'Alex'),
        Participant(id: 'instr-elena', sortOrder: 1002, firstName: 'Elena', lastName: 'Radu', phone: '0744300400', isInstructor: true, linkedUserId: 'instr-elena', currentGroupId: 'grp-elena', currentGroupName: 'Elena'),
      ],
      liftEvents: [
        LiftEvent(id: 'ev-1', day: '2027-01-14', timestamp: '2027-01-14T09:30:00Z', personId: 'p-a1', recordedByUid: 'instr-alex', liftId: 'postavaru-express-c', liftName: 'Postăvarul Express (C)', liftType: LiftType.gondola, locationName: kPoianaBrasovLocation, points: 6, cardId: 'card-a1', cardType: PricingCategory.adult, createdAt: now),
        LiftEvent(id: 'ev-2', day: '2027-01-14', timestamp: '2027-01-14T09:30:00Z', personId: 'p-a2', recordedByUid: 'instr-alex', liftId: 'postavaru-express-c', liftName: 'Postăvarul Express (C)', liftType: LiftType.gondola, locationName: kPoianaBrasovLocation, points: 6, cardId: 'card-a1', cardType: PricingCategory.adult, createdAt: now),
        LiftEvent(id: 'ev-3', day: '2027-01-14', timestamp: '2027-01-14T09:30:00Z', personId: 'instr-alex', personIsInstructor: true, recordedByUid: 'instr-alex', liftId: 'postavaru-express-c', liftName: 'Postăvarul Express (C)', liftType: LiftType.gondola, locationName: kPoianaBrasovLocation, points: 6, cardId: 'card-a1', cardType: PricingCategory.adult, createdAt: now),
      ],
      cards: const [
        SkiCard(id: 'card-a1', serialNumber: '1640-1', cardType: PricingCategory.adult, assignedInstructorUid: 'instr-alex', assignedInstructorName: 'Alex Munteanu', pointsBeforeCamp: 40, pointsLoadedInCamp: 240),
        SkiCard(id: 'card-a2', serialNumber: '1639-3', cardType: PricingCategory.adult, assignedInstructorUid: 'instr-elena', assignedInstructorName: 'Elena Radu', pointsBeforeCamp: 0, pointsLoadedInCamp: 240),
      ],
      alerts: [
        CampAlert(
          id: 'al-1',
          type: AlertType.meetup,
          createdByUid: 'instr-elena',
          createdByName: 'Elena Radu',
          message: 'Ne vedem la 13:00 la Cabana Postăvarul pentru prânz!',
          lat: 45.5718,
          lng: 25.5648,
          createdAt: now,
        ),
      ],
      transferNotices: [
        GroupTransferNotice(
          id: 'tr-demo-1',
          participantId: 'p-a3',
          participantName: 'Radu Dumitrescu',
          fromGroupId: 'grp-alex',
          fromGroupName: 'Alex',
          fromInstructorUid: 'instr-alex',
          toGroupId: 'grp-elena',
          toGroupName: 'Elena',
          movedByUid: 'instr-elena',
          movedByName: 'Elena Radu',
          createdAt: now,
        ),
      ],
      liveLocations: [
        LiveLocation(
          instructorUid: 'instr-elena',
          instructorName: 'Elena Radu',
          groupName: 'Elena',
          lat: 45.5701,
          lng: 25.5673,
          altitudeMeters: 1604,
          batteryPercent: 78,
          mode: TrackingMode.hybrid,
          lastLiftName: 'Postăvarul Express (C)',
          updatedAt: twoMinAgo,
        ),
        LiveLocation(
          instructorUid: 'instr-florin',
          instructorName: 'Florin Ionescu',
          groupName: 'Florin',
          lat: 45.5815,
          lng: 25.5665,
          altitudeMeters: 1340,
          batteryPercent: 64,
          mode: TrackingMode.highAccuracyGpx,
          lastLiftName: 'Ruia (J)',
          updatedAt: fiveMinAgo,
        ),
      ],
      gpxTracks: [
        GpxTrack(
          id: 'gpx-demo-1',
          instructorUid: 'instr-alex',
          instructorName: 'Alex Munteanu',
          groupId: 'grp-alex',
          groupName: 'Alex',
          day: '2027-01-14',
          storagePath: 'camps/camp-adulti-2027/gpx/2027-01-14/gpx-demo-1.gpx',
          simplifiedPolyline: _kDemoPoianaPolyline,
          stats: const GpxTrackStats(
            distanceKm: 7.4,
            verticalDropM: 584,
            verticalAscentM: 584,
            maxSpeedKmh: 48.2,
            durationMinutes: 42,
            liftCount: 1,
          ),
          associatedParticipantIds: const ['p-a1', 'p-a2'],
          startedAt: '2027-01-14T09:15:00Z',
          endedAt: '2027-01-14T09:57:00Z',
          uploadedAt: now,
        ),
      ],
    ),
    'camp-copii-2027': CampBundle(
      camp: const Camp(
        id: 'camp-copii-2027',
        name: 'Copii 1 — Poiana Brașov (A + C)',
        campCode: 'copii1-2027',
        joinCode: 'pdfcopii',
        campType: CampType.kids,
        pricingCategory: PricingCategory.child,
        skiDays: ['2027-01-04', '2027-01-05', '2027-01-06', '2027-01-07'],
        lifts: kPoianaDefaultLifts,
        instructorIds: ['instr-alex'],
      ),
      groups: [
        SkiGroup(id: 'grp-kids-alex', name: 'Alex (Copii)', instructorUid: 'instr-alex', instructorName: 'Alex Munteanu', createdAt: now),
      ],
      participants: const [
        Participant(id: 'p-c1', sortOrder: 1, firstName: 'Luca', lastName: 'Stan', phone: '0733111222', currentGroupId: 'grp-kids-alex', currentGroupName: 'Alex (Copii)', deposit: 150),
        Participant(id: 'p-c2', sortOrder: 2, firstName: 'Emma', lastName: 'Stan', phone: '0733111222', currentGroupId: 'grp-kids-alex', currentGroupName: 'Alex (Copii)', deposit: 200),
        Participant(id: 'p-c3', sortOrder: 3, firstName: 'Teodor', lastName: 'Roșu', phone: '0733444555', currentGroupId: 'grp-other', currentGroupName: 'Florin', deposit: 150),
        Participant(id: 'instr-alex', sortOrder: 1001, firstName: 'Alex', lastName: 'Munteanu', isInstructor: true, linkedUserId: 'instr-alex', currentGroupId: 'grp-kids-alex', currentGroupName: 'Alex (Copii)'),
      ],
      liftEvents: [
        LiftEvent(id: 'evc-1', day: '2027-01-04', timestamp: '2027-01-04T10:00:00Z', personId: 'p-c1', recordedByUid: 'instr-alex', liftId: 'bradul-d', liftName: 'Bradul (D)', liftType: LiftType.skilift, locationName: kPoianaBrasovLocation, points: 24, cardId: 'card-kc1', cardType: PricingCategory.child, createdAt: now),
        LiftEvent(id: 'evc-2', day: '2027-01-04', timestamp: '2027-01-04T10:00:00Z', personId: 'p-c2', recordedByUid: 'instr-alex', liftId: 'postavaru-express-c', liftName: 'Postăvarul Express (C)', liftType: LiftType.gondola, locationName: kPoianaBrasovLocation, points: 42, cardId: 'card-kc1', cardType: PricingCategory.child, createdAt: now),
        LiftEvent(id: 'evc-3', day: '2027-01-04', timestamp: '2027-01-04T10:00:00Z', personId: 'instr-alex', personIsInstructor: true, recordedByUid: 'instr-alex', liftId: 'postavaru-express-c', liftName: 'Postăvarul Express (C)', liftType: LiftType.gondola, locationName: kPoianaBrasovLocation, points: 36, cardId: 'card-ka1', cardType: PricingCategory.adult, createdAt: now),
      ],
      cards: const [
        SkiCard(id: 'card-ka1', serialNumber: '0403-5', cardType: PricingCategory.adult, assignedInstructorUid: 'instr-alex', assignedInstructorName: 'Alex Munteanu', pointsBeforeCamp: 0, pointsLoadedInCamp: 240),
        SkiCard(id: 'card-kc1', serialNumber: '6090-8', cardType: PricingCategory.child, assignedInstructorUid: 'instr-alex', assignedInstructorName: 'Alex Munteanu', pointsBeforeCamp: 0, pointsLoadedInCamp: 80),
      ],
      alerts: const [],
    ),
    'camp-tura-2027': CampBundle(
      camp: const Camp(
        id: 'camp-tura-2027',
        name: 'Ski de Tură — Postăvarul & Bucegi',
        campCode: 'skitura-2027',
        joinCode: 'pdftura',
        campType: CampType.skiTouring,
        pricingCategory: PricingCategory.adult,
        locationMode: 'multi_location',
        skiDays: ['2027-02-20', '2027-02-21', '2027-02-22'],
        lifts: kPoianaDefaultLifts,
        instructorIds: ['instr-alex'],
      ),
      groups: [
        SkiGroup(id: 'grp-tour', name: 'Echipa Tură', instructorUid: 'instr-alex', instructorName: 'Alex Munteanu', createdAt: now),
      ],
      participants: const [
        Participant(id: 'p-t1', sortOrder: 1, firstName: 'Cristian', lastName: 'Vasile', phone: '0755123456', currentGroupId: 'grp-tour', currentGroupName: 'Echipa Tură', deposit: 150),
        Participant(id: 'p-t2', sortOrder: 2, firstName: 'Ioana', lastName: 'Neagu', phone: '0755654321', currentGroupId: 'grp-tour', currentGroupName: 'Echipa Tură', deposit: 150),
        Participant(id: 'instr-alex', sortOrder: 1001, firstName: 'Alex', lastName: 'Munteanu', isInstructor: true, linkedUserId: 'instr-alex', currentGroupId: 'grp-tour', currentGroupName: 'Echipa Tură'),
      ],
      liftEvents: [
        LiftEvent(id: 'evt-1', day: '2027-02-20', timestamp: '2027-02-20T09:00:00Z', personId: 'p-t1', recordedByUid: 'instr-alex', liftId: 'postavaru-express-c', liftName: 'Postăvarul Express (C)', liftType: LiftType.gondola, locationName: kPoianaBrasovLocation, points: 6, createdAt: now),
        LiftEvent(id: 'evt-2', day: '2027-02-21', timestamp: '2027-02-21T08:45:00Z', personId: 'p-t1', recordedByUid: 'instr-alex', pricingMode: LiftPricingMode.directRon, liftId: 'sinaia-gondola', liftName: 'Telegondola Sinaia', liftType: LiftType.gondola, locationName: 'Sinaia', directCostRon: 85, paidDirectlyByParticipant: false, createdAt: now),
        LiftEvent(id: 'evt-3', day: '2027-02-22', timestamp: '2027-02-22T09:15:00Z', personId: 'p-t1', recordedByUid: 'instr-alex', pricingMode: LiftPricingMode.directRon, liftId: 'balea-telecabina', liftName: 'Telecabina Bâlea Lac', liftType: LiftType.cableCar, locationName: 'Bâlea Lac', directCostRon: 120, paidDirectlyByParticipant: true, createdAt: now),
      ],
      cards: const [],
      alerts: const [],
    ),
  };
}
