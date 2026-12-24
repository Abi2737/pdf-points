import '../logic/poiana_geo_corridors.dart';

/// Kind of curated Poiana Brașov landmark / meeting point.
enum PoianaLandmarkKind {
  peak,
  chalet,
  lake,
  rescue,
  parking;

  static PoianaLandmarkKind fromRaw(String? raw) {
    switch (raw) {
      case 'peak':
        return PoianaLandmarkKind.peak;
      case 'lake':
        return PoianaLandmarkKind.lake;
      case 'rescue':
        return PoianaLandmarkKind.rescue;
      case 'parking':
        return PoianaLandmarkKind.parking;
      default:
        return PoianaLandmarkKind.chalet;
    }
  }
}

/// Kind of ski lift / aerialway installation.
enum PoianaLiftKind {
  cableCar,
  gondola,
  chairLift,
  platter;

  static PoianaLiftKind fromRaw(String? raw) {
    switch (raw) {
      case 'cable_car':
        return PoianaLiftKind.cableCar;
      case 'gondola':
        return PoianaLiftKind.gondola;
      case 'chair_lift':
        return PoianaLiftKind.chairLift;
      default:
        return PoianaLiftKind.platter;
    }
  }
}

/// Full OpenStreetMap polyline geometry for a Poiana Brașov ski piste.
class PoianaPisteGeometry {
  final String id;
  final String name;
  final PisteDifficulty difficulty;
  final int lengthM;
  final int verticalDropM;
  final List<List<GeoCoord>> segments;

  const PoianaPisteGeometry({
    required this.id,
    required this.name,
    required this.difficulty,
    required this.lengthM,
    required this.verticalDropM,
    required this.segments,
  });

  List<GeoCoord> get allPoints => [for (final s in segments) ...s];

  /// Highest point in Poiana Brașov (southernmost latitude = top of Postăvarul).
  GeoCoord? get topPoint {
    final pts = allPoints;
    if (pts.isEmpty) return null;
    return pts.reduce((a, b) => a.lat < b.lat ? a : b);
  }

  /// Lowest point in Poiana Brașov (northernmost latitude = resort base).
  GeoCoord? get bottomPoint {
    final pts = allPoints;
    if (pts.isEmpty) return null;
    return pts.reduce((a, b) => a.lat > b.lat ? a : b);
  }

  GeoCoord? get labelAnchor {
    if (segments.isEmpty) return null;
    if (id == 'lupului') {
      // Anchor on the eastern main flank so Lupului never collides with Drumul Roșu
      final pts = allPoints;
      if (pts.isNotEmpty) {
        return pts.reduce((a, b) => a.lng < b.lng ? a : b);
      }
    }
    final longest = segments.reduce((a, b) => a.length >= b.length ? a : b);
    if (longest.isEmpty) return null;
    return longest[longest.length ~/ 2];
  }

  factory PoianaPisteGeometry.fromJson(Map<String, dynamic> json) {
    final diffRaw = (json['difficulty'] as String? ?? 'blue').toLowerCase();
    final diff = switch (diffRaw) {
      'red' => PisteDifficulty.red,
      'black' => PisteDifficulty.black,
      _ => PisteDifficulty.blue,
    };
    final rawSegments = (json['segments'] as List<dynamic>? ?? const []);
    final segments = rawSegments.map((seg) {
      final list = seg as List<dynamic>;
      return list.map((pt) {
        final pair = pt as List<dynamic>;
        return GeoCoord(
          (pair[0] as num).toDouble(),
          (pair[1] as num).toDouble(),
        );
      }).toList(growable: false);
    }).toList(growable: false);

    return PoianaPisteGeometry(
      id: json['id'] as String,
      name: json['name'] as String,
      difficulty: diff,
      lengthM: (json['lengthM'] as num?)?.toInt() ?? 0,
      verticalDropM: (json['verticalDropM'] as num?)?.toInt() ?? 0,
      segments: segments,
    );
  }
}

/// Full OpenStreetMap line geometry for a Poiana Brașov ski lift (`A`–`J`).
class PoianaLiftGeometry {
  final String id;
  final String code;
  final String name;
  final PoianaLiftKind kind;
  final List<GeoCoord> points;

  const PoianaLiftGeometry({
    required this.id,
    required this.code,
    required this.name,
    required this.kind,
    required this.points,
  });

  GeoCoord? get bottomPoint => points.isEmpty ? null : points.first;
  GeoCoord? get topPoint => points.isEmpty ? null : points.last;

  GeoCoord? get midpoint {
    if (points.isEmpty) return null;
    if (points.length == 2) {
      return GeoCoord(
        (points.first.lat + points.last.lat) / 2,
        (points.first.lng + points.last.lng) / 2,
      );
    }
    return points[points.length ~/ 2];
  }

  factory PoianaLiftGeometry.fromJson(Map<String, dynamic> json) {
    final rawPts = (json['points'] as List<dynamic>? ?? const []);
    final pts = rawPts.map((pt) {
      final pair = pt as List<dynamic>;
      return GeoCoord(
        (pair[0] as num).toDouble(),
        (pair[1] as num).toDouble(),
      );
    }).toList(growable: false);
    return PoianaLiftGeometry(
      id: json['id'] as String,
      code: json['code'] as String,
      name: json['name'] as String,
      kind: PoianaLiftKind.fromRaw(json['kind'] as String?),
      points: pts,
    );
  }
}

/// Curated Poiana Brașov alpine landmark or instructor meeting point.
class PoianaLandmark {
  final String id;
  final String name;
  final PoianaLandmarkKind kind;
  final GeoCoord coord;
  final bool isMeetingPoint;

  const PoianaLandmark({
    required this.id,
    required this.name,
    required this.kind,
    required this.coord,
    required this.isMeetingPoint,
  });

  factory PoianaLandmark.fromJson(Map<String, dynamic> json) {
    return PoianaLandmark(
      id: json['id'] as String,
      name: json['name'] as String,
      kind: PoianaLandmarkKind.fromRaw(json['kind'] as String?),
      coord: GeoCoord(
        (json['lat'] as num).toDouble(),
        (json['lng'] as num).toDouble(),
      ),
      isMeetingPoint: json['isMeetingPoint'] as bool? ?? false,
    );
  }
}

/// Complete offline dataset for the Poiana Brașov interactive ski map.
class PoianaSkiMapData {
  final List<PoianaPisteGeometry> pistes;
  final List<PoianaLiftGeometry> lifts;
  final List<PoianaLandmark> landmarks;

  const PoianaSkiMapData({
    this.pistes = const [],
    this.lifts = const [],
    this.landmarks = const [],
  });

  PoianaPisteGeometry? pisteById(String id) =>
      pistes.where((p) => p.id == id).firstOrNull;

  PoianaLiftGeometry? liftById(String id) =>
      lifts.where((l) => l.id == id).firstOrNull;

  PoianaLandmark? landmarkById(String id) =>
      landmarks.where((lm) => lm.id == id).firstOrNull;

  factory PoianaSkiMapData.fromJson(Map<String, dynamic> json) {
    return PoianaSkiMapData(
      pistes: (json['pistes'] as List<dynamic>? ?? const [])
          .map((e) => PoianaPisteGeometry.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      lifts: (json['lifts'] as List<dynamic>? ?? const [])
          .map((e) => PoianaLiftGeometry.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      landmarks: (json['landmarks'] as List<dynamic>? ?? const [])
          .map((e) => PoianaLandmark.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }
}

enum PoianaSelectionKind {
  piste,
  lift,
  landmark,
}

/// Identifies the currently highlighted piste, lift, or meeting point on the map.
class PoianaMapSelection {
  final PoianaSelectionKind kind;
  final String id;

  const PoianaMapSelection({required this.kind, required this.id});

  const PoianaMapSelection.piste(String id)
      : this(kind: PoianaSelectionKind.piste, id: id);

  const PoianaMapSelection.lift(String id)
      : this(kind: PoianaSelectionKind.lift, id: id);

  const PoianaMapSelection.landmark(String id)
      : this(kind: PoianaSelectionKind.landmark, id: id);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PoianaMapSelection && kind == other.kind && id == other.id;

  @override
  int get hashCode => Object.hash(kind, id);
}
