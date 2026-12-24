import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:path_provider/path_provider.dart';

import '../../../domain/logic/poiana_tile_math.dart';

typedef OfflineTileProgressCallback = void Function(int completed, int total);
typedef TileBytesFetcher = Future<Uint8List?> Function(String url);

/// Disk-backed offline tile cache for Poiana Brașov (OSM + OpenSnowMap pistes).
/// Stores tiles under `<appSupportDir>/poiana_tile_cache/{layer}/{z}/{x}/{y}.png`.
class OfflineMapCacheService {
  static const String kCacheFolderName = 'poiana_tile_cache_v4';
  static const String kUserAgent = 'PdFPoints/2.0 (+https://pdf-camps.ro)';

  final Future<Directory> Function()? _baseDirProvider;
  final TileBytesFetcher? _customFetcher;
  Directory? _cachedRootDir;

  OfflineMapCacheService({
    Future<Directory> Function()? baseDirProvider,
    TileBytesFetcher? customFetcher,
  })  : _baseDirProvider = baseDirProvider,
        _customFetcher = customFetcher;

  bool get isSupported => !kIsWeb;

  Future<Directory> resolveRootDir() async {
    if (_cachedRootDir != null) return _cachedRootDir!;
    final base = _baseDirProvider != null
        ? await _baseDirProvider()
        : await getApplicationSupportDirectory();
    final dir = Directory('${base.path}/$kCacheFolderName');
    _cachedRootDir = dir;
    return dir;
  }

  File tileFileIn(Directory root, PoianaTileLayerId layer, int z, int x, int y) {
    return File('${root.path}/${layer.folderName}/$z/$x/$y.png');
  }

  Future<OfflineMapCacheStats> inspectStats({
    int minZoom = PoianaTileMath.defaultMinZoom,
    int maxZoom = PoianaTileMath.defaultMaxZoom,
  }) async {
    final expected = PoianaTileMath.enumeratePoianaTiles(
      minZoom: minZoom,
      maxZoom: maxZoom,
    );
    final root = await resolveRootDir();
    if (!await root.exists()) {
      return OfflineMapCacheStats(
        cachedTiles: 0,
        totalExpectedTiles: expected.length,
        totalBytes: 0,
        isSupported: true,
      );
    }

    int count = 0;
    int bytes = 0;
    await for (final entity in root.list(recursive: true, followLinks: false)) {
      if (entity is File && entity.path.endsWith('.png')) {
        count++;
        try {
          bytes += await entity.length();
        } catch (_) {}
      }
    }
    return OfflineMapCacheStats(
      cachedTiles: count,
      totalExpectedTiles: expected.length,
      totalBytes: bytes,
      isSupported: true,
    );
  }

  /// Downloads all missing Poiana Brașov tiles across OSM & OpenSnowMap pistes.
  /// Already-cached tiles are skipped so interrupted downloads resume cleanly.
  Future<OfflineMapCacheStats> downloadPoianaRegion({
    int minZoom = PoianaTileMath.defaultMinZoom,
    int maxZoom = PoianaTileMath.defaultMaxZoom,
    OfflineTileProgressCallback? onProgress,
    bool Function()? isCancelled,
    int concurrency = 4,
  }) async {
    final tiles = PoianaTileMath.enumeratePoianaTiles(
      minZoom: minZoom,
      maxZoom: maxZoom,
    );
    final root = await resolveRootDir();
    await root.create(recursive: true);

    final client = _customFetcher == null ? HttpClient() : null;
    client?.userAgent = kUserAgent;
    client?.connectionTimeout = const Duration(seconds: 12);
    int completed = 0;
    int nextIndex = 0;

    Future<void> worker() async {
      while (true) {
        if (isCancelled?.call() ?? false) return;
        final idx = nextIndex++;
        if (idx >= tiles.length) return;
        final spec = tiles[idx];
        final file = tileFileIn(root, spec.layer, spec.z, spec.x, spec.y);
        if (!await file.exists()) {
          final bytes = await _fetchBytes(spec.url, client);
          if (bytes != null && bytes.isNotEmpty) {
            await _writeAtomic(file, bytes);
          }
        }
        completed++;
        onProgress?.call(completed, tiles.length);
      }
    }

    try {
      final workers = List.generate(
        concurrency.clamp(1, 6),
        (_) => worker(),
      );
      await Future.wait(workers);
    } finally {
      client?.close(force: false);
    }

    return inspectStats(minZoom: minZoom, maxZoom: maxZoom);
  }

  Future<OfflineMapCacheStats> clearCache({
    int minZoom = PoianaTileMath.defaultMinZoom,
    int maxZoom = PoianaTileMath.defaultMaxZoom,
  }) async {
    final root = await resolveRootDir();
    if (await root.exists()) {
      await root.delete(recursive: true);
    }
    return inspectStats(minZoom: minZoom, maxZoom: maxZoom);
  }

  TileProvider? createTileProvider() {
    if (!isSupported) return null;
    return PoianaDiskCachedTileProvider(cacheService: this);
  }

  Future<Uint8List?> fetchAndCacheTile({
    required PoianaTileLayerId layer,
    required int z,
    required int x,
    required int y,
    required String url,
  }) async {
    final root = await resolveRootDir();
    final file = tileFileIn(root, layer, z, x, y);
    if (await file.exists()) {
      try {
        final diskBytes = await file.readAsBytes();
        if (diskBytes.isNotEmpty) return diskBytes;
      } catch (_) {}
    }

    final client = _customFetcher == null ? HttpClient() : null;
    client?.userAgent = kUserAgent;
    client?.connectionTimeout = const Duration(seconds: 10);
    try {
      final bytes = await _fetchBytes(url, client);
      if (bytes != null && bytes.isNotEmpty) {
        if (PoianaTileMath.isTileInPoianaRegion(z, x, y)) {
          await _writeAtomic(file, bytes);
        }
        return bytes;
      }
      return null;
    } finally {
      client?.close(force: false);
    }
  }

  Future<Uint8List?> _fetchBytes(String url, HttpClient? client) async {
    if (_customFetcher != null) {
      return _customFetcher(url);
    }
    try {
      final req = await client!.getUrl(Uri.parse(url));
      req.headers.set(HttpHeaders.userAgentHeader, kUserAgent);
      final resp = await req.close();
      final blocked = resp.headers.value('x-blocked');
      final contentType = resp.headers.contentType?.mimeType ?? '';
      if (resp.statusCode != HttpStatus.ok ||
          blocked != null ||
          !contentType.startsWith('image/')) {
        await resp.drain<void>();
        return null;
      }
      final builder = BytesBuilder(copy: false);
      await for (final chunk in resp) {
        builder.add(chunk);
      }
      return builder.takeBytes();
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeAtomic(File file, Uint8List bytes) async {
    try {
      await file.parent.create(recursive: true);
      final tmp = File('${file.path}.tmp');
      await tmp.writeAsBytes(bytes, flush: false);
      await tmp.rename(file.path);
    } catch (_) {}
  }
}

/// [TileProvider] that serves Poiana Brașov tiles straight from disk cache when
/// available and transparently fetches & caches missing tiles when online.
class PoianaDiskCachedTileProvider extends TileProvider {
  final OfflineMapCacheService cacheService;

  PoianaDiskCachedTileProvider({required this.cacheService});

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) {
    final url = getTileUrl(coordinates, options);
    final layer = PoianaTileLayerId.fromUrlTemplate(options.urlTemplate);
    return _PoianaCachedTileImageProvider(
      cacheService: cacheService,
      layer: layer,
      z: coordinates.z,
      x: coordinates.x,
      y: coordinates.y,
      url: url,
    );
  }
}

@immutable
class _PoianaCachedTileImageProvider
    extends ImageProvider<_PoianaCachedTileImageProvider> {
  final OfflineMapCacheService cacheService;
  final PoianaTileLayerId layer;
  final int z;
  final int x;
  final int y;
  final String url;

  const _PoianaCachedTileImageProvider({
    required this.cacheService,
    required this.layer,
    required this.z,
    required this.x,
    required this.y,
    required this.url,
  });

  @override
  Future<_PoianaCachedTileImageProvider> obtainKey(
    ImageConfiguration configuration,
  ) {
    return SynchronousFuture<_PoianaCachedTileImageProvider>(this);
  }

  @override
  ImageStreamCompleter loadImage(
    _PoianaCachedTileImageProvider key,
    ImageDecoderCallback decode,
  ) {
    return MultiFrameImageStreamCompleter(
      codec: _loadAsync(decode),
      scale: 1.0,
      debugLabel: 'PoianaTile(${layer.folderName}/$z/$x/$y)',
    );
  }

  Future<ui.Codec> _loadAsync(ImageDecoderCallback decode) async {
    final bytes = await cacheService.fetchAndCacheTile(
      layer: layer,
      z: z,
      x: x,
      y: y,
      url: url,
    );
    if (bytes == null || bytes.isEmpty) {
      throw StateError('Tile unavailable offline: ${layer.folderName}/$z/$x/$y');
    }
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    return decode(buffer);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _PoianaCachedTileImageProvider &&
          layer == other.layer &&
          z == other.z &&
          x == other.x &&
          y == other.y;

  @override
  int get hashCode => Object.hash(layer, z, x, y);
}
