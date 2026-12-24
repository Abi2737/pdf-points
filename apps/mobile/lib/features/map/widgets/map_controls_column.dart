import 'package:flutter/material.dart';

import '../../../domain/logic/poiana_tile_math.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'map_ui_primitives.dart';

/// Top-right vertical stack of compact map tool buttons:
/// OpenSnowMap pistes overlay, Vector ↔ Satellite HD base toggle,
/// Postăvarul-Up ↔ North-Up orientation toggle, center on live GPS, and GPX tracks.
class MapControlsColumn extends StatelessWidget {
  final PoianaMapBaseMode baseMode;
  final bool postavaruUp;
  final bool showPistesLayer;
  final bool hasCurrentPosition;
  final int savedTracksCount;
  final bool hasHighlightedTrack;
  final Color surfaceCardColor;
  final Color borderColor;
  final AppLocalizations l10n;
  final VoidCallback onToggleBaseMode;
  final VoidCallback onToggleOrientation;
  final VoidCallback onTogglePistes;
  final VoidCallback onCenterGps;
  final VoidCallback onOpenGpxTracks;

  const MapControlsColumn({
    super.key,
    required this.baseMode,
    required this.postavaruUp,
    required this.showPistesLayer,
    required this.hasCurrentPosition,
    required this.savedTracksCount,
    required this.hasHighlightedTrack,
    required this.surfaceCardColor,
    required this.borderColor,
    required this.l10n,
    required this.onToggleBaseMode,
    required this.onToggleOrientation,
    required this.onTogglePistes,
    required this.onCenterGps,
    required this.onOpenGpxTracks,
  });

  @override
  Widget build(BuildContext context) {
    final isSatellite = baseMode == PoianaMapBaseMode.satellite;
    return Positioned(
      top: 0,
      right: 12,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Column(
            children: [
              MapIconFab(
                key: const Key('toggle_pistes_btn'),
                tooltip: l10n.openSnowMapPistesTooltip,
                icon: Icons.downhill_skiing_rounded,
                active: showPistesLayer,
                surfaceColor: surfaceCardColor,
                borderColor: borderColor,
                onTap: onTogglePistes,
              ),
              const SizedBox(height: 8),
              MapIconFab(
                key: const Key('toggle_map_base_btn'),
                tooltip: isSatellite
                    ? l10n.mapBaseSatelliteTooltip
                    : l10n.mapBaseVectorTooltip,
                icon: Icons.satellite_alt_rounded,
                active: isSatellite,
                surfaceColor: surfaceCardColor,
                borderColor: borderColor,
                onTap: onToggleBaseMode,
              ),
              const SizedBox(height: 8),
              MapIconFab(
                key: const Key('toggle_map_orientation_btn'),
                tooltip: postavaruUp
                    ? l10n.mapOrientationPostavaruUpTooltip
                    : l10n.mapOrientationNorthUpTooltip,
                icon: postavaruUp
                    ? Icons.landscape_rounded
                    : Icons.explore_outlined,
                active: postavaruUp,
                surfaceColor: surfaceCardColor,
                borderColor: borderColor,
                onTap: onToggleOrientation,
              ),
              const SizedBox(height: 8),
              MapIconFab(
                key: const Key('center_map_btn'),
                tooltip: l10n.myLocationGpsTooltip,
                icon: Icons.my_location_rounded,
                active: hasCurrentPosition,
                surfaceColor: surfaceCardColor,
                borderColor: borderColor,
                onTap: onCenterGps,
              ),
              const SizedBox(height: 8),
              MapIconFab(
                key: const Key('open_gpx_tracks_btn'),
                tooltip: l10n.tabGpx,
                icon: Icons.route_rounded,
                badgeCount: savedTracksCount,
                active: hasHighlightedTrack,
                surfaceColor: surfaceCardColor,
                borderColor: borderColor,
                onTap: onOpenGpxTracks,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
