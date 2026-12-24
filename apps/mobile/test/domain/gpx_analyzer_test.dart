import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_points/domain/logic/gpx_analyzer.dart';
import 'package:pdf_points/domain/logic/gpx_logic.dart';
import 'package:pdf_points/domain/models/camp_models.dart';
import 'package:pdf_points/domain/models/lift_models.dart';

/// Builds a smooth synthetic GPX segment interpolating along [waypoints] and
/// [altitudesM] at [stepSeconds] intervals starting from [startTime].
List<GpxPoint> _buildSegment({
  required List<GeoCoord> waypoints,
  required double startAltM,
  required double endAltM,
  required DateTime startTime,
  int pointsPerLeg = 4,
  int stepSeconds = 15,
}) {
  final out = <GpxPoint>[];
  final totalSteps = (waypoints.length - 1) * pointsPerLeg;
  int step = 0;
  for (int leg = 0; leg < waypoints.length - 1; leg++) {
    final a = waypoints[leg];
    final b = waypoints[leg + 1];
    final count = leg == waypoints.length - 2 ? pointsPerLeg + 1 : pointsPerLeg;
    for (int i = 0; i < count; i++) {
      final frac = i / pointsPerLeg;
      final globalFrac = totalSteps == 0 ? 0.0 : step / totalSteps;
      out.add(
        GpxPoint(
          lat: a.lat + (b.lat - a.lat) * frac,
          lng: a.lng + (b.lng - a.lng) * frac,
          altitudeM: startAltM + (endAltM - startAltM) * globalFrac,
          timestamp: startTime.add(Duration(seconds: step * stepSeconds)),
        ),
      );
      step++;
    }
  }
  return out;
}

LiftEvent _manualLift({
  required String liftId,
  required String liftName,
  required DateTime timestamp,
  bool deleted = false,
}) {
  final iso = timestamp.toUtc().toIso8601String();
  return LiftEvent(
    id: 'ev-manual-1',
    day: '2027-01-14',
    timestamp: iso,
    personId: 'p-1',
    recordedByUid: 'u-1',
    liftId: liftId,
    liftName: liftName,
    liftType: LiftType.chairlift,
    locationName: 'Poiana Brașov',
    points: 4,
    deleted: deleted,
    createdAt: iso,
  );
}

void main() {
  group('GpxAnalyzer — Poiana Brașov pistes & missed lifts', () {
    test('detects Ruia (J) ascent + Drumul Roșu descent and flags missed lift when not logged', () {
      final t0 = DateTime.utc(2027, 1, 14, 9, 42);
      final ruia = kPoianaLiftCorridors.firstWhere((l) => l.liftId == 'ruia-j');
      final drumulRosu =
          kPoianaPisteCorridors.firstWhere((p) => p.id == 'drumul-rosu');

      final ascent = _buildSegment(
        waypoints: [ruia.bottom, ruia.top],
        startAltM: 1310,
        endAltM: 1720,
        startTime: t0,
        pointsPerLeg: 8,
        stepSeconds: 20,
      );
      final descentStart = ascent.last.timestamp.add(const Duration(seconds: 20));
      final descent = _buildSegment(
        waypoints: drumulRosu.centerline,
        startAltM: 1720,
        endAltM: 1050,
        startTime: descentStart,
        pointsPerLeg: 4,
        stepSeconds: 15,
      );

      final track = [...ascent, ...descent];
      final result = GpxAnalyzer.analyze(points: track);

      expect(result.segments.length, 2);
      expect(result.segments[0].kind, GpxSegmentKind.ascent);
      expect(result.segments[1].kind, GpxSegmentKind.descent);

      expect(result.detectedLifts.length, 1);
      expect(result.detectedLifts.first.liftId, 'ruia-j');
      expect(result.detectedLifts.first.liftName, 'Ruia (J)');
      expect(result.missedLifts.length, 1);
      expect(result.missedLifts.first.liftId, 'ruia-j');

      expect(result.detectedPistes, contains('Drumul Roșu'));
      expect(result.detectedRuns.first.verticalDropM, greaterThan(500));
    });

    test('matches manual LiftEvent within ±5 min and hides missed-lift suggestion', () {
      final t0 = DateTime.utc(2027, 1, 14, 9, 42);
      final ruia = kPoianaLiftCorridors.firstWhere((l) => l.liftId == 'ruia-j');
      final ascent = _buildSegment(
        waypoints: [ruia.bottom, ruia.top],
        startAltM: 1310,
        endAltM: 1720,
        startTime: t0,
        pointsPerLeg: 8,
        stepSeconds: 20,
      );

      // Logged 2 minutes after lift start -> matched!
      final matchedResult = GpxAnalyzer.analyze(
        points: ascent,
        manualLiftEvents: [
          _manualLift(
            liftId: 'ruia-j',
            liftName: 'Ruia (J)',
            timestamp: t0.add(const Duration(minutes: 2)),
          ),
        ],
      );
      expect(matchedResult.detectedLifts.length, 1);
      expect(matchedResult.detectedLifts.first.matchedManualEvent, isTrue);
      expect(matchedResult.missedLifts, isEmpty);

      // Logged 30 minutes later (or deleted) -> NOT matched!
      final unmatchedResult = GpxAnalyzer.analyze(
        points: ascent,
        manualLiftEvents: [
          _manualLift(
            liftId: 'ruia-j',
            liftName: 'Ruia (J)',
            timestamp: t0.add(const Duration(minutes: 30)),
          ),
          _manualLift(
            liftId: 'ruia-j',
            liftName: 'Ruia (J)',
            timestamp: t0.add(const Duration(minutes: 1)),
            deleted: true,
          ),
        ],
      );
      expect(unmatchedResult.missedLifts.length, 1);
    });

    test('multi-run synthetic Poiana track detects Postăvarul Express + Sulinar + Lupului', () {
      final t0 = DateTime.utc(2027, 1, 14, 8, 0);
      final gondola = kPoianaLiftCorridors
          .firstWhere((l) => l.liftId == 'postavaru-express-c');
      final sulinar =
          kPoianaPisteCorridors.firstWhere((p) => p.id == 'sulinar');
      final lupuluiLift =
          kPoianaLiftCorridors.firstWhere((l) => l.liftId == 'lupului-i');
      final lupuluiPiste =
          kPoianaPisteCorridors.firstWhere((p) => p.id == 'lupului');

      final seg1 = _buildSegment(
        waypoints: [gondola.bottom, gondola.top],
        startAltM: 1050,
        endAltM: 1700,
        startTime: t0,
        pointsPerLeg: 10,
        stepSeconds: 25,
      );
      final seg2 = _buildSegment(
        waypoints: sulinar.centerline,
        startAltM: 1700,
        endAltM: 1080,
        startTime: seg1.last.timestamp.add(const Duration(seconds: 25)),
        pointsPerLeg: 4,
        stepSeconds: 15,
      );
      // Skier glides flat along base from Sulinar finish to Lupului chairlift station
      final flatTransfer = _buildSegment(
        waypoints: [sulinar.centerline.last, lupuluiLift.bottom],
        startAltM: 1080,
        endAltM: 1080,
        startTime: seg2.last.timestamp.add(const Duration(seconds: 15)),
        pointsPerLeg: 3,
        stepSeconds: 15,
      );
      final seg3 = _buildSegment(
        waypoints: [lupuluiLift.bottom, lupuluiLift.top],
        startAltM: 1080,
        endAltM: 1370,
        startTime: flatTransfer.last.timestamp.add(const Duration(seconds: 20)),
        pointsPerLeg: 8,
        stepSeconds: 20,
      );
      final seg4 = _buildSegment(
        waypoints: lupuluiPiste.centerline.sublist(2),
        startAltM: 1370,
        endAltM: 1080,
        startTime: seg3.last.timestamp.add(const Duration(seconds: 25)),
        pointsPerLeg: 4,
        stepSeconds: 15,
      );

      final result = GpxAnalyzer.analyze(
        points: [...seg1, ...seg2, ...flatTransfer, ...seg3, ...seg4],
      );

      expect(
        result.detectedLifts.map((l) => l.liftId),
        containsAll(['postavaru-express-c', 'lupului-i']),
      );
      expect(result.detectedPistes, containsAll(['Sulinar', 'Lupului']));
    });

    test('handles empty, short, or zero-altitude tracks safely', () {
      expect(GpxAnalyzer.analyze(points: const []).hasInsights, isFalse);
      final flat = [
        GpxPoint(lat: 45.58, lng: 25.55, altitudeM: 0, timestamp: DateTime.utc(2027)),
        GpxPoint(lat: 45.581, lng: 25.551, altitudeM: 0, timestamp: DateTime.utc(2027, 1, 1, 0, 1)),
        GpxPoint(lat: 45.582, lng: 25.552, altitudeM: 0, timestamp: DateTime.utc(2027, 1, 1, 0, 2)),
      ];
      expect(GpxAnalyzer.analyze(points: flat).segments, isEmpty);
    });
  });
}
