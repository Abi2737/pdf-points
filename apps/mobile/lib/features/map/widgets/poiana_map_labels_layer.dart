import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/logic/poiana_geo_corridors.dart';

/// Renders always-upright (`rotate: true`) Flutter labels for Poiana Brașov
/// landmarks, pistes, and lift stations so text stays 100% readable when the
/// map is rotated South-Up (Vârful Postăvarul at the top of the screen).
class PoianaMapLabelsLayer extends StatelessWidget {
  final double zoom;
  final bool showPisteAndLiftLabels;
  final bool showSecondaryLandmarks;

  const PoianaMapLabelsLayer({
    super.key,
    required this.zoom,
    this.showPisteAndLiftLabels = true,
    this.showSecondaryLandmarks = true,
  });

  static const List<
      ({
        LatLng point,
        String label,
        IconData icon,
        bool isPeak,
        bool showInVectorMode,
      })> _landmarks = [
    (
      point: LatLng(45.5665, 25.5655),
      label: 'Vf. Postăvarul · 1799 m',
      icon: Icons.landscape_rounded,
      isPeak: true,
      showInVectorMode: true,
    ),
    (
      point: LatLng(45.5734, 25.5546),
      label: 'Cabana Postăvarul · 1600 m',
      icon: Icons.cabin_rounded,
      isPeak: false,
      showInVectorMode: true,
    ),
    (
      point: LatLng(45.5940, 25.5535),
      label: 'Poiana Brașov',
      icon: Icons.location_city_rounded,
      isPeak: false,
      showInVectorMode: false,
    ),
  ];

  static const List<
      ({
        LatLng point,
        String name,
        PisteDifficulty difficulty,
        double minZoom,
      })> _pisteLabels = [
    (
      point: LatLng(45.5838, 25.5508),
      name: 'Drumul Roșu',
      difficulty: PisteDifficulty.blue,
      minZoom: 13.2,
    ),
    (
      point: LatLng(45.5798, 25.5572),
      name: 'Sulinar',
      difficulty: PisteDifficulty.red,
      minZoom: 13.2,
    ),
    (
      point: LatLng(45.5812, 25.5446),
      name: 'Lupului',
      difficulty: PisteDifficulty.black,
      minZoom: 13.2,
    ),
    (
      point: LatLng(45.5754, 25.5632),
      name: 'Kanzel',
      difficulty: PisteDifficulty.black,
      minZoom: 13.6,
    ),
    (
      point: LatLng(45.5712, 25.5610),
      name: 'Ruia',
      difficulty: PisteDifficulty.black,
      minZoom: 14.0,
    ),
    (
      point: LatLng(45.5825, 25.5612),
      name: 'Subteleferic',
      difficulty: PisteDifficulty.black,
      minZoom: 13.6,
    ),
    (
      point: LatLng(45.5898, 25.5553),
      name: 'Bradul',
      difficulty: PisteDifficulty.blue,
      minZoom: 14.2,
    ),
    (
      point: LatLng(45.5906, 25.5511),
      name: 'Stadion',
      difficulty: PisteDifficulty.blue,
      minZoom: 14.2,
    ),
  ];

  static const List<
      ({LatLng point, String code, String name, double minZoom})> _liftLabels =
      [
    (
      point: LatLng(45.5890, 25.5596),
      code: 'A',
      name: 'Capra Neagră',
      minZoom: 13.4,
    ),
    (
      point: LatLng(45.5866, 25.5568),
      code: 'B',
      name: 'Kanzel',
      minZoom: 14.0,
    ),
    (
      point: LatLng(45.5876, 25.5528),
      code: 'C',
      name: 'Postăvarul Express',
      minZoom: 13.4,
    ),
    (
      point: LatLng(45.5786, 25.5535),
      code: 'J',
      name: 'Ruia',
      minZoom: 13.4,
    ),
    (
      point: LatLng(45.5863, 25.5438),
      code: 'I',
      name: 'Lupului',
      minZoom: 13.4,
    ),
    (
      point: LatLng(45.5914, 25.5562),
      code: 'D',
      name: 'Bradul',
      minZoom: 14.5,
    ),
    (
      point: LatLng(45.5916, 25.5502),
      code: 'H',
      name: 'Stadion',
      minZoom: 14.5,
    ),
  ];

  Color _difficultyColor(PisteDifficulty difficulty) {
    switch (difficulty) {
      case PisteDifficulty.blue:
        return const Color(0xFF2563EB);
      case PisteDifficulty.red:
        return AppTheme.crimson;
      case PisteDifficulty.black:
        return const Color(0xFF1F2937);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark
        ? const Color(0xEB132020)
        : Colors.white.withValues(alpha: 0.94);
    final fg = isDark ? const Color(0xFFF1F7F7) : AppTheme.inkDark;
    final border = isDark
        ? const Color(0x55FFFFFF)
        : AppTheme.sprucePrimary.withValues(alpha: 0.25);

    final markers = <Marker>[];

    // 1. Key Poiana Brașov & Postăvarul landmarks
    for (final lm in _landmarks) {
      if (!lm.showInVectorMode && !showSecondaryLandmarks) continue;
      markers.add(
        Marker(
          point: lm.point,
          width: 175,
          height: 26,
          rotate: true,
          child: IgnorePointer(
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: lm.isPeak ? AppTheme.sprucePrimary : bg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: lm.isPeak
                        ? Colors.white.withValues(alpha: 0.7)
                        : border,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x28000000),
                      blurRadius: 4,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      lm.icon,
                      size: 12,
                      color: lm.isPeak
                          ? Colors.white
                          : AppTheme.accentPrimary(context),
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        lm.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: lm.isPeak ? Colors.white : fg,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    if (showPisteAndLiftLabels) {
      // 2. Piste difficulty pills
      for (final p in _pisteLabels) {
        if (zoom < p.minZoom) continue;
        final isBlack = p.difficulty == PisteDifficulty.black;
        final dotColor = _difficultyColor(p.difficulty);
        final pillBorderColor = isDark && isBlack
            ? Colors.white.withValues(alpha: 0.45)
            : dotColor.withValues(alpha: 0.55);
        markers.add(
          Marker(
            point: p.point,
            width: 112,
            height: 22,
            rotate: true,
            child: IgnorePointer(
              child: Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: pillBorderColor),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: isDark && isBlack
                              ? const Color(0xFF090D12)
                              : dotColor,
                          shape: BoxShape.circle,
                          border: isDark && isBlack
                              ? Border.all(
                                  color: Colors.white.withValues(alpha: 0.8),
                                  width: 1,
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          p.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 9.8,
                            fontWeight: FontWeight.w700,
                            color: fg,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      }

      // 3. Lift station letter badges
      for (final l in _liftLabels) {
        if (zoom < l.minZoom) continue;
        markers.add(
          Marker(
            point: l.point,
            width: 136,
            height: 22,
            rotate: true,
            child: IgnorePointer(
              child: Center(
                child: Container(
                  padding: const EdgeInsets.fromLTRB(2, 2, 6, 2),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 15,
                        height: 15,
                        decoration: const BoxDecoration(
                          color: AppTheme.sprucePrimary,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          l.code,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          l.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: fg,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      }
    }

    return MarkerLayer(markers: markers);
  }
}
