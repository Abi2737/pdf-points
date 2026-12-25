import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/providers/tracking_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/logic/gpx_logic.dart';
import '../../../domain/models/tracking_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'map_alert_helpers.dart';

/// Builds saved GPX track polylines plus the active live recording polyline.
List<Polyline> buildMapPolylines({
  required List<GpxTrack> savedTracks,
  required String? highlightedTrackId,
  required List<GpxPoint> activeTrackPoints,
}) {
  final polylines = <Polyline>[];
  for (final track in savedTracks) {
    final decoded = GpxLogic.decodePolyline(track.simplifiedPolyline);
    if (decoded.length < 2) continue;
    final isSelected = highlightedTrackId == track.id ||
        (highlightedTrackId == null && track == savedTracks.first);
    for (final seg in GpxLogic.splitCoordinateSegments(decoded)) {
      if (seg.length < 2) continue;
      polylines.add(
        Polyline(
          points: seg.map((c) => LatLng(c.lat, c.lng)).toList(),
          strokeWidth: isSelected ? 4.5 : 2.8,
          color: isSelected
              ? AppTheme.sprucePrimary
              : AppTheme.sprucePrimary.withValues(alpha: 0.45),
          borderStrokeWidth: isSelected ? 1.8 : 0,
          borderColor: Colors.white,
        ),
      );
    }
  }

  for (final seg in GpxLogic.splitTrackSegments(activeTrackPoints)) {
    if (seg.length < 2) continue;
    polylines.add(
      Polyline(
        points: seg.map((p) => LatLng(p.lat, p.lng)).toList(),
        strokeWidth: 5.0,
        color: AppTheme.crimson,
        borderStrokeWidth: 2.0,
        borderColor: Colors.white,
      ),
    );
  }
  return polylines;
}

/// Builds compact instructor pins, the user's live GPS dot, and active alert pins.
List<Marker> buildMapMarkers({
  required List<LiveLocation> otherInstructors,
  required List<CampAlert> openAlerts,
  required TrackingState tracking,
  required AppLocalizations l10n,
  required void Function(LiveLocation loc)? onInstructorTap,
  required void Function(CampAlert alert)? onAlertTap,
}) {
  final markers = <Marker>[];

  for (final loc in otherInstructors) {
    final age = mapRelativeMinutes(loc.updatedAt, l10n);
    markers.add(
      Marker(
        point: LatLng(loc.lat, loc.lng),
        width: 92,
        height: 58,
        alignment: Alignment.center,
        rotate: true,
        child: GestureDetector(
          key: Key('instructor_pin_${loc.instructorUid}'),
          onTap: onInstructorTap != null ? () => onInstructorTap(loc) : null,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppTheme.sprucePrimary,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2.2),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x38000000),
                      blurRadius: 5,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Text(
                  mapInstructorInitials(loc.instructorName),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppTheme.sprucePrimary.withValues(alpha: 0.35),
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x22000000),
                      blurRadius: 3,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
                child: Text(
                  age.isEmpty
                      ? mapInstructorFirstName(loc.instructorName)
                      : '${mapInstructorFirstName(loc.instructorName)} · $age',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.inkDark,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  if (tracking.currentPosition != null) {
    markers.add(
      Marker(
        point: LatLng(
          tracking.currentPosition!.lat,
          tracking.currentPosition!.lng,
        ),
        width: 28,
        height: 28,
        rotate: true,
        child: Container(
          decoration: BoxDecoration(
            color: tracking.isRecordingGpx
                ? AppTheme.crimson
                : AppTheme.sprucePrimary,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: const [
              BoxShadow(
                color: Color(0x44000000),
                blurRadius: 6,
              ),
            ],
          ),
        ),
      ),
    );
  }

  for (final alert in openAlerts) {
    if (alert.lat == null || alert.lng == null) continue;
    final col = mapAlertColor(alert.type);
    markers.add(
      Marker(
        point: LatLng(alert.lat!, alert.lng!),
        width: 34,
        height: 34,
        rotate: true,
        child: GestureDetector(
          key: Key('alert_pin_${alert.id}'),
          onTap: onAlertTap != null ? () => onAlertTap(alert) : null,
          child: Container(
            decoration: BoxDecoration(
              color: col,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2.2),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x40000000),
                  blurRadius: 5,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child:
                Icon(mapAlertIcon(alert.type), color: Colors.white, size: 17),
          ),
        ),
      ),
    );
  }

  return markers;
}
