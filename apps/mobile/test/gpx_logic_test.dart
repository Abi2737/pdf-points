import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_points/core/constants/poiana_constants.dart';
import 'package:pdf_points/core/l10n/app_lang.dart';
import 'package:pdf_points/core/l10n/l10n_formatters.dart';
import 'package:pdf_points/domain/logic/gpx_logic.dart';
import 'package:pdf_points/domain/models/camp_models.dart';
import 'package:pdf_points/domain/models/tracking_models.dart';

void main() {
  group('GpxLogic geospatial & geofence', () {
    test('detects points inside vs outside Poiana Brașov 4.2 km geofence', () {
      expect(GpxLogic.isInsidePoianaGeofence(45.5701, 25.5673), isTrue);
      expect(
        GpxLogic.isInsidePoianaGeofence(kPoianaGeofenceLat, kPoianaGeofenceLng),
        isTrue,
      );
      expect(GpxLogic.isInsidePoianaGeofence(45.6427, 25.5887), isFalse);
      expect(GpxLogic.isInsidePoianaGeofence(45.3500, 25.5500), isFalse);
    });

    test('computes realistic distance, vertical drop, ascent, speed and duration', () {
      final t0 = DateTime.utc(2027, 1, 14, 9, 0, 0);
      final points = [
        GpxPoint(lat: 45.5701, lng: 25.5673, altitudeM: 1604, speedMps: 0, timestamp: t0),
        GpxPoint(
          lat: 45.5750,
          lng: 25.5660,
          altitudeM: 1450,
          speedMps: 11.5,
          timestamp: t0.add(const Duration(minutes: 2)),
        ),
        GpxPoint(
          lat: 45.5820,
          lng: 25.5610,
          altitudeM: 1250,
          speedMps: 13.0,
          timestamp: t0.add(const Duration(minutes: 5)),
        ),
        GpxPoint(
          lat: 45.5890,
          lng: 25.5540,
          altitudeM: 1040,
          speedMps: 9.0,
          timestamp: t0.add(const Duration(minutes: 8)),
        ),
      ];

      final stats = GpxLogic.computeStats(points, liftCount: 2);
      expect(stats.distanceKm, greaterThan(2.0));
      expect(stats.distanceKm, lessThan(3.0));
      expect(stats.verticalDropM, 564);
      expect(stats.verticalAscentM, 0);
      expect(stats.maxSpeedKmh, 46.8);
      expect(stats.durationMinutes, 8);
      expect(stats.liftCount, 2);
    });

    test('encodes and decodes polyline with 5-decimal precision round-trip', () {
      final t0 = DateTime.utc(2027, 1, 14, 10, 0);
      final pts = [
        GpxPoint(lat: 45.5701234, lng: 25.5673456, altitudeM: 1600, timestamp: t0),
        GpxPoint(lat: 45.5815000, lng: 25.5535000, altitudeM: 1050, timestamp: t0),
      ];
      final encoded = GpxLogic.encodePolyline(pts);
      final decoded = GpxLogic.decodePolyline(encoded);
      expect(decoded.length, 2);
      expect(decoded[0].lat, closeTo(45.57012, 0.00001));
      expect(decoded[0].lng, closeTo(25.56735, 0.00001));
      expect(decoded[1].lat, closeTo(45.5815, 0.00001));
      expect(decoded[1].lng, closeTo(25.5535, 0.00001));
    });

    test('builds valid Strava GPX 1.1 XML with custom activity type & clean optional elevation', () {
      final t0 = DateTime.utc(2027, 1, 14, 9, 30, 0);
      final xml = GpxLogic.buildGpxXml(
        trackName: 'Poiana & Drumul Roșu <Zi 1>',
        activityType: GpxActivityType.snowboard.gpxTypeValue,
        points: [
          GpxPoint(lat: 45.5701, lng: 25.5673, altitudeM: 1604.2, timestamp: t0),
          // Same timestamp + 0 elevation -> should bump +1s and omit <ele>
          GpxPoint(lat: 45.5815, lng: 25.5665, altitudeM: 0, timestamp: t0),
        ],
      );

      expect(xml, contains('<gpx version="1.1"'));
      expect(xml, contains('<metadata>'));
      expect(xml, contains('<name>Poiana &amp; Drumul Roșu &lt;Zi 1&gt;</name>'));
      expect(xml, contains('<type>Snowboard</type>'));
      expect(xml, contains('<trkpt lat="45.570100" lon="25.567300"><ele>1604.2</ele>'));
      expect(xml, contains('<trkpt lat="45.581500" lon="25.566500"><time>2027-01-14T09:30:01.000Z</time></trkpt>'));
    });

    test('formats WhatsApp alert message with participant details and Google Maps pin', () {
      final alert = CampAlert(
        id: 'al-test',
        type: AlertType.lostParticipant,
        createdByUid: 'instr-alex',
        createdByName: 'Alex Munteanu',
        participantId: 'p-a1',
        participantName: 'Andrei Popescu',
        message: 'A coborât pe Lupului din greșeală',
        lat: 45.57452,
        lng: 25.56811,
        createdAt: '2027-01-14T11:00:00Z',
      );
      const student = Participant(
        id: 'p-a1',
        firstName: 'Andrei',
        lastName: 'Popescu',
        phone: '0722111222',
        currentGroupId: 'grp-alex',
        currentGroupName: 'Alex',
      );

      final msg = GpxL10nFormatter.formatAlertWhatsAppMessage(
        alert: alert,
        participant: student,
        campName: 'Schi Adulți 1',
        l10n: AppLang.ro.l10n,
      );

      expect(msg, contains('PARTICIPANT RĂTĂCIT'));
      expect(msg, contains('Schi Adulți 1'));
      expect(msg, contains('Andrei Popescu (Grupa Alex) · Tel: 0722111222'));
      expect(msg, contains('A coborât pe Lupului din greșeală'));
      expect(msg, contains('https://maps.google.com/?q=45.57452,25.56811'));
    });
  });

  group('GpxLogic.suggestTrimRange auto-trim heuristics', () {
    test('suggests trimming stationary tail (>= 3 min) when instructor forgets to stop at chalet', () {
      final t0 = DateTime.utc(2027, 1, 14, 10, 0);
      final pts = [
        // Active ski run
        GpxPoint(lat: 45.5701, lng: 25.5673, altitudeM: 1600, timestamp: t0),
        GpxPoint(lat: 45.5760, lng: 25.5650, altitudeM: 1450, timestamp: t0.add(const Duration(minutes: 2))),
        GpxPoint(lat: 45.5820, lng: 25.5600, altitudeM: 1250, timestamp: t0.add(const Duration(minutes: 4))),
        GpxPoint(lat: 45.5890, lng: 25.5540, altitudeM: 1050, timestamp: t0.add(const Duration(minutes: 6))),
        // Stationary at hotel/bar for 8 minutes (< 10 m GPS drift)
        GpxPoint(lat: 45.58904, lng: 25.55403, altitudeM: 1050, timestamp: t0.add(const Duration(minutes: 9))),
        GpxPoint(lat: 45.58902, lng: 25.55401, altitudeM: 1050, timestamp: t0.add(const Duration(minutes: 14))),
      ];

      final suggestion = GpxLogic.suggestTrimRange(pts);
      expect(suggestion.hasSuggestion, isTrue);
      expect(suggestion.reason, GpxTrimReason.stationaryEnd);
      expect(suggestion.startIndex, 0);
      expect(suggestion.endIndex, 3);
      expect(suggestion.trimmedEndMinutes, 8);
    });

    test('suggests trimming after leaving Poiana Brașov 4.2 km resort when started inside Poiana', () {
      final t0 = DateTime.utc(2027, 1, 14, 14, 0);
      final pts = [
        GpxPoint(lat: 45.5701, lng: 25.5673, altitudeM: 1600, timestamp: t0),
        GpxPoint(lat: 45.5815, lng: 25.5535, altitudeM: 1050, timestamp: t0.add(const Duration(minutes: 5))),
        GpxPoint(lat: 45.5910, lng: 25.5520, altitudeM: 1020, timestamp: t0.add(const Duration(minutes: 8))),
        // Drove down toward Brașov (> 4.2 km outside resort)
        GpxPoint(lat: 45.6300, lng: 25.5750, altitudeM: 700, timestamp: t0.add(const Duration(minutes: 16))),
        GpxPoint(lat: 45.6450, lng: 25.5900, altitudeM: 610, timestamp: t0.add(const Duration(minutes: 22))),
      ];

      final suggestion = GpxLogic.suggestTrimRange(pts);
      expect(suggestion.hasSuggestion, isTrue);
      expect(suggestion.reason, GpxTrimReason.leftPoianaResort);
      expect(suggestion.startIndex, 0);
      expect(suggestion.endIndex, 2);
    });

    test('does NOT trigger Poiana resort trim for a real test walk outside Poiana (e.g. Bucharest)', () {
      final t0 = DateTime.utc(2027, 1, 14, 10, 0);
      final pts = [
        GpxPoint(lat: 44.4268, lng: 26.1025, timestamp: t0),
        GpxPoint(lat: 44.4280, lng: 26.1035, timestamp: t0.add(const Duration(minutes: 1))),
        GpxPoint(lat: 44.4295, lng: 26.1050, timestamp: t0.add(const Duration(minutes: 2))),
        GpxPoint(lat: 44.4310, lng: 26.1065, timestamp: t0.add(const Duration(minutes: 3))),
      ];

      final suggestion = GpxLogic.suggestTrimRange(pts);
      expect(suggestion.hasSuggestion, isFalse);
      expect(suggestion.startIndex, 0);
      expect(suggestion.endIndex, 3);
    });
  });

  group('GpxLogic signal gap segmentation & teleport immunity', () {
    test('splits long GPS dropout (>= 4 min & >= 120m) into separate <trkseg> blocks and excludes gap from distance/speed', () {
      final t0 = DateTime.utc(2026, 12, 25, 12, 0, 0);
      final pts = [
        // Segment 1: short walk ~110m
        GpxPoint(lat: 44.4200, lng: 26.1000, altitudeM: 330, speedMps: 1.5, timestamp: t0),
        GpxPoint(lat: 44.4210, lng: 26.1000, altitudeM: 331, speedMps: 1.5, timestamp: t0.add(const Duration(seconds: 60))),
        // 12-minute background pause + 600m jump across city blocks
        GpxPoint(lat: 44.4265, lng: 26.1000, altitudeM: 335, speedMps: 1.4, timestamp: t0.add(const Duration(minutes: 13))),
        GpxPoint(lat: 44.4275, lng: 26.1000, altitudeM: 336, speedMps: 1.5, timestamp: t0.add(const Duration(minutes: 14))),
      ];

      final segments = GpxLogic.splitTrackSegments(pts);
      expect(segments.length, 2);
      expect(segments[0].length, 2);
      expect(segments[1].length, 2);

      // Distance should only sum the two real ~111m segments (~0.22 km), NOT the 600m gap!
      final stats = GpxLogic.computeStats(pts);
      expect(stats.distanceKm, lessThan(0.30));
      expect(stats.maxSpeedKmh, lessThan(10.0));

      // XML should emit 2 distinct <trkseg> elements for clean Strava/map rendering
      final xml = GpxLogic.buildGpxXml(trackName: 'Gap Test', points: pts);
      expect('<trkseg>'.allMatches(xml).length, 2);
      expect('</trkseg>'.allMatches(xml).length, 2);
    });

    test('splits stale-point teleport jump (450m in 18s with 0 GPS speed) and prevents 89 km/h speed spike', () {
      final t0 = DateTime.utc(2026, 12, 25, 13, 0, 0);
      final pts = [
        GpxPoint(lat: 44.4200, lng: 26.1000, altitudeM: 330, speedMps: 0, timestamp: t0),
        GpxPoint(lat: 44.4200, lng: 26.1000, altitudeM: 330, speedMps: 0, timestamp: t0.add(const Duration(seconds: 10))),
        // 450m jump in 18s -> ~90 km/h implied while GPS speed is 0
        GpxPoint(lat: 44.42405, lng: 26.1000, altitudeM: 332, speedMps: 0, timestamp: t0.add(const Duration(seconds: 28))),
        GpxPoint(lat: 44.42430, lng: 26.1000, altitudeM: 332, speedMps: 1.4, timestamp: t0.add(const Duration(seconds: 45))),
      ];

      expect(GpxLogic.isSignalGap(pts[1], pts[2]), isTrue);
      expect(GpxLogic.splitTrackSegments(pts).length, 2);

      final stats = GpxLogic.computeStats(pts);
      expect(stats.maxSpeedKmh, lessThan(15.0));
      expect(stats.distanceKm, lessThan(0.10));
    });

    test('splitCoordinateSegments breaks saved polylines across >450m jumps', () {
      final coords = [
        (lat: 44.4200, lng: 26.1000),
        (lat: 44.4205, lng: 26.1000),
        // ~600m jump
        (lat: 44.4260, lng: 26.1000),
        (lat: 44.4265, lng: 26.1000),
      ];
      final segs = GpxLogic.splitCoordinateSegments(coords);
      expect(segs.length, 2);
      expect(segs[0].length, 2);
      expect(segs[1].length, 2);
    });
  });
}
