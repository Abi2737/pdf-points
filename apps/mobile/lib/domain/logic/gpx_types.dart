import '../models/camp_models.dart';

/// Strava-compatible GPX `<type>` activity options (including Walk/Run/Ride for off-snow testing).
enum GpxActivityType {
  alpineSki('AlpineSki'),
  snowboard('Snowboard'),
  backcountrySki('BackcountrySki'),
  walk('Walk'),
  run('Run'),
  ride('Ride');

  final String gpxTypeValue;

  const GpxActivityType(this.gpxTypeValue);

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
}
