import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_vector_tiles/flutter_map_vector_tiles.dart'
    hide Theme;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/providers/map_style_providers.dart';
import '../../../domain/logic/poiana_tile_math.dart';

/// Renders the active Poiana Brașov base map layer inside [FlutterMap]:
/// - [PoianaMapBaseMode.vector]: OpenFreeMap MapLibre vector tiles (`liberty` in
///   Light Mode, `dark` in Dark Mode) with [LabelMode.screen] so all street,
///   forest, village, and mountain labels stay 100% upright at any rotation.
///   Falls back cleanly to cached raster tiles while loading or offline.
/// - [PoianaMapBaseMode.satellite]: ESRI World Imagery HD satellite tiles
///   backed by the offline Poiana disk cache.
class PoianaBaseMapLayer extends ConsumerWidget {
  final PoianaMapBaseMode baseMode;
  final bool postavaruUp;
  final TileProvider? tileProvider;

  const PoianaBaseMapLayer({
    super.key,
    required this.baseMode,
    required this.postavaruUp,
    required this.tileProvider,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (baseMode == PoianaMapBaseMode.satellite) {
      return TileLayer(
        key: const ValueKey('base_esri_satellite'),
        urlTemplate: PoianaTileLayerId.baseNoLabels.urlTemplate,
        userAgentPackageName: 'ro.pdfcamps.pdfpoints',
        tileProvider: tileProvider,
      );
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final langCode = ref.watch(l10nProvider).localeName;
    final styleAsync = ref.watch(
      poianaVectorStyleProvider((isDark: isDark, langCode: langCode)),
    );
    final style = styleAsync.valueOrNull;

    if (style != null) {
      return VectorTileLayer(
        key: ValueKey('base_openfreemap_${isDark ? 'dark' : 'light'}_$langCode'),
        theme: style.theme,
        tileProviders: style.providers,
        rasterSources: style.rasterSources,
        sprites: style.sprites,
        glyphs: style.glyphs,
        labelMode: LabelMode.screen,
        diskCacheMaximumSizeInBytes: 50 * 1024 * 1024,
        diskCacheTtl: const Duration(days: 14),
      );
    }

    return TileLayer(
      key: ValueKey(postavaruUp ? 'fallback_satellite' : 'fallback_osm'),
      urlTemplate: postavaruUp
          ? PoianaTileLayerId.baseNoLabels.urlTemplate
          : PoianaTileLayerId.osm.urlTemplate,
      userAgentPackageName: 'ro.pdfcamps.pdfpoints',
      tileProvider: tileProvider,
    );
  }
}
