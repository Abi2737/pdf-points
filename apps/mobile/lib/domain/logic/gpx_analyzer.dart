import 'dart:math' as math;

import '../models/lift_models.dart';
import 'gpx_analysis_models.dart';
import 'gpx_logic.dart';
import 'poiana_geo_corridors.dart';

export 'gpx_analysis_models.dart';
export 'poiana_geo_corridors.dart';

/// Pure-Dart GPX analyzer for Poiana Brașov:
/// 1. Segments tracks into sustained ascents (lifts) and descents (runs).
/// 2. Matches descents to Poiana Brașov piste corridors.
/// 3. Matches ascents to Poiana lifts and cross-checks (±5 min) against manual
///    [LiftEvent] entries to surface 1-tap missed-lift suggestions.
class GpxAnalyzer {
  static const double kMinSegmentElevationM = 20.0;
  static const double kMaxLiftStationAvgErrorM = 320.0;
  static const double kMaxPisteCorridorMeanDistanceM = 240.0;
  static const Duration kDefaultLiftMatchWindow = Duration(minutes: 5);

  static GpxAnalysisResult analyze({
    required List<GpxPoint> points,
    List<LiftEvent> manualLiftEvents = const [],
    Duration matchWindow = kDefaultLiftMatchWindow,
  }) {
    if (points.length < 3) return const GpxAnalysisResult();

    final segments = segmentTrack(points);
    if (segments.isEmpty) return const GpxAnalysisResult();

    final activeManual = manualLiftEvents.where((e) => !e.deleted).toList();
    final detectedRuns = <DetectedPisteRun>[];
    final detectedLifts = <DetectedGpxLift>[];

    for (final seg in segments) {
      final slice = points.sublist(seg.startIndex, seg.endIndex + 1);
      if (seg.kind == GpxSegmentKind.ascent) {
        final lift = _matchLiftCorridor(slice, seg.elevationDeltaM);
        if (lift != null) {
          final matched = _hasMatchingManualLift(
            lift: lift,
            startedAt: seg.startedAt,
            endedAt: seg.endedAt,
            manualEvents: activeManual,
            window: matchWindow,
          );
          detectedLifts.add(
            DetectedGpxLift(
              liftId: lift.liftId,
              liftName: lift.liftName,
              startedAt: seg.startedAt,
              endedAt: seg.endedAt,
              verticalGainM: seg.elevationDeltaM,
              matchedManualEvent: matched,
            ),
          );
        }
      } else {
        final piste = _matchPisteCorridor(slice);
        if (piste != null) {
          detectedRuns.add(
            DetectedPisteRun(
              pisteId: piste.id,
              pisteName: piste.name,
              difficulty: piste.difficulty,
              startedAt: seg.startedAt,
              endedAt: seg.endedAt,
              verticalDropM: seg.elevationDeltaM.abs(),
              distanceM: seg.distanceM,
            ),
          );
        }
      }
    }

    return GpxAnalysisResult(
      segments: segments,
      detectedRuns: detectedRuns,
      detectedLifts: detectedLifts,
    );
  }

  /// Splits [points] into alternating ascent and descent segments using smoothed
  /// altitude hysteresis (ignoring tiny GPS altitude ripples < 12 m).
  static List<GpxTrackSegment> segmentTrack(List<GpxPoint> points) {
    if (points.length < 3) return const [];
    final hasAltitude = points.any((p) => p.altitudeM != 0);
    if (!hasAltitude) return const [];

    // 3-point moving average to remove single-sample barometer/GPS spikes
    final smoothed = List<double>.generate(points.length, (i) {
      final lo = math.max(0, i - 1);
      final hi = math.min(points.length - 1, i + 1);
      double sum = 0;
      for (int j = lo; j <= hi; j++) {
        sum += points[j].altitudeM;
      }
      return sum / (hi - lo + 1);
    });

    const double reversalHysteresisM = 12.0;
    final raw = <({GpxSegmentKind kind, int start, int end})>[];

    GpxSegmentKind? currentKind;
    int segStart = 0;
    int extremeIdx = 0;
    double extremeAlt = smoothed[0];

    for (int i = 1; i < smoothed.length; i++) {
      final alt = smoothed[i];
      if (currentKind == null) {
        if (alt - extremeAlt >= reversalHysteresisM) {
          currentKind = GpxSegmentKind.ascent;
          extremeAlt = alt;
          extremeIdx = i;
        } else if (extremeAlt - alt >= reversalHysteresisM) {
          currentKind = GpxSegmentKind.descent;
          extremeAlt = alt;
          extremeIdx = i;
        }
        continue;
      }

      if (currentKind == GpxSegmentKind.ascent) {
        if (alt > extremeAlt) {
          extremeAlt = alt;
          extremeIdx = i;
        } else if (extremeAlt - alt >= reversalHysteresisM) {
          raw.add((kind: GpxSegmentKind.ascent, start: segStart, end: extremeIdx));
          segStart = extremeIdx;
          currentKind = GpxSegmentKind.descent;
          extremeAlt = alt;
          extremeIdx = i;
        }
      } else {
        if (alt < extremeAlt) {
          extremeAlt = alt;
          extremeIdx = i;
        } else if (alt - extremeAlt >= reversalHysteresisM) {
          raw.add((kind: GpxSegmentKind.descent, start: segStart, end: extremeIdx));
          segStart = extremeIdx;
          currentKind = GpxSegmentKind.ascent;
          extremeAlt = alt;
          extremeIdx = i;
        }
      }
    }

    if (currentKind != null && extremeIdx > segStart) {
      raw.add((kind: currentKind, start: segStart, end: extremeIdx));
    }

    final segments = <GpxTrackSegment>[];
    for (final s in raw) {
      // Trim leading flat plateau points (e.g., gliding from piste end to lift base)
      int trimmedStart = s.start;
      final baseAlt = points[s.start].altitudeM;
      while (trimmedStart + 1 < s.end) {
        final nextDelta = points[trimmedStart + 1].altitudeM - baseAlt;
        final isStillFlat = s.kind == GpxSegmentKind.ascent
            ? nextDelta <= 2.0
            : nextDelta >= -2.0;
        if (!isStillFlat) break;
        trimmedStart++;
      }

      final deltaAlt = points[s.end].altitudeM - points[trimmedStart].altitudeM;
      if (deltaAlt.abs() < kMinSegmentElevationM) continue;
      double dist = 0;
      for (int i = trimmedStart + 1; i <= s.end; i++) {
        dist += GpxLogic.haversineMeters(
          points[i - 1].lat,
          points[i - 1].lng,
          points[i].lat,
          points[i].lng,
        );
      }
      segments.add(
        GpxTrackSegment(
          kind: s.kind,
          startIndex: trimmedStart,
          endIndex: s.end,
          startedAt: points[trimmedStart].timestamp,
          endedAt: points[s.end].timestamp,
          elevationDeltaM: deltaAlt,
          distanceM: dist,
        ),
      );
    }
    return segments;
  }

  static PoianaLiftCorridor? _matchLiftCorridor(
    List<GpxPoint> ascentPoints,
    double verticalGainM,
  ) {
    if (ascentPoints.length < 2) return null;
    final start = ascentPoints.first;
    final end = ascentPoints.last;
    PoianaLiftCorridor? best;
    double bestScore = double.infinity;

    for (final lift in kPoianaLiftCorridors) {
      if (verticalGainM < lift.minVerticalGainM * 0.6) continue;
      final dStart = GpxLogic.haversineMeters(
        start.lat,
        start.lng,
        lift.bottom.lat,
        lift.bottom.lng,
      );
      final dEnd = GpxLogic.haversineMeters(
        end.lat,
        end.lng,
        lift.top.lat,
        lift.top.lng,
      );
      final avgErr = (dStart + dEnd) / 2.0;
      if (avgErr <= kMaxLiftStationAvgErrorM && avgErr < bestScore) {
        bestScore = avgErr;
        best = lift;
      }
    }
    return best;
  }

  static bool _hasMatchingManualLift({
    required PoianaLiftCorridor lift,
    required DateTime startedAt,
    required DateTime endedAt,
    required List<LiftEvent> manualEvents,
    required Duration window,
  }) {
    final earliest = startedAt.toUtc().subtract(window);
    final latest = endedAt.toUtc().add(window);
    for (final ev in manualEvents) {
      final sameLift = ev.liftId == lift.liftId ||
          ev.liftName.toLowerCase().contains(
                lift.liftName.split('(').first.trim().toLowerCase(),
              );
      if (!sameLift) continue;
      final ts = DateTime.tryParse(ev.timestamp)?.toUtc();
      if (ts == null) continue;
      if (!ts.isBefore(earliest) && !ts.isAfter(latest)) {
        return true;
      }
    }
    return false;
  }

  static PoianaPisteCorridor? _matchPisteCorridor(List<GpxPoint> runPoints) {
    if (runPoints.length < 2) return null;
    PoianaPisteCorridor? best;
    double bestMeanDist = double.infinity;

    for (final piste in kPoianaPisteCorridors) {
      double sumDist = 0;
      for (final p in runPoints) {
        sumDist += _pointToPolylineMeters(p.lat, p.lng, piste.centerline);
      }
      final meanDist = sumDist / runPoints.length;
      if (meanDist <= kMaxPisteCorridorMeanDistanceM &&
          meanDist < bestMeanDist) {
        bestMeanDist = meanDist;
        best = piste;
      }
    }
    return best;
  }

  static double _pointToPolylineMeters(
    double lat,
    double lng,
    List<GeoCoord> line,
  ) {
    if (line.isEmpty) return double.infinity;
    if (line.length == 1) {
      return GpxLogic.haversineMeters(lat, lng, line.first.lat, line.first.lng);
    }
    double best = double.infinity;
    for (int i = 0; i < line.length - 1; i++) {
      final d = _pointToSegmentMeters(lat, lng, line[i], line[i + 1]);
      if (d < best) best = d;
    }
    return best;
  }

  /// Local equirectangular projection (accurate to < 0.2% over Poiana's ~4 km span).
  static double _pointToSegmentMeters(
    double lat,
    double lng,
    GeoCoord a,
    GeoCoord b,
  ) {
    const double metersPerDegLat = 111320.0;
    final cosLat = math.cos(lat * math.pi / 180.0);
    final metersPerDegLng = 111320.0 * cosLat;

    final ax = (a.lng - lng) * metersPerDegLng;
    final ay = (a.lat - lat) * metersPerDegLat;
    final bx = (b.lng - lng) * metersPerDegLng;
    final by = (b.lat - lat) * metersPerDegLat;

    final dx = bx - ax;
    final dy = by - ay;
    final lenSq = dx * dx + dy * dy;
    if (lenSq <= 1e-6) {
      return math.sqrt(ax * ax + ay * ay);
    }
    final t = (-(ax * dx + ay * dy) / lenSq).clamp(0.0, 1.0);
    final projX = ax + t * dx;
    final projY = ay + t * dy;
    return math.sqrt(projX * projX + projY * projY);
  }
}
