import 'dart:math' as math;

/// Visual base map mode rendered underneath the OpenSnowMap pistes overlay.
/// Both modes support Postăvarul-Up (180°) and North-Up (0°) with upright text.
enum PoianaMapBaseMode {
  vector,
  satellite,
}

/// Identifies which map tile layer a cached tile belongs to.
enum PoianaTileLayerId {
  baseNoLabels(
    'satellite',
    'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
  ),
  hillshade(
    'hillshade',
    'https://server.arcgisonline.com/ArcGIS/rest/services/Elevation/World_Hillshade/MapServer/tile/{z}/{y}/{x}',
  ),
  osm('osm', 'https://tile.openstreetmap.org/{z}/{x}/{y}.png'),
  pistes('pistes', 'https://tiles.opensnowmap.org/pistes/{z}/{x}/{y}.png');

  final String folderName;
  final String urlTemplate;

  const PoianaTileLayerId(this.folderName, this.urlTemplate);

  String buildUrl(int z, int x, int y) => urlTemplate
      .replaceAll('{z}', '$z')
      .replaceAll('{x}', '$x')
      .replaceAll('{y}', '$y');

  static PoianaTileLayerId fromUrlTemplate(String? template) {
    if (template == null) return PoianaTileLayerId.baseNoLabels;
    if (template.contains('opensnowmap')) return PoianaTileLayerId.pistes;
    if (template.contains('World_Hillshade')) return PoianaTileLayerId.hillshade;
    if (template.contains('arcgisonline')) return PoianaTileLayerId.baseNoLabels;
    return PoianaTileLayerId.osm;
  }
}

/// Default layers cached for Poiana Brașov offline mode: label-free terrain/roads
/// (rotatable to Postăvarul-Up without upside-down text) + OpenSnowMap pistes.
const List<PoianaTileLayerId> kPoianaOfflineLayers = [
  PoianaTileLayerId.baseNoLabels,
  PoianaTileLayerId.pistes,
];

/// Immutable specification for one XYZ slippy-map tile.
class PoianaTileSpec {
  final PoianaTileLayerId layer;
  final int z;
  final int x;
  final int y;

  const PoianaTileSpec({
    required this.layer,
    required this.z,
    required this.x,
    required this.y,
  });

  String get url => layer.buildUrl(z, x, y);

  String get relativePath => '${layer.folderName}/$z/$x/$y.png';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PoianaTileSpec &&
          layer == other.layer &&
          z == other.z &&
          x == other.x &&
          y == other.y;

  @override
  int get hashCode => Object.hash(layer, z, x, y);
}

/// Snapshot of locally cached Poiana Brașov offline map tiles.
class OfflineMapCacheStats {
  final int cachedTiles;
  final int totalExpectedTiles;
  final int totalBytes;
  final bool isSupported;

  const OfflineMapCacheStats({
    this.cachedTiles = 0,
    this.totalExpectedTiles = 0,
    this.totalBytes = 0,
    this.isSupported = true,
  });

  double get totalMegabytes => totalBytes / (1024 * 1024);

  bool get hasAnyCache => cachedTiles > 0;

  bool get isComplete =>
      totalExpectedTiles > 0 && cachedTiles >= totalExpectedTiles;

  double get coverageFraction => totalExpectedTiles <= 0
      ? 0
      : (cachedTiles / totalExpectedTiles).clamp(0.0, 1.0);
}

/// Pure-Dart Web Mercator (slippy-map) tile coordinate math for Poiana Brașov
/// & Postăvarul ski resort (zero Flutter dependencies).
class PoianaTileMath {
  /// Bounding box covering Poiana Brașov village + full Postăvarul ski area.
  static const double minLat = 45.553;
  static const double maxLat = 45.606;
  static const double minLng = 25.518;
  static const double maxLng = 25.586;

  static const int defaultMinZoom = 13;
  static const int defaultMaxZoom = 16;

  /// Converts WGS84 (lat, lng) at [zoom] into XYZ tile indices (OSM convention).
  static ({int x, int y}) latLngToTile(double lat, double lng, int zoom) {
    final n = math.pow(2, zoom).toDouble();
    final clampedLat = lat.clamp(-85.05112878, 85.05112878);
    final latRad = clampedLat * math.pi / 180.0;
    final x = ((lng + 180.0) / 360.0 * n).floor().clamp(0, n.toInt() - 1);
    final y = ((1.0 -
                math.log(math.tan(latRad) + 1.0 / math.cos(latRad)) / math.pi) /
            2.0 *
            n)
        .floor()
        .clamp(0, n.toInt() - 1);
    return (x: x, y: y);
  }

  /// Returns true when a tile coordinate falls inside or borders the Poiana box.
  static bool isTileInPoianaRegion(int z, int x, int y) {
    if (z < 10 || z > 18) return false;
    final nw = latLngToTile(maxLat, minLng, z);
    final se = latLngToTile(minLat, maxLng, z);
    return x >= nw.x && x <= se.x && y >= nw.y && y <= se.y;
  }

  /// Enumerates every tile across [layers] and zoom range `[minZoom, maxZoom]`
  /// covering the Poiana Brașov ski area.
  static List<PoianaTileSpec> enumeratePoianaTiles({
    int minZoom = defaultMinZoom,
    int maxZoom = defaultMaxZoom,
    List<PoianaTileLayerId> layers = kPoianaOfflineLayers,
  }) {
    final tiles = <PoianaTileSpec>[];
    for (int z = minZoom; z <= maxZoom; z++) {
      final nw = latLngToTile(maxLat, minLng, z);
      final se = latLngToTile(minLat, maxLng, z);
      for (final layer in layers) {
        for (int x = nw.x; x <= se.x; x++) {
          for (int y = nw.y; y <= se.y; y++) {
            tiles.add(PoianaTileSpec(layer: layer, z: z, x: x, y: y));
          }
        }
      }
    }
    return tiles;
  }
}
