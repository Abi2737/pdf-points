import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_points/core/services/map/offline_map_cache_io.dart';
import 'package:pdf_points/core/services/map/poiana_vector_style_service.dart';
import 'package:pdf_points/domain/logic/poiana_tile_math.dart';

void main() {
  group('PoianaTileMath', () {
    test('latLngToTile computes accurate OSM XYZ indices for Poiana Brașov', () {
      // Poiana Brașov center (45.5815, 25.5535) at zoom 14
      final tile = PoianaTileMath.latLngToTile(45.5815, 25.5535, 14);
      expect(tile.x, 9354);
      expect(tile.y, 5856);
      expect(PoianaTileMath.isTileInPoianaRegion(14, tile.x, tile.y), isTrue);
      // Far away tile (London) is outside Poiana Brașov
      expect(PoianaTileMath.isTileInPoianaRegion(14, 8188, 5448), isFalse);
    });

    test('enumeratePoianaTiles covers both label-free base and OpenSnowMap pistes cleanly', () {
      final tiles = PoianaTileMath.enumeratePoianaTiles(
        minZoom: 13,
        maxZoom: 15,
      );
      expect(tiles, isNotEmpty);
      final baseCount =
          tiles.where((t) => t.layer == PoianaTileLayerId.baseNoLabels).length;
      final pistesCount =
          tiles.where((t) => t.layer == PoianaTileLayerId.pistes).length;
      expect(baseCount, greaterThan(0));
      expect(baseCount, pistesCount);
      expect(tiles.first.url, contains('server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/'));
      expect(
        tiles.last.url,
        contains('https://tiles.opensnowmap.org/pistes/'),
      );
    });

    test('PoianaVectorStyleService maps Light/Dark themes to OpenFreeMap styles', () {
      expect(
        PoianaVectorStyleService.styleUrlForBrightness(isDark: false),
        'https://tiles.openfreemap.org/styles/liberty',
      );
      expect(
        PoianaVectorStyleService.styleUrlForBrightness(isDark: true),
        'https://tiles.openfreemap.org/styles/dark',
      );
      expect(PoianaMapBaseMode.values, containsAll([
        PoianaMapBaseMode.vector,
        PoianaMapBaseMode.satellite,
      ]));
    });
  });

  group('OfflineMapCacheService (disk cache)', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('poiana_tile_cache_test_');
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('downloads, skips already-cached tiles on resume, serves offline, and clears cache', () async {
      final fetchedUrls = <String>[];
      final fakePng = Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10, 1, 2]);

      final service = OfflineMapCacheService(
        baseDirProvider: () async => tempDir,
        customFetcher: (url) async {
          fetchedUrls.add(url);
          return fakePng;
        },
      );

      final initialStats = await service.inspectStats(minZoom: 13, maxZoom: 13);
      expect(initialStats.cachedTiles, 0);
      expect(initialStats.totalExpectedTiles, greaterThan(0));

      int lastCompleted = 0;
      int lastTotal = 0;
      final downloaded = await service.downloadPoianaRegion(
        minZoom: 13,
        maxZoom: 13,
        onProgress: (c, t) {
          lastCompleted = c;
          lastTotal = t;
        },
      );

      expect(lastCompleted, lastTotal);
      expect(downloaded.cachedTiles, downloaded.totalExpectedTiles);
      expect(downloaded.isComplete, isTrue);
      expect(downloaded.totalBytes, downloaded.cachedTiles * fakePng.length);
      final firstPassFetches = fetchedUrls.length;
      expect(firstPassFetches, downloaded.totalExpectedTiles);

      // Second run skips all already-cached tiles (0 new HTTP fetches!)
      await service.downloadPoianaRegion(minZoom: 13, maxZoom: 13);
      expect(fetchedUrls.length, firstPassFetches);

      // Serving a cached tile works 100% offline with zero network calls
      final sampleTile = PoianaTileMath.enumeratePoianaTiles(
        minZoom: 13,
        maxZoom: 13,
      ).first;
      final offlineService = OfflineMapCacheService(
        baseDirProvider: () async => tempDir,
        customFetcher: (_) async => throw StateError('Offline!'),
      );
      final cachedBytes = await offlineService.fetchAndCacheTile(
        layer: sampleTile.layer,
        z: sampleTile.z,
        x: sampleTile.x,
        y: sampleTile.y,
        url: sampleTile.url,
      );
      expect(cachedBytes, equals(fakePng));

      // Clear cache removes all files cleanly
      final cleared = await service.clearCache(minZoom: 13, maxZoom: 13);
      expect(cleared.cachedTiles, 0);
      expect(cleared.totalBytes, 0);
      expect(cleared.hasAnyCache, isFalse);
    });
  });
}
