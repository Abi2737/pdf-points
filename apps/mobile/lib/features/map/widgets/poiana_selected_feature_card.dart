import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/logic/poiana_geo_corridors.dart';
import '../../../domain/models/camp_models.dart';
import '../../../domain/models/poiana_ski_map_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'poiana_ski_overlay_layer.dart';

/// Compact floating card above [MapGpxRecordingBar] displaying details of the
/// currently highlighted Poiana Brașov piste, lift, or meeting point.
class PoianaSelectedFeatureCard extends StatelessWidget {
  final PoianaSkiMapData data;
  final PoianaMapSelection selection;
  final List<LiftDefinition> liftCatalog;
  final Color surfaceCardColor;
  final Color borderColor;
  final AppLocalizations l10n;
  final VoidCallback onFocus;
  final VoidCallback onClear;

  const PoianaSelectedFeatureCard({
    super.key,
    required this.data,
    required this.selection,
    required this.liftCatalog,
    required this.surfaceCardColor,
    required this.borderColor,
    required this.l10n,
    required this.onFocus,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final resolved = _resolveDisplay(isDark: isDark);
    if (resolved == null) return const SizedBox.shrink();

    return Positioned(
      left: 14,
      right: 14,
      bottom: AppTheme.dockClearance(context, extra: 70),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Container(
            key: const Key('selected_map_feature_card'),
            padding: const EdgeInsets.fromLTRB(12, 9, 6, 9),
            decoration: BoxDecoration(
              color: surfaceCardColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: resolved.accent.withValues(alpha: 0.55),
                width: 1.4,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x28000000),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                resolved.leading,
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        resolved.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        resolved.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.8,
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.72),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  key: const Key('focus_selected_feature_btn'),
                  tooltip: l10n.centerMapBtn,
                  visualDensity: VisualDensity.compact,
                  onPressed: onFocus,
                  icon: Icon(
                    Icons.center_focus_strong_rounded,
                    size: 20,
                    color: AppTheme.accentPrimary(context),
                  ),
                ),
                IconButton(
                  key: const Key('clear_selected_feature_btn'),
                  tooltip: l10n.mapClearSelectionTooltip,
                  visualDensity: VisualDensity.compact,
                  onPressed: onClear,
                  icon: const Icon(Icons.close_rounded, size: 20),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  ({Widget leading, String title, String subtitle, Color accent})?
      _resolveDisplay({required bool isDark}) {
    switch (selection.kind) {
      case PoianaSelectionKind.piste:
        final piste = data.pisteById(selection.id);
        if (piste == null) return null;
        final color = PoianaSkiOverlayLayer.pisteColor(
          piste.difficulty,
          isDark: isDark,
        );
        final isBlack = piste.difficulty == PisteDifficulty.black;
        final diffText = switch (piste.difficulty) {
          PisteDifficulty.blue => l10n.mapPisteDiffBlue,
          PisteDifficulty.red => l10n.mapPisteDiffRed,
          PisteDifficulty.black => l10n.mapPisteDiffBlack,
        };
        final kmStr = piste.lengthM >= 1000
            ? '${(piste.lengthM / 1000).toStringAsFixed(1)} km'
            : '${piste.lengthM} m';
        return (
          leading: Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: (isDark && isBlack ? Colors.white : color)
                  .withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Container(
              width: 13,
              height: 13,
              decoration: BoxDecoration(
                color: isDark && isBlack ? const Color(0xFF0B0F14) : color,
                shape: BoxShape.circle,
                border: isDark && isBlack
                    ? Border.all(color: Colors.white70, width: 1.2)
                    : null,
              ),
            ),
          ),
          title: piste.name,
          subtitle: '$diffText · $kmStr · ${piste.verticalDropM} m↓',
          accent: isDark && isBlack ? Colors.white70 : color,
        );
      case PoianaSelectionKind.lift:
        final lift = data.liftById(selection.id);
        if (lift == null) return null;
        final kindText = switch (lift.kind) {
          PoianaLiftKind.cableCar => l10n.mapLiftKindCableCar,
          PoianaLiftKind.gondola => l10n.mapLiftKindGondola,
          PoianaLiftKind.chairLift => l10n.mapLiftKindChair,
          PoianaLiftKind.platter => l10n.mapLiftKindPlatter,
        };
        final def = liftCatalog.where((l) => l.id == lift.id).firstOrNull;
        final ptsPart =
            def != null ? ' · ${def.defaultPoints} ${l10n.ptsUnit}' : '';
        return (
          leading: Container(
            width: 30,
            height: 30,
            decoration: const BoxDecoration(
              color: AppTheme.sprucePrimary,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              lift.code,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 13,
              ),
            ),
          ),
          title: '${lift.name} (${lift.code})',
          subtitle: '$kindText$ptsPart',
          accent: AppTheme.sprucePrimary,
        );
      case PoianaSelectionKind.landmark:
        final lm = data.landmarkById(selection.id);
        if (lm == null) return null;
        final (icon, color, sub) = switch (lm.kind) {
          PoianaLandmarkKind.chalet => (
              Icons.cabin_rounded,
              const Color(0xFFD97706),
              l10n.mapLandmarkMeetingPoint,
            ),
          PoianaLandmarkKind.lake => (
              Icons.water_rounded,
              const Color(0xFF0284C7),
              l10n.mapLandmarkMeetingPoint,
            ),
          PoianaLandmarkKind.rescue => (
              Icons.medical_services_rounded,
              AppTheme.crimson,
              l10n.mapLandmarkRescueHint,
            ),
          PoianaLandmarkKind.parking => (
              Icons.directions_bus_rounded,
              AppTheme.sprucePrimary,
              l10n.mapLandmarkParkingHint,
            ),
          PoianaLandmarkKind.peak => (
              Icons.landscape_rounded,
              AppTheme.sprucePrimary,
              l10n.mapLandmarkPeakHint,
            ),
        };
        return (
          leading: Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 17, color: color),
          ),
          title: lm.name,
          subtitle: sub,
          accent: color,
        );
    }
  }
}
