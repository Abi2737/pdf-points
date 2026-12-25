import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Compact dismissible amber banner shown while recording GPX on Android if
/// battery optimization may throttle background GPS.
class MapBatteryRestrictionBanner extends StatelessWidget {
  final Color surfaceCardColor;
  final AppLocalizations l10n;
  final VoidCallback onOpenSettings;
  final VoidCallback? onDismiss;

  const MapBatteryRestrictionBanner({
    super.key,
    required this.surfaceCardColor,
    required this.l10n,
    required this.onOpenSettings,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('gpx_battery_tip_banner'),
      padding: const EdgeInsets.fromLTRB(10, 6, 4, 6),
      decoration: BoxDecoration(
        color: surfaceCardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.amber.withValues(alpha: 0.65)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1E000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(
            Icons.battery_alert_rounded,
            size: 16,
            color: AppTheme.amber,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              l10n.gpxBatteryTipBanner,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          TextButton(
            key: const Key('gpx_battery_fix_btn'),
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 6),
            ),
            onPressed: onOpenSettings,
            child: Text(
              l10n.gpxBatteryFixBtn,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 11.5,
              ),
            ),
          ),
          if (onDismiss != null)
            IconButton(
              icon: const Icon(Icons.close_rounded, size: 15),
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
              onPressed: onDismiss,
            ),
        ],
      ),
    );
  }
}
