import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/providers/map_style_providers.dart';
import '../../../domain/logic/poiana_tile_math.dart';
import 'poiana_base_map_layer.dart';
import 'poiana_map_labels_layer.dart';

/// Encapsulates the [FlutterMap] canvas and its stacked layers:
/// base layer (OpenFreeMap Vector or ESRI HD Satellite), OpenSnowMap pistes,
/// GPX polylines, upright Poiana ski labels, and instructor/alert markers.
class PoianaMapCanvas extends ConsumerWidget {
  final MapController mapController;
  final LatLng initialCenter;
  final double initialRotation;
  final double currentZoom;
  final PoianaMapBaseMode baseMode;
  final bool postavaruUp;
  final bool showPistesLayer;
  final TileProvider? tileProvider;
  final List<Polyline> polylines;
  final List<Marker> markers;
  final ValueChanged<double> onZoomChanged;

  const PoianaMapCanvas({
    super.key,
    required this.mapController,
    required this.initialCenter,
    required this.initialRotation,
    required this.currentZoom,
    required this.baseMode,
    required this.postavaruUp,
    required this.showPistesLayer,
    required this.tileProvider,
    required this.polylines,
    required this.markers,
    required this.onZoomChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final langCode = ref.watch(l10nProvider).localeName;
    final vectorStyleLoaded = baseMode == PoianaMapBaseMode.vector &&
        ref
                .watch(
                  poianaVectorStyleProvider(
                    (isDark: isDark, langCode: langCode),
                  ),
                )
                .valueOrNull !=
            null;

    return FlutterMap(
      mapController: mapController,
      options: MapOptions(
        initialCenter: initialCenter,
        initialZoom: 13.7,
        initialRotation: initialRotation,
        minZoom: 11,
        maxZoom: 18,
        onPositionChanged: (camera, _) {
          final qZoom = (camera.zoom * 4).round() / 4.0;
          if ((qZoom - currentZoom).abs() < 0.25) return;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            onZoomChanged(qZoom);
          });
        },
      ),
      children: [
        PoianaBaseMapLayer(
          baseMode: baseMode,
          postavaruUp: postavaruUp,
          tileProvider: tileProvider,
        ),
        if (showPistesLayer)
          TileLayer(
            urlTemplate: PoianaTileLayerId.pistes.urlTemplate,
            userAgentPackageName: 'ro.pdfcamps.pdfpoints',
            tileProvider: tileProvider,
          ),
        if (polylines.isNotEmpty) PolylineLayer(polylines: polylines),
        PoianaMapLabelsLayer(
          zoom: currentZoom,
          showPisteAndLiftLabels: showPistesLayer,
          showSecondaryLandmarks: !vectorStyleLoaded,
        ),
        if (markers.isNotEmpty) MarkerLayer(markers: markers),
      ],
    );
  }
}
