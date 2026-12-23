import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_points/core/constants/poiana_constants.dart';
import 'package:pdf_points/core/providers/app_providers.dart';
import 'package:pdf_points/core/providers/tracking_controller.dart';
import 'package:pdf_points/core/services/tracking/gpx_draft_storage.dart';
import 'package:pdf_points/core/services/tracking/gpx_track_builder.dart';
import 'package:pdf_points/core/services/tracking/location_source_service.dart';
import 'package:pdf_points/data/demo/demo_seed_data.dart';
import 'package:pdf_points/data/demo/demo_store.dart';
import 'package:pdf_points/domain/logic/gpx_logic.dart';
import 'package:pdf_points/domain/models/camp_models.dart';
import 'package:pdf_points/domain/models/lift_models.dart';
import 'package:pdf_points/domain/models/tracking_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final t0 = DateTime.utc(2027, 1, 14, 9, 0, 0);

  List<GpxPoint> sampleRunPoints() => [
        GpxPoint(
          lat: 45.5706,
          lng: 25.5671,
          altitudeM: 1602,
          speedMps: 4.5,
          accuracyM: 6,
          timestamp: t0,
        ),
        GpxPoint(
          lat: 45.5750,
          lng: 25.5685,
          altitudeM: 1480,
          speedMps: 10.0,
          accuracyM: 6,
          timestamp: t0.add(const Duration(minutes: 2)),
        ),
        GpxPoint(
          lat: 45.5818,
          lng: 25.5658,
          altitudeM: 1315,
          speedMps: 11.2,
          accuracyM: 6,
          timestamp: t0.add(const Duration(minutes: 4)),
        ),
      ];

  group('GpxDraftStorage', () {
    const storage = GpxDraftStorage();

    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('loads empty tracks and null draft when storage is empty', () async {
      final loaded = await storage.loadLocalData();
      expect(loaded.personalTracks, isEmpty);
      expect(loaded.recoveredDraft, isNull);
    });

    test('persists, recovers, and clears an active GPX draft', () async {
      final pts = sampleRunPoints();
      await storage.persistActiveDraft(pts, t0);

      final loaded = await storage.loadLocalData();
      expect(loaded.recoveredDraft, isNotNull);
      expect(loaded.recoveredDraft!.isRecovered, isTrue);
      expect(loaded.recoveredDraft!.points.length, 3);
      expect(loaded.recoveredDraft!.startedAt, t0);
      expect(loaded.recoveredDraft!.endedAt, pts.last.timestamp);

      await storage.clearDraft();
      final afterClear = await storage.loadLocalData();
      expect(afterClear.recoveredDraft, isNull);
    });

    test('discards invalid < 2 point drafts on load and removes draft on empty persist', () async {
      await storage.persistActiveDraft([sampleRunPoints().first], t0);
      final loaded = await storage.loadLocalData();
      expect(loaded.recoveredDraft, isNull);

      await storage.persistActiveDraft(sampleRunPoints(), t0);
      await storage.persistActiveDraft(const [], t0);
      final afterEmpty = await storage.loadLocalData();
      expect(afterEmpty.recoveredDraft, isNull);
    });

    test('persists and reloads personal GPX tracks', () async {
      final track = GpxTrack(
        id: 'gpx-solo-1',
        instructorUid: 'instr-alex',
        instructorName: 'Alex Munteanu',
        groupName: 'Sulinar Morning',
        day: '2027-01-14',
        storagePath: 'personal/instr-alex/2027-01-14/gpx-solo-1.gpx',
        simplifiedPolyline: '[[45.5706,25.5671],[45.5818,25.5658]]',
        stats: const GpxTrackStats(
          distanceKm: 1.8,
          verticalDropM: 287,
          verticalAscentM: 0,
          maxSpeedKmh: 40.3,
          durationMinutes: 4,
          liftCount: 0,
        ),
        startedAt: t0.toIso8601String(),
        endedAt: t0.add(const Duration(minutes: 4)).toIso8601String(),
        uploadedAt: t0.add(const Duration(minutes: 5)).toIso8601String(),
      );

      await storage.persistPersonalTracks([track]);
      final loaded = await storage.loadLocalData();
      expect(loaded.personalTracks.length, 1);
      expect(loaded.personalTracks.first.id, 'gpx-solo-1');
      expect(loaded.personalTracks.first.groupName, 'Sulinar Morning');
      expect(loaded.personalTracks.first.stats.verticalDropM, 287);
    });
  });

  group('GpxTrackBuilder', () {
    const builder = GpxTrackBuilder();

    test('appendPointIfSignificant filters jitter (< 3 m & < 25 s) unless bypassed', () {
      final p0 = GpxPoint(
        lat: 45.5706,
        lng: 25.5671,
        altitudeM: 1600,
        timestamp: t0,
      );
      // First point always appended
      final first = builder.appendPointIfSignificant(
        currentPoints: const [],
        point: p0,
        bypassDistanceFilter: false,
      );
      expect(first, hasLength(1));

      // ~0.5 m drift after 5 seconds -> filtered out
      final jitter = GpxPoint(
        lat: 45.570604,
        lng: 25.567102,
        altitudeM: 1600,
        timestamp: t0.add(const Duration(seconds: 5)),
      );
      expect(
        builder.appendPointIfSignificant(
          currentPoints: first!,
          point: jitter,
          bypassDistanceFilter: false,
        ),
        isNull,
      );

      // Same jitter point with bypassDistanceFilter: true -> appended
      final bypassed = builder.appendPointIfSignificant(
        currentPoints: first,
        point: jitter,
        bypassDistanceFilter: true,
      );
      expect(bypassed, hasLength(2));

      // Stationary point after 25 s -> appended
      final heartbeat = GpxPoint(
        lat: 45.570604,
        lng: 25.567102,
        altitudeM: 1600,
        timestamp: t0.add(const Duration(seconds: 25)),
      );
      expect(
        builder.appendPointIfSignificant(
          currentPoints: first,
          point: heartbeat,
          bypassDistanceFilter: false,
        ),
        hasLength(2),
      );

      // Moved > 20 m within 5 s -> appended
      final moved = GpxPoint(
        lat: 45.5709,
        lng: 25.5671,
        altitudeM: 1595,
        timestamp: t0.add(const Duration(seconds: 5)),
      );
      expect(
        builder.appendPointIfSignificant(
          currentPoints: first,
          point: moved,
          bypassDistanceFilter: false,
        ),
        hasLength(2),
      );
    });

    test('finalizeRecordedPoints appends a stationary closing anchor only when >= 20s elapsed', () {
      final pts = sampleRunPoints();
      final lastTs = pts.last.timestamp;

      // Empty stays empty
      expect(builder.finalizeRecordedPoints(const [], lastTs), isEmpty);

      // 10s elapsed -> no extra point
      final shortStop = builder.finalizeRecordedPoints(
        pts,
        lastTs.add(const Duration(seconds: 10)),
      );
      expect(shortStop.length, pts.length);

      // 25s elapsed -> stationary closing anchor appended at now
      final stopTime = lastTs.add(const Duration(seconds: 25));
      final finalized = builder.finalizeRecordedPoints(pts, stopTime);
      expect(finalized.length, pts.length + 1);
      expect(finalized.last.lat, pts.last.lat);
      expect(finalized.last.lng, pts.last.lng);
      expect(finalized.last.speedMps, 0);
      expect(finalized.last.timestamp, stopTime);
    });

    test('buildPersonalTrack generates fallback name, safe filename, GPX XML, and personal path', () {
      final result = builder.buildPersonalTrack(
        trimmedPoints: sampleRunPoints(),
        trackName: '   ',
        activityType: GpxActivityType.snowboard,
        day: '2027-01-14',
        user: kDemoInstructorUser,
      );

      expect(result.track.instructorUid, kDemoInstructorUser.uid);
      expect(result.track.groupName, 'Solo · Alex Munteanu (2027-01-14)');
      expect(
        result.track.storagePath,
        startsWith('personal/${kDemoInstructorUser.uid}/2027-01-14/gpx-'),
      );
      expect(result.filename, startsWith('2027-01-14_Solo_'));
      expect(result.filename, endsWith('.gpx'));
      expect(result.gpxXml, contains('<type>Snowboard</type>'));
      expect(result.track.stats.verticalDropM, 287);
    });

    test('buildCampTrack associates group students, guest lift students, and distinct lift count', () {
      final seedBundles = buildDemoSeedBundles();
      final base = seedBundles['camp-adulti-2027']!;
      // Add a guest lift event recorded by instr-alex for student p-a3 (who is in Elena's group)
      final bundle = base.copyWith(
        liftEvents: [
          ...base.liftEvents,
          LiftEvent(
            id: 'ev-guest',
            day: '2027-01-14',
            timestamp: '2027-01-14T11:00:00Z',
            personId: 'p-a3',
            recordedByUid: 'instr-alex',
            isGuestLift: true,
            liftId: 'ruia-j',
            liftName: 'Ruia (J)',
            liftType: LiftType.chairlift,
            locationName: kPoianaBrasovLocation,
            points: 4,
            createdAt: t0.toIso8601String(),
          ),
        ],
      );

      final result = builder.buildCampTrack(
        bundle: bundle,
        trimmedPoints: sampleRunPoints(),
        trackName: 'Drumul Rosu / Zi 1',
        activityType: GpxActivityType.alpineSki,
        day: '2027-01-14',
        user: kDemoInstructorUser,
      );

      expect(result.track.groupId, 'grp-alex');
      expect(result.track.groupName, 'Alex');
      expect(
        result.track.storagePath,
        startsWith('camps/camp-adulti-2027/gpx/2027-01-14/gpx-'),
      );
      expect(result.filename, '2027-01-14_Drumul_Rosu_Zi_1.gpx');
      // Group students p-a1, p-a2 + guest lift student p-a3 (never instructor instr-alex)
      expect(
        result.track.associatedParticipantIds,
        containsAll(['p-a1', 'p-a2', 'p-a3']),
      );
      expect(result.track.associatedParticipantIds, isNot(contains('instr-alex')));
      // 2 distinct (liftId, timestamp) combinations recorded by instr-alex on 2027-01-14
      expect(result.track.stats.liftCount, 2);
    });

    test('buildLiveLocation selects hybrid, highAccuracyGpx, and searchBoost modes accurately', () {
      final bundle = buildDemoSeedBundles()['camp-adulti-2027']!;
      final pt = sampleRunPoints().first;

      final hybrid = builder.buildLiveLocation(
        bundle: bundle,
        user: kDemoInstructorUser,
        point: pt,
        state: const TrackingState(isSharingLocation: true),
        now: t0,
      );
      expect(hybrid.mode, TrackingMode.hybrid);
      expect(hybrid.groupName, 'Alex');
      expect(hybrid.lastLiftName, 'Postăvarul Express (C)');

      final recording = builder.buildLiveLocation(
        bundle: bundle,
        user: kDemoInstructorUser,
        point: pt,
        state: const TrackingState(isSharingLocation: true, isRecordingGpx: true),
        now: t0,
      );
      expect(recording.mode, TrackingMode.highAccuracyGpx);

      final boost = builder.buildLiveLocation(
        bundle: bundle,
        user: kDemoInstructorUser,
        point: pt,
        state: TrackingState(
          isSharingLocation: true,
          isRecordingGpx: true,
          searchBoostUntil: DateTime.now().add(const Duration(minutes: 10)),
        ),
        now: t0,
      );
      expect(boost.mode, TrackingMode.searchBoost);
    });
  });

  group('TrackingController (simulated GPS + ProviderContainer)', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('records simulated GPX points, stops for review, and commits in solo mode', () async {
      final store = LocalDemoStore();
      await store.ensureLoaded();

      final container = ProviderContainer(
        overrides: [
          forceSimulatedGpsProvider.overrideWithValue(true),
          demoStoreProvider.overrideWithValue(store),
          currentUserProvider.overrideWith((ref) => Stream.value(kDemoInstructorUser)),
        ],
      );
      addTearDown(container.dispose);

      // Prime currentUserProvider stream
      await container.read(currentUserProvider.future);
      final ctrl = container.read(trackingControllerProvider.notifier);

      final started = await ctrl.startGpxRecording();
      expect(started, isTrue);

      final initialState = container.read(trackingControllerProvider);
      expect(initialState.isRecordingGpx, isTrue);
      expect(initialState.isSharingLocation, isTrue);
      expect(initialState.isSimulatedDemo, isTrue);
      expect(initialState.activeTrackPoints.length, greaterThanOrEqualTo(1));
      expect(initialState.insidePoianaGeofence, isTrue);

      // Wait for at least one periodic simulated waypoint (2s cadence) so >= 2 points accumulate
      await Future<void>.delayed(const Duration(milliseconds: 2300));
      expect(
        container.read(trackingControllerProvider).activeTrackPoints.length,
        greaterThanOrEqualTo(2),
      );

      final draft = await ctrl.stopRecordingForReview();
      expect(draft, isNotNull);
      expect(draft!.points.length, greaterThanOrEqualTo(2));
      expect(draft.suggestion.startIndex, 0);
      expect(
        container.read(trackingControllerProvider).isRecordingGpx,
        isFalse,
      );
      expect(
        container.read(trackingControllerProvider).activeTrackPoints,
        isEmpty,
      );

      // Commit in solo mode (no activeCampIdProvider set)
      final saved = await ctrl.commitTrimmedGpx(
        trimmedPoints: draft.points,
        trackName: 'Solo Poiana Test',
        activityType: GpxActivityType.alpineSki,
      );
      expect(saved, isNotNull);
      expect(saved!.track.groupName, 'Solo Poiana Test');

      final afterCommit = container.read(trackingControllerProvider);
      expect(afterCommit.personalGpxTracks.length, 1);
      expect(afterCommit.personalGpxTracks.first.id, saved.track.id);
      expect(afterCommit.recoveredDraft, isNull);

      // Verify persisted in SharedPreferences and draft cleared
      final persisted = await const GpxDraftStorage().loadLocalData();
      expect(persisted.personalTracks.length, 1);
      expect(persisted.recoveredDraft, isNull);
    });

    test('commits GPX track in camp mode to TrackingAlertRepository and toggles Search Boost', () async {
      final store = LocalDemoStore();
      await store.ensureLoaded();
      final initialTracksCount =
          store.bundles['camp-adulti-2027']!.gpxTracks.length;

      final container = ProviderContainer(
        overrides: [
          forceSimulatedGpsProvider.overrideWithValue(true),
          isDemoModeProvider.overrideWith((ref) => true),
          demoStoreProvider.overrideWithValue(store),
          currentUserProvider.overrideWith((ref) => Stream.value(kDemoInstructorUser)),
          activeCampIdProvider.overrideWith((ref) => 'camp-adulti-2027'),
          selectedSkiDayProvider.overrideWith((ref) => '2027-01-14'),
        ],
      );
      addTearDown(container.dispose);

      // Ensure active camp core bundle stream has emitted
      await container.read(currentUserProvider.future);
      final sub = container.listen(activeCampCoreBundleProvider, (_, __) {});
      addTearDown(sub.close);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(
        container.read(activeCampCoreBundleProvider).valueOrNull,
        isNotNull,
      );

      final ctrl = container.read(trackingControllerProvider.notifier);

      // fetchCurrentRealLocation under simulated GPS returns first Poiana waypoint
      final fix = await ctrl.fetchCurrentRealLocation();
      expect(fix, isNotNull);
      expect(fix!.lat, LocationSourceService.demoRunWaypoints.first.lat);

      // Commit trimmed GPX directly in camp mode
      final saved = await ctrl.commitTrimmedGpx(
        trimmedPoints: sampleRunPoints(),
        trackName: 'Camp Run 1',
        activityType: GpxActivityType.backcountrySki,
      );
      expect(saved, isNotNull);
      expect(
        store.bundles['camp-adulti-2027']!.gpxTracks.length,
        initialTracksCount + 1,
      );
      expect(
        store.bundles['camp-adulti-2027']!.gpxTracks.first.id,
        saved!.track.id,
      );

      // Activate & stop Search Boost cleanly
      await ctrl.activateSearchBoost();
      final boostedState = container.read(trackingControllerProvider);
      expect(boostedState.isSearchBoostActive, isTrue);
      expect(boostedState.isSharingLocation, isTrue);

      // Live location should have been published to the demo store with searchBoost mode
      final publishedLoc = store.bundles['camp-adulti-2027']!.liveLocations
          .firstWhere((l) => l.instructorUid == kDemoInstructorUser.uid);
      expect(publishedLoc.mode, TrackingMode.searchBoost);

      await ctrl.stopSearchBoost();
      expect(
        container.read(trackingControllerProvider).isSearchBoostActive,
        isFalse,
      );

      await ctrl.stopAll();
      expect(
        container.read(trackingControllerProvider).isSharingLocation,
        isFalse,
      );
    });
  });
}
