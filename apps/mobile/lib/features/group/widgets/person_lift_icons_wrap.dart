import 'package:flutter/material.dart';

import '../../../core/constants/poiana_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/models/lift_models.dart';

/// Compact chronological strip of lift icons taken by a participant on the selected day.
class PersonLiftIconsWrap extends StatelessWidget {
  final String personId;
  final List<LiftEvent> events;

  const PersonLiftIconsWrap({
    super.key,
    required this.personId,
    required this.events,
  });

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) return const SizedBox.shrink();
    final iconColor = AppTheme.accentPrimary(context).withValues(alpha: 0.85);

    return Wrap(
      key: Key('person_lift_icons_$personId'),
      spacing: 4,
      runSpacing: 3,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: events.map((ev) {
        final isDirectRon = ev.pricingMode == LiftPricingMode.directRon;
        final assetPath = kLiftIcons[ev.liftType] ?? kLiftIcons.values.first;
        return Tooltip(
          message: ev.liftName,
          child: isDirectRon
              ? const Icon(
                  Icons.payments_outlined,
                  size: 16,
                  color: AppTheme.emerald,
                )
              : Image.asset(
                  assetPath,
                  width: 17,
                  height: 17,
                  color: iconColor,
                  errorBuilder: (_, __, ___) => Icon(
                    Icons.cable_rounded,
                    size: 16,
                    color: iconColor,
                  ),
                ),
        );
      }).toList(),
    );
  }
}
