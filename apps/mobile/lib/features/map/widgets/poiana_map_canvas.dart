import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/providers/poiana_ski_map_provider.dart';
import '../../../domain/logic/poiana_tile_math.dart';
import '../../../domain/models/poiana_ski_map_models.dart';
import 'poiana_base_map_layer.dart';
import 'poiana_map_labels_layer.dart';
import 'poiana_ski_overlay_layer.dart';

/// Encapsulates the [FlutterMap] canvas and its stacked layers:
/// Alpine 3D Vector or Soft Satellite base, crisp offline OSM vector pistes &
/// lifts (with luminous selection highlight), GPX polylines, compact tappable
/// landmarks & meeting points, and instructor/alert markers.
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
  final ValueChanged<PoianaMapSelection> onSelectFeature;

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
    required this.onSelectFeature,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = ref.watch(l10nProvider);
    final skiData = ref.watch(poianaSkiMapDataProvider).valueOrNull ??
        const PoianaSkiMapData();
    final selection = ref.watch(selectedMapFeatureProvider);
    final isSatellite = baseMode == PoianaMapBaseMode.satellite;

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
        if (showPistesLayer && skiData.pistes.isNotEmpty)
          PoianaSkiOverlayLayer(
            data: skiData,
            selection: selection,
            isSatellite: isSatellite,
            l10n: l10n,
          ),
        if (polylines.isNotEmpty) PolylineLayer(polylines: polylines),
        if (skiData.landmarks.isNotEmpty || skiData.pistes.isNotEmpty)
          PoianaMapLabelsLayer(
            data: skiData,
            zoom: currentZoom,
            showPisteAndLiftLabels: showPistesLayer,
            isSatellite: isSatellite,
            selection: selection,
            onSelect: onSelectFeature,
          ),
        if (markers.isNotEmpty) MarkerLayer(markers: markers),
      ],
    );
  }
}
