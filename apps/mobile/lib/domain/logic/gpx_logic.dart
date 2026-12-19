import 'dart:convert';
import 'dart:math' as math;

import '../models/camp_models.dart';
import '../models/tracking_models.dart';
import '../../core/constants/poiana_constants.dart';
import '../../core/l10n/app_strings.dart';

/// Strava-compatible GPX `<type>` activity options (including Walk/Run/Ride for off-snow testing).
enum GpxActivityType {
  alpineSki('AlpineSki', 'Schi alpin (Strava)', 'Alpine Ski (Strava)'),
  snowboard('Snowboard', 'Snowboard (Strava)', 'Snowboard (Strava)'),
  backcountrySki('BackcountrySki', 'Schi de tură (Strava)', 'Backcountry Ski (Strava)'),
  walk('Walk', 'Plimbare / Test', 'Walk / Test'),
  run('Run', 'Alergare / Test', 'Run / Test'),
  ride('Ride', 'Bicicletă / Test', 'Ride / Test');

  final String gpxTypeValue;
  final String labelRo;
  final String labelEn;

  const GpxActivityType(this.gpxTypeValue, this.labelRo, this.labelEn);

  String label(AppLang lang) => lang == AppLang.ro ? labelRo : labelEn;

  static GpxActivityType defaultForCamp(CampType campType) {
    switch (campType) {
      case CampType.adultSnowboard:
        return GpxActivityType.snowboard;
      case CampType.skiTouring:
        return GpxActivityType.backcountrySki;
      case CampType.adultSki:
      case CampType.adultMixed:
      case CampType.adolescents:
      case CampType.kids:
        return GpxActivityType.alpineSki;
    }
  }
}

class GpxPoint {
  final double lat;
  final double lng;
  final double altitudeM;
  final double speedMps;
  final double accuracyM;
  final DateTime timestamp;

  const GpxPoint({
    required this.lat,
    required this.lng,
    this.altitudeM = 0,
    this.speedMps = 0,
    this.accuracyM = 0,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
        'lat': lat,
        'lng': lng,
        'alt': altitudeM,
        'spd': speedMps,
        'acc': accuracyM,
        'ts': timestamp.toUtc().toIso8601String(),
      };

  factory GpxPoint.fromJson(Map<String, dynamic> j) => GpxPoint(
        lat: (j['lat'] as num).toDouble(),
        lng: (j['lng'] as num).toDouble(),
        altitudeM: (j['alt'] as num?)?.toDouble() ?? 0,
        speedMps: (j['spd'] as num?)?.toDouble() ?? 0,
        accuracyM: (j['acc'] as num?)?.toDouble() ?? 0,
        timestamp: DateTime.tryParse(j['ts'] as String? ?? '')?.toUtc() ??
            DateTime.now().toUtc(),
      );
}

enum GpxTrimReason {
  none,
  stationaryStart,
  stationaryEnd,
  stationaryBoth,
  leftPoianaResort,
  stationaryStartAndLeftResort,
}

class GpxTrimSuggestion {
  final int startIndex;
  final int endIndex;
  final GpxTrimReason reason;
  final int trimmedStartMinutes;
  final int trimmedEndMinutes;

  const GpxTrimSuggestion({
    required this.startIndex,
    required this.endIndex,
    this.reason = GpxTrimReason.none,
    this.trimmedStartMinutes = 0,
    this.trimmedEndMinutes = 0,
  });

  bool get hasSuggestion => reason != GpxTrimReason.none;

  String explanation(AppLang lang) {
    final isRo = lang == AppLang.ro;
    switch (reason) {
      case GpxTrimReason.none:
        return '';
      case GpxTrimReason.stationaryEnd:
        return isRo
            ? 'Am sugerat tăierea a ~$trimmedEndMinutes min de staționare la final.'
            : 'Suggested trimming ~$trimmedEndMinutes min of stationary time at the end.';
      case GpxTrimReason.stationaryStart:
        return isRo
            ? 'Am sugerat tăierea a ~$trimmedStartMinutes min de staționare la început.'
            : 'Suggested trimming ~$trimmedStartMinutes min of stationary time at the start.';
      case GpxTrimReason.stationaryBoth:
        return isRo
            ? 'Am sugerat tăierea staționării (~$trimmedStartMinutes min la start, ~$trimmedEndMinutes min la final).'
            : 'Suggested trimming stationary time (~$trimmedStartMinutes min start, ~$trimmedEndMinutes min end).';
      case GpxTrimReason.leftPoianaResort:
        return isRo
            ? 'Traseul a ieșit din Poiana Brașov — am sugerat tăierea drumului după stațiune (~$trimmedEndMinutes min).'
            : 'Track left Poiana Brașov — suggested trimming the segment after leaving the resort (~$trimmedEndMinutes min).';
      case GpxTrimReason.stationaryStartAndLeftResort:
        return isRo
            ? 'Am sugerat tăierea staționării de la start (~$trimmedStartMinutes min) și segmentul după ieșirea din Poiana Brașov.'
            : 'Suggested trimming start idle time (~$trimmedStartMinutes min) and segment after leaving Poiana Brașov.';
    }
  }
}

/// Pure geospatial, GPX 1.1 XML generation, geofencing, auto-trim, and WhatsApp alert formatting logic.
class GpxLogic {
  static const double _earthRadiusM = 6371000.0;

  /// Radius considered "stationary" (chalet / hotel / parking GPS drift).
  static const double kStationaryRadiusM = 35.0;

  /// Minimum stationary duration at start/end before suggesting a trim.
  static const Duration kStationaryTrimThreshold = Duration(minutes: 3);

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

  /// Automatically suggests trim start/end indices if the instructor forgot to stop
  /// recording (stationary at chalet/hotel/car >= 3 min, or drove outside Poiana Brașov
  /// after starting inside the resort). Works cleanly outside Poiana too (test walks/drives).
  static GpxTrimSuggestion suggestTrimRange(List<GpxPoint> points) {
    if (points.length < 4) {
      return GpxTrimSuggestion(
        startIndex: 0,
        endIndex: math.max(0, points.length - 1),
      );
    }

    int startIdx = 0;
    int endIdx = points.length - 1;
    bool leftResort = false;
    bool trimmedStart = false;
    bool trimmedEnd = false;

    // 1. If track started inside Poiana Brașov, detect sustained exit (> 4.2 km)
    final startedInPoiana =
        isInsidePoianaGeofence(points.first.lat, points.first.lng);
    if (startedInPoiana) {
      int consecutiveOutside = 0;
      for (int i = 1; i < points.length; i++) {
        if (!isInsidePoianaGeofence(points[i].lat, points[i].lng)) {
          consecutiveOutside++;
          if (consecutiveOutside >= 2) {
            final candidateEnd = i - consecutiveOutside;
            if (candidateEnd >= 1) {
              endIdx = candidateEnd;
              leftResort = true;
            }
            break;
          }
        } else {
          consecutiveOutside = 0;
        }
      }
    }

    // 2. Detect stationary tail at the end (e.g. sat at chalet/hotel >= 3 min within 35 m)
    if (endIdx >= 2) {
      final anchor = points[endIdx];
      int clusterStart = endIdx;
      for (int i = endIdx - 1; i >= 1; i--) {
        final dist = haversineMeters(
          points[i].lat,
          points[i].lng,
          anchor.lat,
          anchor.lng,
        );
        if (dist <= kStationaryRadiusM) {
          clusterStart = i;
        } else {
          break;
        }
      }
      final idleDuration = points[endIdx]
          .timestamp
          .difference(points[clusterStart].timestamp);
      if (idleDuration >= kStationaryTrimThreshold && clusterStart < endIdx) {
        endIdx = clusterStart;
        trimmedEnd = true;
      }
    }

    // 3. Detect stationary lead at the start (started recording early >= 3 min within 35 m)
    if (endIdx - startIdx >= 2) {
      final anchor = points[startIdx];
      int clusterEnd = startIdx;
      for (int i = startIdx + 1; i < endIdx; i++) {
        final dist = haversineMeters(
          points[i].lat,
          points[i].lng,
          anchor.lat,
          anchor.lng,
        );
        if (dist <= kStationaryRadiusM) {
          clusterEnd = i;
        } else {
          break;
        }
      }
      final idleDuration = points[clusterEnd]
          .timestamp
          .difference(points[startIdx].timestamp);
      if (idleDuration >= kStationaryTrimThreshold && clusterEnd > startIdx) {
        startIdx = clusterEnd;
        trimmedStart = true;
      }
    }

    // Safety: always keep at least 2 points
    if (endIdx <= startIdx) {
      return GpxTrimSuggestion(
        startIndex: 0,
        endIndex: points.length - 1,
      );
    }

    final trimmedStartMin = startIdx > 0
        ? math.max(
            1,
            points[startIdx].timestamp.difference(points.first.timestamp).inMinutes,
          )
        : 0;
    final trimmedEndMin = endIdx < points.length - 1
        ? math.max(
            1,
            points.last.timestamp.difference(points[endIdx].timestamp).inMinutes,
          )
        : 0;

    GpxTrimReason reason = GpxTrimReason.none;
    if (leftResort && trimmedStart) {
      reason = GpxTrimReason.stationaryStartAndLeftResort;
    } else if (leftResort) {
      reason = GpxTrimReason.leftPoianaResort;
    } else if (trimmedStart && trimmedEnd) {
      reason = GpxTrimReason.stationaryBoth;
    } else if (trimmedEnd) {
      reason = GpxTrimReason.stationaryEnd;
    } else if (trimmedStart) {
      reason = GpxTrimReason.stationaryStart;
    }

    return GpxTrimSuggestion(
      startIndex: startIdx,
      endIndex: endIdx,
      reason: reason,
      trimmedStartMinutes: trimmedStartMin,
      trimmedEndMinutes: trimmedEndMin,
    );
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

      if (prev.altitudeM != 0 && cur.altitudeM != 0) {
        final dAlt = cur.altitudeM - prev.altitudeM;
        if (dAlt < -1.5) {
          dropM += -dAlt;
        } else if (dAlt > 1.5) {
          ascentM += dAlt;
        }
      }

      double kmh = cur.speedMps * 3.6;
      if (kmh <= 0.1) {
        final dtSec =
            cur.timestamp.difference(prev.timestamp).inMilliseconds / 1000.0;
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
          out.add(
            (lat: (item[0] as num).toDouble(), lng: (item[1] as num).toDouble()),
          );
        }
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  /// Builds a Strava-compliant GPX 1.1 XML string (valid schema, metadata timestamp,
  /// activity `<type>`, clean optional `<ele>`, and strictly non-decreasing UTC timestamps).
  static String buildGpxXml({
    required String trackName,
    required List<GpxPoint> points,
    String activityType = 'AlpineSki',
  }) {
    final escapedName = trackName
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;');
    final startIso = points.isNotEmpty
        ? points.first.timestamp.toUtc().toIso8601String()
        : DateTime.now().toUtc().toIso8601String();

    final buf = StringBuffer();
    buf.writeln('<?xml version="1.0" encoding="UTF-8"?>');
    buf.writeln(
      '<gpx version="1.1" creator="PdF Points v2" '
      'xmlns="http://www.topografix.com/GPX/1/1" '
      'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" '
      'xsi:schemaLocation="http://www.topografix.com/GPX/1/1 http://www.topografix.com/GPX/1/1/gpx.xsd">',
    );
    buf.writeln('  <metadata>');
    buf.writeln('    <name>$escapedName</name>');
    buf.writeln('    <time>$startIso</time>');
    buf.writeln('  </metadata>');
    buf.writeln('  <trk>');
    buf.writeln('    <name>$escapedName</name>');
    buf.writeln('    <type>$activityType</type>');
    buf.writeln('    <trkseg>');
    DateTime? lastTime;
    for (final p in points) {
      var ts = p.timestamp.toUtc();
      if (lastTime != null && !ts.isAfter(lastTime)) {
        ts = lastTime.add(const Duration(seconds: 1));
      }
      lastTime = ts;
      final eleTag = (p.altitudeM.isFinite && p.altitudeM != 0)
          ? '<ele>${p.altitudeM.toStringAsFixed(1)}</ele>'
          : '';
      buf.writeln(
        '      <trkpt lat="${p.lat.toStringAsFixed(6)}" lon="${p.lng.toStringAsFixed(6)}">'
        '$eleTag'
        '<time>${ts.toIso8601String()}</time>'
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
    if (alert.participantName != null &&
        alert.participantName!.trim().isNotEmpty) {
      final grp = participant?.currentGroupName != null
          ? ' (${isRo ? 'Grupa' : 'Group'} ${participant!.currentGroupName})'
          : '';
      final phone = participant?.phone != null &&
              participant!.phone!.trim().isNotEmpty
          ? ' · Tel: ${participant.phone!.trim()}'
          : '';
      buf.writeln(
        '${isRo ? 'Participant' : 'Participant'}: ${alert.participantName}$grp$phone',
      );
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
