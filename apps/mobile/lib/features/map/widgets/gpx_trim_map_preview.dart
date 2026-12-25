import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;

import '../../../core/theme/app_theme.dart';
import '../../../domain/logic/gpx_logic.dart';
import '../../../domain/logic/poiana_tile_math.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Interactive preview map inside the GPX Trim sheet showing kept vs trimmed track segments,
/// Start/Finish badges, a pistes toggle button, and legend chip.
class GpxTrimMapPreview extends StatelessWidget {
  final List<GpxPoint> points;
  final int startIndex;
  final int endIndex;
  final bool showPistes;
  final TileProvider? tileProvider;
  final AppLocalizations l10n;
  final VoidCallback onTogglePistes;

  const GpxTrimMapPreview({
    super.key,
    required this.points,
    required this.startIndex,
    required this.endIndex,
    required this.showPistes,
    required this.tileProvider,
    required this.l10n,
    required this.onTogglePistes,
  });

  LatLngBounds _computeBounds(List<GpxPoint> pts) {
    double minLat = pts.first.lat;
    double maxLat = pts.first.lat;
    double minLng = pts.first.lng;
    double maxLng = pts.first.lng;
    for (final p in pts) {
      if (p.lat < minLat) minLat = p.lat;
      if (p.lat > maxLat) maxLat = p.lat;
      if (p.lng < minLng) minLng = p.lng;
      if (p.lng > maxLng) maxLng = p.lng;
    }
    // Guarantee non-zero span so CameraFit.bounds never divides by zero
    if ((maxLat - minLat).abs() < 0.0012) {
      minLat -= 0.0008;
      maxLat += 0.0008;
    }
    if ((maxLng - minLng).abs() < 0.0012) {
      minLng -= 0.0008;
      maxLng += 0.0008;
    }
    return LatLngBounds(LatLng(minLat, minLng), LatLng(maxLat, maxLng));
  }

  @override
  Widget build(BuildContext context) {
    final maxIdx = points.length - 1;
    final kept = points.sublist(startIndex, endIndex + 1);
    final trimmedStartPts =
        startIndex > 0 ? points.sublist(0, startIndex + 1) : const <GpxPoint>[];
    final trimmedEndPts = endIndex < maxIdx
        ? points.sublist(endIndex, maxIdx + 1)
        : const <GpxPoint>[];

    final keptSegments = GpxLogic.splitTrackSegments(kept);
    final trimmedStartSegments = GpxLogic.splitTrackSegments(trimmedStartPts);
    final trimmedEndSegments = GpxLogic.splitTrackSegments(trimmedEndPts);

    final polylines = <Polyline>[
      for (final seg in trimmedStartSegments)
        if (seg.length >= 2)
          Polyline(
            points: seg.map((p) => LatLng(p.lat, p.lng)).toList(),
            strokeWidth: 3.5,
            color: AppTheme.crimson.withValues(alpha: 0.45),
          ),
      for (final seg in trimmedEndSegments)
        if (seg.length >= 2)
          Polyline(
            points: seg.map((p) => LatLng(p.lat, p.lng)).toList(),
            strokeWidth: 3.5,
            color: AppTheme.crimson.withValues(alpha: 0.45),
          ),
      for (final seg in keptSegments)
        if (seg.length >= 2)
          Polyline(
            points: seg.map((p) => LatLng(p.lat, p.lng)).toList(),
            strokeWidth: 5.0,
            color: AppTheme.sprucePrimary,
            borderStrokeWidth: 2.0,
            borderColor: Colors.white,
          ),
    ];

    final startPt = points[startIndex];
    final endPt = points[endIndex];
    final isPoiana = GpxLogic.isInsidePoianaGeofence(startPt.lat, startPt.lng);

    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        height: 195,
        child: Stack(
          children: [
            FlutterMap(
              options: MapOptions(
                initialRotation: isPoiana ? 180.0 : 0.0,
                initialCameraFit: CameraFit.bounds(
                  bounds: _computeBounds(points),
                  padding: const EdgeInsets.all(28),
                  maxZoom: 16.5,
                ),
              ),
              children: [
                TileLayer(
                  urlTemplate: isPoiana
                      ? PoianaTileLayerId.baseNoLabels.urlTemplate
                      : PoianaTileLayerId.osm.urlTemplate,
                  userAgentPackageName: 'ro.pdfcamps.pdfpoints',
                  tileProvider: tileProvider,
                ),
                if (showPistes)
                  TileLayer(
                    urlTemplate: PoianaTileLayerId.pistes.urlTemplate,
                    userAgentPackageName: 'ro.pdfcamps.pdfpoints',
                    tileProvider: tileProvider,
                  ),
                PolylineLayer(polylines: polylines),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: LatLng(startPt.lat, startPt.lng),
                      width: 28,
                      height: 28,
                      rotate: true,
                      child: const _TrimAnchorBadge(
                        label: 'S',
                        color: AppTheme.sprucePrimary,
                      ),
                    ),
                    Marker(
                      point: LatLng(endPt.lat, endPt.lng),
                      width: 28,
                      height: 28,
                      rotate: true,
                      child: const _TrimAnchorBadge(
                        label: 'F',
                        color: AppTheme.crimson,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            Positioned(
              top: 8,
              right: 8,
              child: Material(
                color: showPistes
                    ? AppTheme.sprucePrimary
                    : Colors.white.withValues(alpha: 0.92),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: onTogglePistes,
                  child: Padding(
                    padding: const EdgeInsets.all(7),
                    child: Icon(
                      Icons.downhill_skiing_rounded,
                      size: 18,
                      color: showPistes ? Colors.white : AppTheme.sprucePrimary,
                    ),
                  ),
                ),
              ),
            ),
            // Legend chip bottom-left
            Positioned(
              left: 8,
              bottom: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 10,
                      height: 3.5,
                      color: AppTheme.sprucePrimary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      l10n.gpxLegendKept,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.inkDark,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 10,
                      height: 3.5,
                      color: AppTheme.crimson.withValues(alpha: 0.55),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      l10n.gpxLegendTrimmed,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.inkDark,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrimAnchorBadge extends StatelessWidget {
  final String label;
  final Color color;

  const _TrimAnchorBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2.2),
        boxShadow: const [
          BoxShadow(color: Color(0x40000000), blurRadius: 4),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}
