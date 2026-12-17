import 'dart:convert';
import 'dart:math' as math;

import '../models/camp_models.dart';
import '../models/tracking_models.dart';
import '../../core/constants/poiana_constants.dart';
import '../../core/l10n/app_strings.dart';

class GpxPoint {
  final double lat;
  final double lng;
  final double altitudeM;
  final double speedMps;
  final DateTime timestamp;

  const GpxPoint({
    required this.lat,
    required this.lng,
    this.altitudeM = 0,
    this.speedMps = 0,
    required this.timestamp,
  });
}

/// Pure geospatial, GPX 1.1 XML generation, geofencing, and WhatsApp alert formatting logic.
class GpxLogic {
  static const double _earthRadiusM = 6371000.0;

  /// Great-circle distance in meters between two WGS84 coordinates.
  static double haversineMeters(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    final dLat = _toRad(lat2 - lat1);
    final dLng = _toRad(lng2 - lng1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_toRad(lat1)) *
            math.cos(_toRad(lat2)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return _earthRadiusM * c;
  }

  static double _toRad(double deg) => deg * math.pi / 180.0;

  /// Returns true if coordinates fall inside the Poiana Brașov 4.2 km resort geofence.
  static bool isInsidePoianaGeofence(double lat, double lng) {
    return haversineMeters(
          lat,
          lng,
          kPoianaGeofenceLat,
          kPoianaGeofenceLng,
        ) <=
        kPoianaGeofenceRadiusMeters;
  }

  /// Computes distance, vertical drop, vertical ascent, max speed, and duration for a track.
  static GpxTrackStats computeStats(List<GpxPoint> points, {int liftCount = 0}) {
    if (points.length < 2) {
      return GpxTrackStats(liftCount: liftCount);
    }

    double distM = 0;
    double dropM = 0;
    double ascentM = 0;
    double maxKmh = 0;

    for (int i = 1; i < points.length; i++) {
      final prev = points[i - 1];
      final cur = points[i];
      final segM = haversineMeters(prev.lat, prev.lng, cur.lat, cur.lng);
      distM += segM;

      final dAlt = cur.altitudeM - prev.altitudeM;
      if (dAlt < -1.5) {
        dropM += -dAlt;
      } else if (dAlt > 1.5) {
        ascentM += dAlt;
      }

      double kmh = cur.speedMps * 3.6;
      if (kmh <= 0.1) {
        final dtSec = cur.timestamp.difference(prev.timestamp).inMilliseconds / 1000.0;
        if (dtSec > 0.5 && segM < 500) {
          kmh = (segM / dtSec) * 3.6;
        }
      }
      if (kmh > maxKmh && kmh < 140) {
        maxKmh = kmh;
      }
    }

    final durationMin =
        points.last.timestamp.difference(points.first.timestamp).inMinutes.abs();

    return GpxTrackStats(
      distanceKm: double.parse((distM / 1000.0).toStringAsFixed(2)),
      verticalDropM: double.parse(dropM.toStringAsFixed(0)),
      verticalAscentM: double.parse(ascentM.toStringAsFixed(0)),
      maxSpeedKmh: double.parse(maxKmh.toStringAsFixed(1)),
      durationMinutes: durationMin,
      liftCount: liftCount,
    );
  }

  /// Compact JSON-encoded coordinate array (5-decimal precision ~1.1m) for Firestore storage.
  static String encodePolyline(List<GpxPoint> points) {
    final compact = points
        .map((p) => [
              double.parse(p.lat.toStringAsFixed(5)),
              double.parse(p.lng.toStringAsFixed(5)),
            ])
        .toList();
    return jsonEncode(compact);
  }

  /// Decodes polyline stored in [GpxTrack.simplifiedPolyline] into (lat, lng) pairs.
  static List<({double lat, double lng})> decodePolyline(String raw) {
    if (raw.trim().isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final out = <({double lat, double lng})>[];
      for (final item in decoded) {
        if (item is List && item.length >= 2 && item[0] is num && item[1] is num) {
          out.add((lat: (item[0] as num).toDouble(), lng: (item[1] as num).toDouble()));
        }
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  /// Builds a standard GPX 1.1 XML string compatible with Strava, Garmin, and Komoot.
  static String buildGpxXml({
    required String trackName,
    required List<GpxPoint> points,
  }) {
    final escapedName = trackName
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;');
    final buf = StringBuffer();
    buf.writeln('<?xml version="1.0" encoding="UTF-8"?>');
    buf.writeln(
      '<gpx version="1.1" creator="PdF Points v2" xmlns="http://www.topografix.com/GPX/1/1">',
    );
    buf.writeln('  <trk>');
    buf.writeln('    <name>$escapedName</name>');
    buf.writeln('    <type>AlpineSki</type>');
    buf.writeln('    <trkseg>');
    for (final p in points) {
      buf.writeln(
        '      <trkpt lat="${p.lat.toStringAsFixed(6)}" lon="${p.lng.toStringAsFixed(6)}">'
        '<ele>${p.altitudeM.toStringAsFixed(1)}</ele>'
        '<time>${p.timestamp.toUtc().toIso8601String()}</time>'
        '</trkpt>',
      );
    }
    buf.writeln('    </trkseg>');
    buf.writeln('  </trk>');
    buf.writeln('</gpx>');
    return buf.toString();
  }

  /// Formats a crisp WhatsApp-ready alert message with optional student info + Google Maps pin.
  static String formatAlertWhatsAppMessage({
    required CampAlert alert,
    Participant? participant,
    required String campName,
    required AppLang lang,
  }) {
    final isRo = lang == AppLang.ro;
    String title;
    switch (alert.type) {
      case AlertType.lostParticipant:
        title = isRo ? '⚠️ PARTICIPANT RĂTĂCIT' : '⚠️ LOST PARTICIPANT';
      case AlertType.emergency:
        title = isRo ? '🚨 URGENȚĂ / ACCIDENTARE' : '🚨 EMERGENCY / INJURY';
      case AlertType.lowPoints:
        title = isRo ? '💳 FĂRĂ PUNCTE PE CARTELĂ' : '💳 OUT OF CARD POINTS';
      case AlertType.meetup:
        title = isRo ? '📍 ÎNTÂLNIRE PE PÂRTIE' : '📍 ON-SLOPE MEETUP';
    }

    final buf = StringBuffer();
    buf.writeln('$title — $campName');
    buf.writeln('${isRo ? 'Instructor' : 'Instructor'}: ${alert.createdByName}');
    if (alert.participantName != null && alert.participantName!.trim().isNotEmpty) {
      final grp = participant?.currentGroupName != null
          ? ' (${isRo ? 'Grupa' : 'Group'} ${participant!.currentGroupName})'
          : '';
      final phone = participant?.phone != null && participant!.phone!.trim().isNotEmpty
          ? ' · Tel: ${participant.phone!.trim()}'
          : '';
      buf.writeln('${isRo ? 'Participant' : 'Participant'}: ${alert.participantName}$grp$phone');
    }
    if (alert.message.trim().isNotEmpty) {
      buf.writeln('${isRo ? 'Detalii' : 'Details'}: ${alert.message.trim()}');
    }
    if (alert.lat != null && alert.lng != null) {
      buf.writeln(
        '${isRo ? 'Locație' : 'Location'}: https://maps.google.com/?q=${alert.lat!.toStringAsFixed(5)},${alert.lng!.toStringAsFixed(5)}',
      );
    }
    return buf.toString().trimRight();
  }
}
