import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/logic/poiana_geo_corridors.dart';
import '../../../domain/models/poiana_ski_map_models.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Clean, 100% offline vector ski overlay for Poiana Brașov:
/// renders exact OSM pistes (blue/red/black) and dashed lift lines (`A`–`J`)
/// with dynamic dimming & luminous highlighting when a piste or lift is selected.
class PoianaSkiOverlayLayer extends StatelessWidget {
  final PoianaSkiMapData data;
  final PoianaMapSelection? selection;
  final bool isSatellite;
  final AppLocalizations l10n;

  const PoianaSkiOverlayLayer({
    super.key,
    required this.data,
    required this.selection,
    required this.isSatellite,
    required this.l10n,
  });

  static Color pisteColor(PisteDifficulty diff, {required bool isDark}) {
    switch (diff) {
      case PisteDifficulty.blue:
        return isDark ? const Color(0xFF3B82F6) : const Color(0xFF2563EB);
      case PisteDifficulty.red:
        return isDark ? const Color(0xFFEF4444) : const Color(0xFFDC2626);
      case PisteDifficulty.black:
        return isDark ? const Color(0xFF111827) : const Color(0xFF1F2937);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasRouteSelection = selection != null &&
        (selection!.kind == PoianaSelectionKind.piste ||
            selection!.kind == PoianaSelectionKind.lift);

    final baseLines = <Polyline>[];
    final highlightLines = <Polyline>[];
    final endpointMarkers = <Marker>[];

    // 1. Pistes
    for (final piste in data.pistes) {
      final isSelected = selection?.kind == PoianaSelectionKind.piste &&
          selection?.id == piste.id;
      final coreColor = pisteColor(piste.difficulty, isDark: isDark);
      final isBlack = piste.difficulty == PisteDifficulty.black;
      final casingColor = (isDark || isSatellite)
          ? (isBlack ? const Color(0xFFE2E8F0) : const Color(0xCC0B1416))
          : Colors.white.withValues(alpha: 0.92);

      for (final seg in piste.segments) {
        if (seg.length < 2) continue;
        final pts = [for (final c in seg) LatLng(c.lat, c.lng)];
        if (isSelected) {
          highlightLines.add(
            Polyline(
              points: pts,
              strokeWidth: 13.0,
              color: (isBlack && (isDark || isSatellite)
                      ? Colors.white
                      : coreColor)
                  .withValues(alpha: 0.34),
            ),
          );
          highlightLines.add(
            Polyline(
              points: pts,
              strokeWidth: 5.2,
              color: coreColor,
              borderStrokeWidth: 2.2,
              borderColor: Colors.white,
            ),
          );
        } else {
          final alpha = hasRouteSelection ? 0.24 : 0.92;
          baseLines.add(
            Polyline(
              points: pts,
              strokeWidth: hasRouteSelection ? 2.4 : 3.4,
              color: coreColor.withValues(alpha: alpha),
              borderStrokeWidth: hasRouteSelection ? 0.6 : 1.5,
              borderColor: casingColor.withValues(alpha: alpha),
            ),
          );
        }
      }

      if (isSelected) {
        final top = piste.topPoint;
        final bottom = piste.bottomPoint;
        if (top != null) {
          endpointMarkers.add(
            _endpointMarker(
              point: LatLng(top.lat, top.lng),
              label: l10n.mapStartTopPin,
              color: coreColor,
              isBlack: isBlack,
            ),
          );
        }
        if (bottom != null) {
          endpointMarkers.add(
            _endpointMarker(
              point: LatLng(bottom.lat, bottom.lng),
              label: l10n.mapFinishBasePin,
              color: coreColor,
              isBlack: isBlack,
            ),
          );
        }
      }
    }

    // 2. Ski lifts (A-J) as crisp dashed cable lines
    final defaultLiftColor = (isDark || isSatellite)
        ? const Color(0xFFD1FAE5)
        : const Color(0xFF334155);
    for (final lift in data.lifts) {
      if (lift.points.length < 2) continue;
      final isSelected = selection?.kind == PoianaSelectionKind.lift &&
          selection?.id == lift.id;
      final pts = [for (final c in lift.points) LatLng(c.lat, c.lng)];

      if (isSelected) {
        final accent = isDark ? const Color(0xFF2DD4BF) : AppTheme.sprucePrimary;
        highlightLines.add(
          Polyline(
            points: pts,
            strokeWidth: 11.0,
            color: accent.withValues(alpha: 0.36),
          ),
        );
        highlightLines.add(
          Polyline(
            points: pts,
            strokeWidth: 3.6,
            color: accent,
            borderStrokeWidth: 1.8,
            borderColor: Colors.white,
            pattern: StrokePattern.dashed(segments: const [9, 5]),
          ),
        );
        if (lift.bottomPoint != null) {
          endpointMarkers.add(
            _endpointMarker(
              point: LatLng(lift.bottomPoint!.lat, lift.bottomPoint!.lng),
              label: '${lift.code} · ${l10n.mapFinishBasePin}',
              color: AppTheme.sprucePrimary,
              isBlack: false,
            ),
          );
        }
        if (lift.topPoint != null) {
          endpointMarkers.add(
            _endpointMarker(
              point: LatLng(lift.topPoint!.lat, lift.topPoint!.lng),
              label: l10n.mapStartTopPin,
              color: AppTheme.sprucePrimary,
              isBlack: false,
            ),
          );
        }
      } else {
        final alpha = hasRouteSelection ? 0.16 : 0.68;
        baseLines.add(
          Polyline(
            points: pts,
            strokeWidth: hasRouteSelection ? 1.4 : 2.0,
            color: defaultLiftColor.withValues(alpha: alpha),
            pattern: StrokePattern.dashed(segments: const [6, 5]),
          ),
        );
      }
    }

    return Stack(
      children: [
        if (baseLines.isNotEmpty) PolylineLayer(polylines: baseLines),
        if (highlightLines.isNotEmpty) PolylineLayer(polylines: highlightLines),
        if (endpointMarkers.isNotEmpty) MarkerLayer(markers: endpointMarkers),
      ],
    );
  }

  Marker _endpointMarker({
    required LatLng point,
    required String label,
    required Color color,
    required bool isBlack,
  }) {
    return Marker(
      point: point,
      width: 78,
      height: 24,
      rotate: true,
      child: IgnorePointer(
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: isBlack ? const Color(0xFF111827) : color,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white, width: 1.5),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x40000000),
                  blurRadius: 5,
                  offset: Offset(0, 1),
                ),
              ],
            ),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
