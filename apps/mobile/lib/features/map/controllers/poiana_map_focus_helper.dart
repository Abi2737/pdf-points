import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../domain/models/poiana_ski_map_models.dart';

/// Smoothly focuses [mapController] onto the bounds or point of [selection]
/// while preserving the user's current map rotation (Postăvarul-Up / North-Up).
void focusPoianaMapSelection({
  required MapController mapController,
  required PoianaMapSelection selection,
  required PoianaSkiMapData data,
}) {
  try {
    List<LatLng> pts = const [];
    if (selection.kind == PoianaSelectionKind.piste) {
      final p = data.pisteById(selection.id);
      if (p != null) {
        pts = [for (final c in p.allPoints) LatLng(c.lat, c.lng)];
      }
    } else if (selection.kind == PoianaSelectionKind.lift) {
      final l = data.liftById(selection.id);
      if (l != null) {
        pts = [for (final c in l.points) LatLng(c.lat, c.lng)];
      }
    } else if (selection.kind == PoianaSelectionKind.landmark) {
      final lm = data.landmarkById(selection.id);
      if (lm != null) {
        mapController.move(LatLng(lm.coord.lat, lm.coord.lng), 15.6);
        return;
      }
    }
    if (pts.length >= 2) {
      final bounds = LatLngBounds.fromPoints(pts);
      mapController.fitCamera(
        CameraFit.bounds(
          bounds: bounds,
          padding: const EdgeInsets.fromLTRB(52, 155, 72, 265),
          maxZoom: 15.6,
        ),
      );
    } else if (pts.isNotEmpty) {
      mapController.move(pts.first, 15.2);
    }
  } catch (_) {}
}

/// Returns the short chip label for [selection] in [MapTopStatusOverlay].
String? resolvePoianaSelectionLabel(
  PoianaMapSelection? selection,
  PoianaSkiMapData data,
) {
  if (selection == null) return null;
  return switch (selection.kind) {
    PoianaSelectionKind.piste => data.pisteById(selection.id)?.name,
    PoianaSelectionKind.lift => () {
        final l = data.liftById(selection.id);
        return l == null ? null : '${l.code} · ${l.name}';
      }(),
    PoianaSelectionKind.landmark => data.landmarkById(selection.id)?.name,
  };
}
