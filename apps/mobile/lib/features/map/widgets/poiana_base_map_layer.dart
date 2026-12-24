import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_vector_tiles/flutter_map_vector_tiles.dart'
    hide Theme;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/providers/map_style_providers.dart';
import '../../../domain/logic/poiana_tile_math.dart';

/// Renders the active Poiana Brașov base map layer inside [FlutterMap]:
/// - [PoianaMapBaseMode.vector] ("Alpine 3D"): OpenFreeMap MapLibre vector
///   tiles (`liberty` in Light Mode + translucent 3D ESRI hillshade blended
///   with [BlendMode.multiply]; `dark` in Dark Mode) with [LabelMode.screen]
///   so all street/village text stays 100% upright under any rotation.
/// - [PoianaMapBaseMode.satellite] ("Soft Satellite HD"): ESRI World Imagery
///   HD satellite tiles with a subtle calming scrim so vector pistes, lifts,
///   and landmarks stay crisp and uncluttered.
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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (baseMode == PoianaMapBaseMode.satellite) {
      return Stack(
        fit: StackFit.expand,
        children: [
          TileLayer(
            key: const ValueKey('base_esri_satellite'),
            urlTemplate: PoianaTileLayerId.baseNoLabels.urlTemplate,
            userAgentPackageName: 'ro.pdfcamps.pdfpoints',
            tileProvider: tileProvider,
          ),
          // Soft atmospheric wash so noisy pine canopy calms down and ski runs pop
          IgnorePointer(
            child: ColoredBox(
              color: isDark
                  ? const Color(0x38000000)
                  : const Color(0x26FFFFFF),
            ),
          ),
        ],
      );
    }

    final langCode = ref.watch(l10nProvider).localeName;
    final styleAsync = ref.watch(
      poianaVectorStyleProvider((isDark: isDark, langCode: langCode)),
    );
    final style = styleAsync.valueOrNull;

    if (style != null) {
      final vectorLayer = VectorTileLayer(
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

      if (isDark) return vectorLayer;

      // Alpine 3D relief: multiply subtle shaded hillshade onto flat vector landcover
      return Stack(
        fit: StackFit.expand,
        children: [
          vectorLayer,
          IgnorePointer(
            child: _BlendModeLayer(
              blendMode: BlendMode.multiply,
              opacity: 0.34,
              child: TileLayer(
                key: const ValueKey('alpine_hillshade_relief'),
                urlTemplate: PoianaTileLayerId.hillshade.urlTemplate,
                userAgentPackageName: 'ro.pdfcamps.pdfpoints',
                tileProvider: tileProvider,
              ),
            ),
          ),
        ],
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

/// Composites its [child] onto the canvas below using [blendMode] and [opacity]
/// (used to multiply 3D hillshade shadows cleanly over vector alpine terrain).
class _BlendModeLayer extends SingleChildRenderObjectWidget {
  final BlendMode blendMode;
  final double opacity;

  const _BlendModeLayer({
    required this.blendMode,
    required this.opacity,
    super.child,
  });

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderBlendModeLayer(blendMode: blendMode, opacity: opacity);

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderBlendModeLayer renderObject,
  ) {
    renderObject
      ..blendMode = blendMode
      ..opacity = opacity;
  }
}

class _RenderBlendModeLayer extends RenderProxyBox {
  BlendMode _blendMode;
  double _opacity;

  _RenderBlendModeLayer({
    required BlendMode blendMode,
    required double opacity,
  })  : _blendMode = blendMode,
        _opacity = opacity;

  set blendMode(BlendMode value) {
    if (_blendMode == value) return;
    _blendMode = value;
    markNeedsPaint();
  }

  set opacity(double value) {
    if (_opacity == value) return;
    _opacity = value;
    markNeedsPaint();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child;
    if (child == null) return;
    final paint = Paint()
      ..blendMode = _blendMode
      ..color = Color.fromRGBO(255, 255, 255, _opacity.clamp(0.0, 1.0));
    context.canvas.saveLayer(offset & size, paint);
    context.paintChild(child, offset);
    context.canvas.restore();
  }
}
