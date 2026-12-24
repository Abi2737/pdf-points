import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../domain/logic/poiana_geo_corridors.dart';
import '../../../domain/models/poiana_ski_map_models.dart';
import 'poiana_map_pin_widgets.dart';
import 'poiana_ski_overlay_layer.dart';

/// Renders always-upright (`rotate: true`), clutter-free interactive markers
/// for Poiana Brașov meeting points, compact lift letter badges (`A`–`J`),
/// and progressive piste labels. Tapping any pin highlights & focuses it.
class PoianaMapLabelsLayer extends StatelessWidget {
  final PoianaSkiMapData data;
  final double zoom;
  final bool showPisteAndLiftLabels;
  final bool isSatellite;
  final PoianaMapSelection? selection;
  final ValueChanged<PoianaMapSelection> onSelect;

  const PoianaMapLabelsLayer({
    super.key,
    required this.data,
    required this.zoom,
    required this.showPisteAndLiftLabels,
    required this.isSatellite,
    required this.selection,
    required this.onSelect,
  });

  static const Set<String> _primaryLiftCodes = {'A', 'C', 'I', 'J'};
  static const Set<String> _overviewPisteIds = {
    'drumul-rosu',
    'sulinar',
    'lupului',
  };

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final darkSurface = isDark || isSatellite;
    final hasRouteSelection = selection != null &&
        (selection!.kind == PoianaSelectionKind.piste ||
            selection!.kind == PoianaSelectionKind.lift);

    final markers = <Marker>[];

    // 1. Compact lift letter badges (A, C, I, J at overview; all A–J zoomed in)
    if (showPisteAndLiftLabels) {
      for (final lift in data.lifts) {
        final isSelected = selection?.kind == PoianaSelectionKind.lift &&
            selection?.id == lift.id;
        final isPrimary = _primaryLiftCodes.contains(lift.code);
        if (!isSelected && !isPrimary && zoom < 14.3) continue;
        final anchor = lift.bottomPoint ?? lift.midpoint;
        if (anchor == null) continue;
        final dimmed = hasRouteSelection && !isSelected;

        markers.add(
          Marker(
            point: LatLng(anchor.lat, anchor.lng),
            width: isSelected ? 128 : 26,
            height: 26,
            rotate: true,
            child: GestureDetector(
              key: Key('map_lift_pin_${lift.id}'),
              onTap: () => onSelect(PoianaMapSelection.lift(lift.id)),
              child: Opacity(
                opacity: dimmed ? 0.35 : 1.0,
                child: Center(
                  child: PoianaLiftPinBadge(lift: lift, isSelected: isSelected),
                ),
              ),
            ),
          ),
        );
      }

      // 2. Clean halo-text piste micro-labels (no bulky pill clutter)
      for (final piste in data.pistes) {
        final isSelected = selection?.kind == PoianaSelectionKind.piste &&
            selection?.id == piste.id;
        final showAtZoom =
            _overviewPisteIds.contains(piste.id) ? zoom >= 13.5 : zoom >= 14.3;
        if (!isSelected && (hasRouteSelection || !showAtZoom)) continue;
        final anchor = piste.labelAnchor;
        if (anchor == null) continue;

        final color = PoianaSkiOverlayLayer.pisteColor(
          piste.difficulty,
          isDark: isDark,
        );
        final isBlack = piste.difficulty == PisteDifficulty.black;

        markers.add(
          Marker(
            point: LatLng(anchor.lat, anchor.lng),
            width: 118,
            height: 24,
            rotate: true,
            child: GestureDetector(
              key: Key('map_piste_pin_${piste.id}'),
              onTap: () => onSelect(PoianaMapSelection.piste(piste.id)),
              child: Center(
                child: PoianaPistePinLabel(
                  name: piste.name,
                  color: color,
                  isBlack: isBlack,
                  darkSurface: darkSurface,
                  isSelected: isSelected,
                ),
              ),
            ),
          ),
        );
      }
    }

    // 3. Curated Poiana Brașov alpine landmarks & instructor meeting points
    for (final lm in data.landmarks) {
      final isSelected = selection?.kind == PoianaSelectionKind.landmark &&
          selection?.id == lm.id;
      final dimmed = hasRouteSelection && !isSelected;
      final isSalvamont = lm.id == 'salvamont';
      final isPeak = lm.kind == PoianaLandmarkKind.peak;
      final alignment = isPeak
          ? const Alignment(0.35, -0.65)
          : (isSalvamont ? const Alignment(0.55, -0.3) : Alignment.center);

      markers.add(
        Marker(
          point: LatLng(lm.coord.lat, lm.coord.lng),
          width: isPeak ? 168 : 126,
          height: isPeak ? 28 : 42,
          rotate: true,
          alignment: alignment,
          child: GestureDetector(
            key: Key('map_landmark_pin_${lm.id}'),
            onTap: () => onSelect(PoianaMapSelection.landmark(lm.id)),
            child: Opacity(
              opacity: dimmed ? 0.52 : 1.0,
              child: PoianaLandmarkPin(
                landmark: lm,
                darkSurface: darkSurface,
                isSelected: isSelected,
              ),
            ),
          ),
        ),
      );
    }

    return MarkerLayer(markers: markers);
  }
}
