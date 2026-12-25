import 'dart:convert';
import 'dart:math' as math;

import '../../core/constants/poiana_constants.dart';
import '../models/tracking_models.dart';
import 'gpx_types.dart';

export 'gpx_types.dart';

/// Pure geospatial, GPX 1.1 XML generation, geofencing, auto-trim, and WhatsApp alert formatting logic.
class GpxLogic {
  static const double _earthRadiusM = 6371000.0;

  /// Radius considered "stationary" (chalet / hotel / parking GPS drift).
  static const double kStationaryRadiusM = 35.0;

  /// Minimum stationary duration at start/end before suggesting a trim.
  static const Duration kStationaryTrimThreshold = Duration(minutes: 3);

  /// Minimum silence + movement threshold that indicates a real GPS dropout
  /// (e.g., background pause, indoor shelter, or tunnel) rather than normal skiing.
  static const Duration kSignalGapDuration = Duration(minutes: 4);
  static const double kSignalGapDistanceM = 120.0;
  static const double kMaxPlausibleSpeedKmh = 140.0;

  /// Returns true when the jump from [prev] to [cur] represents a GPS recording
  /// gap or impossible teleport rather than continuous movement.
  static bool isSignalGap(GpxPoint prev, GpxPoint cur) {
    final segM = haversineMeters(prev.lat, prev.lng, cur.lat, cur.lng);
    if (segM < 50.0) return false;
    final dtSec =
        cur.timestamp.difference(prev.timestamp).inMilliseconds / 1000.0;
    if (dtSec >= kSignalGapDuration.inSeconds && segM >= kSignalGapDistanceM) {
      return true;
    }
    if (dtSec <= 0) return segM >= 150.0;
    final impliedKmh = (segM / dtSec) * 3.6;
    if (segM >= 150.0 && impliedKmh > kMaxPlausibleSpeedKmh) return true;
    // Catches stale-point teleports (e.g. >200m jump at >70 km/h while GPS reports walking/idle).
    if (segM >= 200.0 && impliedKmh > 70.0 && cur.speedMps < 3.0) return true;
    return false;
  }

  /// Splits [points] into contiguous track segments separated at GPS dropouts
  /// so neither GPX export nor map polylines draw straight lines across gaps.
  static List<List<GpxPoint>> splitTrackSegments(List<GpxPoint> points) {
    if (points.isEmpty) return const [];
    final segments = <List<GpxPoint>>[];
    var current = <GpxPoint>[points.first];
    for (int i = 1; i < points.length; i++) {
      if (isSignalGap(points[i - 1], points[i])) {
        segments.add(current);
        current = <GpxPoint>[points[i]];
      } else {
        current.add(points[i]);
      }
    }
    if (current.isNotEmpty) segments.add(current);
    return segments;
  }

  /// Splits decoded map coordinates when a single step jumps farther than
  /// [maxJumpMeters], preventing straight-line artifacts on saved polylines.
  static List<List<({double lat, double lng})>> splitCoordinateSegments(
    List<({double lat, double lng})> coords, {
    double maxJumpMeters = 450.0,
  }) {
    if (coords.isEmpty) return const [];
    final segments = <List<({double lat, double lng})>>[];
    var current = <({double lat, double lng})>[coords.first];
    for (int i = 1; i < coords.length; i++) {
      final prev = coords[i - 1];
      final cur = coords[i];
      if (haversineMeters(prev.lat, prev.lng, cur.lat, cur.lng) > maxJumpMeters) {
        segments.add(current);
        current = [cur];
      } else {
        current.add(cur);
      }
    }
    if (current.isNotEmpty) segments.add(current);
    return segments;
  }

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
      if (isSignalGap(prev, cur)) continue;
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
        if (dtSec >= 1.5 && segM < 250) {
          kmh = (segM / dtSec) * 3.6;
        }
      }
      if (kmh > maxKmh && kmh < kMaxPlausibleSpeedKmh) {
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
    final segments = splitTrackSegments(points);
    DateTime? lastTime;
    for (final seg in segments) {
      buf.writeln('    <trkseg>');
      for (final p in seg) {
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
    }
    if (segments.isEmpty) {
      buf.writeln('    <trkseg>');
      buf.writeln('    </trkseg>');
    }
    buf.writeln('  </trk>');
    buf.writeln('</gpx>');
    return buf.toString();
  }
}
