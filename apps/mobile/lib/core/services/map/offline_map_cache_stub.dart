import 'package:flutter_map/flutter_map.dart';

import '../../../domain/logic/poiana_tile_math.dart';

typedef OfflineTileProgressCallback = void Function(int completed, int total);

/// Web/non-IO stub for [OfflineMapCacheService] (browsers handle HTTP caching
/// natively; disk tile bundles are available on Android & iOS).
class OfflineMapCacheService {
  const OfflineMapCacheService();

  bool get isSupported => false;

  Future<OfflineMapCacheStats> inspectStats({
    int minZoom = PoianaTileMath.defaultMinZoom,
    int maxZoom = PoianaTileMath.defaultMaxZoom,
  }) async {
    return OfflineMapCacheStats(
      totalExpectedTiles: PoianaTileMath.enumeratePoianaTiles(
        minZoom: minZoom,
        maxZoom: maxZoom,
      ).length,
      isSupported: false,
    );
  }

  Future<OfflineMapCacheStats> downloadPoianaRegion({
    int minZoom = PoianaTileMath.defaultMinZoom,
    int maxZoom = PoianaTileMath.defaultMaxZoom,
    OfflineTileProgressCallback? onProgress,
    bool Function()? isCancelled,
  }) async {
    return inspectStats(minZoom: minZoom, maxZoom: maxZoom);
  }

  Future<OfflineMapCacheStats> clearCache({
    int minZoom = PoianaTileMath.defaultMinZoom,
    int maxZoom = PoianaTileMath.defaultMaxZoom,
  }) async {
    return inspectStats(minZoom: minZoom, maxZoom: maxZoom);
  }

  TileProvider? createTileProvider() => null;
}
