import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_points/core/constants/poiana_constants.dart';
import 'package:pdf_points/core/l10n/app_strings.dart';
import 'package:pdf_points/domain/logic/gpx_logic.dart';
import 'package:pdf_points/domain/models/camp_models.dart';
import 'package:pdf_points/domain/models/tracking_models.dart';

void main() {
  group('GpxLogic geospatial & geofence', () {
    test('detects points inside vs outside Poiana Brașov 4.2 km geofence', () {
      // Cabana Postăvarul (inside Poiana ski area)
      expect(GpxLogic.isInsidePoianaGeofence(45.5701, 25.5673), isTrue);
      // Telecabina / Telegondola base
      expect(
        GpxLogic.isInsidePoianaGeofence(kPoianaGeofenceLat, kPoianaGeofenceLng),
        isTrue,
      );
      // Brașov city center (~7.5 km away -> outside resort geofence)
      expect(GpxLogic.isInsidePoianaGeofence(45.6427, 25.5887), isFalse);
      // Sinaia (~30 km away -> outside)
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
          speedMps: 11.5, // 41.4 km/h
          timestamp: t0.add(const Duration(minutes: 2)),
        ),
        GpxPoint(
          lat: 45.5820,
          lng: 25.5610,
          altitudeM: 1250,
          speedMps: 13.0, // 46.8 km/h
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

    test('builds valid GPX 1.1 XML compatible with Strava', () {
      final t0 = DateTime.utc(2027, 1, 14, 9, 30, 0);
      final xml = GpxLogic.buildGpxXml(
        trackName: 'Poiana & Drumul Roșu <Zi 1>',
        points: [
          GpxPoint(lat: 45.5701, lng: 25.5673, altitudeM: 1604.2, timestamp: t0),
          GpxPoint(
            lat: 45.5815,
            lng: 25.5665,
            altitudeM: 1340.0,
            timestamp: t0.add(const Duration(minutes: 4)),
          ),
        ],
      );

      expect(xml, contains('<gpx version="1.1"'));
      expect(xml, contains('<name>Poiana &amp; Drumul Roșu &lt;Zi 1&gt;</name>'));
      expect(xml, contains('<type>AlpineSki</type>'));
      expect(xml, contains('<trkpt lat="45.570100" lon="25.567300"><ele>1604.2</ele>'));
      expect(xml, contains('2027-01-14T09:30:00.000Z'));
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

      final msg = GpxLogic.formatAlertWhatsAppMessage(
        alert: alert,
        participant: student,
        campName: 'Schi Adulți 1',
        lang: AppLang.ro,
      );

      expect(msg, contains('PARTICIPANT RĂTĂCIT'));
      expect(msg, contains('Schi Adulți 1'));
      expect(msg, contains('Andrei Popescu (Grupa Alex) · Tel: 0722111222'));
      expect(msg, contains('A coborât pe Lupului din greșeală'));
      expect(msg, contains('https://maps.google.com/?q=45.57452,25.56811'));
    });
  });
}
