import 'poiana_geo_corridors.dart';

enum GpxSegmentKind { ascent, descent }

class GpxTrackSegment {
  final GpxSegmentKind kind;
  final int startIndex;
  final int endIndex;
  final DateTime startedAt;
  final DateTime endedAt;
  final double elevationDeltaM;
  final double distanceM;

  const GpxTrackSegment({
    required this.kind,
    required this.startIndex,
    required this.endIndex,
    required this.startedAt,
    required this.endedAt,
    required this.elevationDeltaM,
    required this.distanceM,
  });
}

class DetectedPisteRun {
  final String pisteId;
  final String pisteName;
  final PisteDifficulty difficulty;
  final DateTime startedAt;
  final DateTime endedAt;
  final double verticalDropM;
  final double distanceM;

  const DetectedPisteRun({
    required this.pisteId,
    required this.pisteName,
    required this.difficulty,
    required this.startedAt,
    required this.endedAt,
    required this.verticalDropM,
    required this.distanceM,
  });
}

class DetectedGpxLift {
  final String liftId;
  final String liftName;
  final DateTime startedAt;
  final DateTime endedAt;
  final double verticalGainM;
  final bool matchedManualEvent;

  const DetectedGpxLift({
    required this.liftId,
    required this.liftName,
    required this.startedAt,
    required this.endedAt,
    required this.verticalGainM,
    required this.matchedManualEvent,
  });

  String get formattedLocalTime {
    final local = startedAt.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }
}

class GpxAnalysisResult {
  final List<GpxTrackSegment> segments;
  final List<DetectedPisteRun> detectedRuns;
  final List<DetectedGpxLift> detectedLifts;

  const GpxAnalysisResult({
    this.segments = const [],
    this.detectedRuns = const [],
    this.detectedLifts = const [],
  });

  /// Unique piste names descended in chronological order.
  List<String> get detectedPistes {
    final seen = <String>{};
    final out = <String>[];
    for (final r in detectedRuns) {
      if (seen.add(r.pisteName)) out.add(r.pisteName);
    }
    return out;
  }

  /// Detected lifts that were NOT matched by any manual [LiftEvent] within ±5 min.
  List<DetectedGpxLift> get missedLifts =>
      detectedLifts.where((l) => !l.matchedManualEvent).toList();

  bool get hasInsights => detectedRuns.isNotEmpty || missedLifts.isNotEmpty;
}
