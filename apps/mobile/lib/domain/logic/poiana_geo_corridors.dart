/// Pure-Dart geospatial reference corridors for Poiana Brașov & Postăvarul
/// pistes and lifts used by [GpxAnalyzer].
class GeoCoord {
  final double lat;
  final double lng;

  const GeoCoord(this.lat, this.lng);
}

enum PisteDifficulty {
  blue,
  red,
  black,
}

class PoianaPisteCorridor {
  final String id;
  final String name;
  final PisteDifficulty difficulty;
  final List<GeoCoord> centerline;

  const PoianaPisteCorridor({
    required this.id,
    required this.name,
    required this.difficulty,
    required this.centerline,
  });
}

class PoianaLiftCorridor {
  final String liftId;
  final String liftName;
  final GeoCoord bottom;
  final GeoCoord top;
  final double minVerticalGainM;

  const PoianaLiftCorridor({
    required this.liftId,
    required this.liftName,
    required this.bottom,
    required this.top,
    this.minVerticalGainM = 25,
  });
}

/// Major Poiana Brașov / Masivul Postăvarul ski pistes.
const List<PoianaPisteCorridor> kPoianaPisteCorridors = [
  PoianaPisteCorridor(
    id: 'drumul-rosu',
    name: 'Drumul Roșu',
    difficulty: PisteDifficulty.blue,
    centerline: [
      GeoCoord(45.5695, 25.5655),
      GeoCoord(45.5735, 25.5570),
      GeoCoord(45.5795, 25.5500),
      GeoCoord(45.5845, 25.5515),
      GeoCoord(45.5882, 25.5542),
    ],
  ),
  PoianaPisteCorridor(
    id: 'sulinar',
    name: 'Sulinar',
    difficulty: PisteDifficulty.red,
    centerline: [
      GeoCoord(45.5720, 25.5610),
      GeoCoord(45.5768, 25.5582),
      GeoCoord(45.5815, 25.5572),
      GeoCoord(45.5878, 25.5558),
    ],
  ),
  PoianaPisteCorridor(
    id: 'lupului',
    name: 'Lupului',
    difficulty: PisteDifficulty.black,
    centerline: [
      GeoCoord(45.5702, 25.5635),
      GeoCoord(45.5742, 25.5522),
      GeoCoord(45.5782, 25.5462),
      GeoCoord(45.5825, 25.5450),
      GeoCoord(45.5865, 25.5442),
    ],
  ),
  PoianaPisteCorridor(
    id: 'kanzel',
    name: 'Kanzel',
    difficulty: PisteDifficulty.black,
    centerline: [
      GeoCoord(45.5712, 25.5632),
      GeoCoord(45.5742, 25.5618),
      GeoCoord(45.5775, 25.5602),
      GeoCoord(45.5820, 25.5585),
    ],
  ),
  PoianaPisteCorridor(
    id: 'ruia',
    name: 'Ruia',
    difficulty: PisteDifficulty.black,
    centerline: [
      GeoCoord(45.5700, 25.5648),
      GeoCoord(45.5732, 25.5615),
      GeoCoord(45.5762, 25.5575),
      GeoCoord(45.5788, 25.5535),
    ],
  ),
  PoianaPisteCorridor(
    id: 'subteleferic',
    name: 'Subteleferic',
    difficulty: PisteDifficulty.black,
    centerline: [
      GeoCoord(45.5725, 25.5645),
      GeoCoord(45.5775, 25.5625),
      GeoCoord(45.5835, 25.5602),
      GeoCoord(45.5892, 25.5580),
    ],
  ),
  PoianaPisteCorridor(
    id: 'bradul',
    name: 'Bradul',
    difficulty: PisteDifficulty.blue,
    centerline: [
      GeoCoord(45.5872, 25.5548),
      GeoCoord(45.5892, 25.5552),
      GeoCoord(45.5912, 25.5555),
    ],
  ),
  PoianaPisteCorridor(
    id: 'stadion',
    name: 'Stadion',
    difficulty: PisteDifficulty.blue,
    centerline: [
      GeoCoord(45.5890, 25.5515),
      GeoCoord(45.5903, 25.5512),
      GeoCoord(45.5915, 25.5508),
    ],
  ),
];

/// Poiana Brașov lift station coordinates aligned with `kPoianaDefaultLifts`.
const List<PoianaLiftCorridor> kPoianaLiftCorridors = [
  PoianaLiftCorridor(
    liftId: 'capra-neagra-a',
    liftName: 'Capra Neagră (A)',
    bottom: GeoCoord(45.5895, 25.5582),
    top: GeoCoord(45.5698, 25.5660),
    minVerticalGainM: 180,
  ),
  PoianaLiftCorridor(
    liftId: 'kanzel-b',
    liftName: 'Kanzel (B)',
    bottom: GeoCoord(45.5872, 25.5555),
    top: GeoCoord(45.5708, 25.5638),
    minVerticalGainM: 180,
  ),
  PoianaLiftCorridor(
    liftId: 'postavaru-express-c',
    liftName: 'Postăvarul Express (C)',
    bottom: GeoCoord(45.5882, 25.5545),
    top: GeoCoord(45.5705, 25.5645),
    minVerticalGainM: 180,
  ),
  PoianaLiftCorridor(
    liftId: 'ruia-j',
    liftName: 'Ruia (J)',
    bottom: GeoCoord(45.5788, 25.5535),
    top: GeoCoord(45.5702, 25.5648),
    minVerticalGainM: 120,
  ),
  PoianaLiftCorridor(
    liftId: 'lupului-i',
    liftName: 'Lupului (I)',
    bottom: GeoCoord(45.5865, 25.5442),
    top: GeoCoord(45.5772, 25.5472),
    minVerticalGainM: 90,
  ),
  PoianaLiftCorridor(
    liftId: 'kanzel-e',
    liftName: 'Kanzel (E)',
    bottom: GeoCoord(45.5762, 25.5608),
    top: GeoCoord(45.5712, 25.5632),
    minVerticalGainM: 60,
  ),
  PoianaLiftCorridor(
    liftId: 'ruia-f',
    liftName: 'Ruia (F)',
    bottom: GeoCoord(45.5750, 25.5592),
    top: GeoCoord(45.5705, 25.5640),
    minVerticalGainM: 60,
  ),
  PoianaLiftCorridor(
    liftId: 'subteleferic-g',
    liftName: 'Subteleferic (G)',
    bottom: GeoCoord(45.5835, 25.5595),
    top: GeoCoord(45.5780, 25.5612),
    minVerticalGainM: 50,
  ),
  PoianaLiftCorridor(
    liftId: 'bradul-d',
    liftName: 'Bradul (D)',
    bottom: GeoCoord(45.5912, 25.5555),
    top: GeoCoord(45.5872, 25.5548),
    minVerticalGainM: 25,
  ),
  PoianaLiftCorridor(
    liftId: 'stadion-h',
    liftName: 'Stadion (H)',
    bottom: GeoCoord(45.5915, 25.5508),
    top: GeoCoord(45.5890, 25.5515),
    minVerticalGainM: 18,
  ),
];
