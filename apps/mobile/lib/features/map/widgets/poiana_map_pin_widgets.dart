import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/models/poiana_ski_map_models.dart';

/// Compact circular spruce badge (`A`–`J`) or expanded pill when selected.
class PoianaLiftPinBadge extends StatelessWidget {
  final PoianaLiftGeometry lift;
  final bool isSelected;

  const PoianaLiftPinBadge({
    super.key,
    required this.lift,
    required this.isSelected,
  });

  @override
  Widget build(BuildContext context) {
    if (!isSelected) {
      return Container(
        width: 21,
        height: 21,
        decoration: BoxDecoration(
          color: AppTheme.sprucePrimary,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 1.5),
          boxShadow: const [
            BoxShadow(
              color: Color(0x38000000),
              blurRadius: 4,
              offset: Offset(0, 1),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Text(
          lift.code,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 10,
            fontWeight: FontWeight.w900,
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(3, 2, 7, 2),
      decoration: BoxDecoration(
        color: AppTheme.sprucePrimary,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x45000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 16,
            height: 16,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              lift.code,
              style: const TextStyle(
                color: AppTheme.sprucePrimary,
                fontSize: 9.5,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              lift.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Subtle halo-text piste label or vibrant selected piste pill.
class PoianaPistePinLabel extends StatelessWidget {
  final String name;
  final Color color;
  final bool isBlack;
  final bool darkSurface;
  final bool isSelected;

  const PoianaPistePinLabel({
    super.key,
    required this.name,
    required this.color,
    required this.isBlack,
    required this.darkSurface,
    required this.isSelected,
  });

  @override
  Widget build(BuildContext context) {
    if (isSelected) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: isBlack ? const Color(0xFF111827) : color,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: Colors.white, width: 1.5),
          boxShadow: const [
            BoxShadow(
              color: Color(0x45000000),
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      );
    }

    final textColor = darkSurface ? Colors.white : const Color(0xFF111827);
    final haloColor =
        darkSurface ? const Color(0xDD091113) : const Color(0xEEFFFFFF);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: isBlack && darkSurface ? const Color(0xFF0B0F14) : color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 1),
          ),
        ),
        const SizedBox(width: 3),
        Flexible(
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 9.8,
              fontWeight: FontWeight.w800,
              color: textColor,
              shadows: [
                Shadow(color: haloColor, blurRadius: 3),
                Shadow(color: haloColor, offset: const Offset(0.8, 0.8)),
                Shadow(color: haloColor, offset: const Offset(-0.8, -0.8)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Curated Poiana Brașov alpine peak badge or compact meeting-point icon pin.
class PoianaLandmarkPin extends StatelessWidget {
  final PoianaLandmark landmark;
  final bool darkSurface;
  final bool isSelected;

  const PoianaLandmarkPin({
    super.key,
    required this.landmark,
    required this.darkSurface,
    required this.isSelected,
  });

  @override
  Widget build(BuildContext context) {
    if (landmark.kind == PoianaLandmarkKind.peak) {
      return Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: AppTheme.sprucePrimary,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.white,
              width: isSelected ? 2.0 : 1.2,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x38000000),
                blurRadius: 5,
                offset: Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.landscape_rounded, size: 12, color: Colors.white),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  landmark.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.2,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final (icon, badgeColor) = switch (landmark.kind) {
      PoianaLandmarkKind.chalet => (
          Icons.cabin_rounded,
          const Color(0xFFD97706),
        ),
      PoianaLandmarkKind.lake => (
          Icons.water_rounded,
          const Color(0xFF0284C7),
        ),
      PoianaLandmarkKind.rescue => (
          Icons.medical_services_rounded,
          AppTheme.crimson,
        ),
      PoianaLandmarkKind.parking => (
          Icons.directions_bus_rounded,
          AppTheme.sprucePrimary,
        ),
      PoianaLandmarkKind.peak => (
          Icons.landscape_rounded,
          AppTheme.sprucePrimary,
        ),
    };

    final shortLabel = landmark.name.replaceAll(' · 1600 m', '');
    final textColor = darkSurface ? Colors.white : const Color(0xFF0F172A);
    final haloColor =
        darkSurface ? const Color(0xE0091113) : const Color(0xF0FFFFFF);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: isSelected ? 28 : 22,
          height: isSelected ? 28 : 22,
          decoration: BoxDecoration(
            color: badgeColor,
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white,
              width: isSelected ? 2.2 : 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: isSelected
                    ? badgeColor.withValues(alpha: 0.55)
                    : const Color(0x38000000),
                blurRadius: isSelected ? 8 : 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Icon(
            icon,
            size: isSelected ? 15 : 12,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 1),
        Text(
          shortLabel,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: isSelected ? 10.2 : 9.4,
            fontWeight: FontWeight.w800,
            color: textColor,
            shadows: [
              Shadow(color: haloColor, blurRadius: 3),
              Shadow(color: haloColor, offset: const Offset(0.9, 0.9)),
              Shadow(color: haloColor, offset: const Offset(-0.9, -0.9)),
              Shadow(color: haloColor, offset: const Offset(0.9, -0.9)),
              Shadow(color: haloColor, offset: const Offset(-0.9, 0.9)),
            ],
          ),
        ),
      ],
    );
  }
}
