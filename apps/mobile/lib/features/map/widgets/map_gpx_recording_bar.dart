import 'package:flutter/material.dart';

import '../../../core/providers/tracking_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Compact floating bottom dock for GPX recording, 3-min instructor location pin sharing,
/// and the Alerts coordination button.
class MapGpxRecordingBar extends StatelessWidget {
  final TrackingState tracking;
  final bool hasCamp;
  final int openAlertsCount;
  final Color surfaceCardColor;
  final Color borderColor;
  final AppLocalizations l10n;
  final VoidCallback onToggleGpxRecording;
  final VoidCallback onToggleLocationShare;
  final VoidCallback onOpenAlertsSheet;

  const MapGpxRecordingBar({
    super.key,
    required this.tracking,
    required this.hasCamp,
    required this.openAlertsCount,
    required this.surfaceCardColor,
    required this.borderColor,
    required this.l10n,
    required this.onToggleGpxRecording,
    required this.onToggleLocationShare,
    required this.onOpenAlertsSheet,
  });

  @override
  Widget build(BuildContext context) {
    final primary = AppTheme.accentPrimary(context);
    final onPrimary = AppTheme.onAccentPrimary(context);
    return Positioned(
      left: 14,
      right: 14,
      bottom: AppTheme.dockClearance(context, extra: 2),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
            decoration: BoxDecoration(
              color: surfaceCardColor,
              borderRadius: BorderRadius.circular(AppTheme.radiusCard),
              border: Border.all(color: borderColor),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x26000000),
                  blurRadius: 16,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                // Rec / Stop GPX
                Expanded(
                  flex: 5,
                  child: FilledButton.icon(
                    key: const Key('toggle_gpx_record_btn'),
                    style: FilledButton.styleFrom(
                      backgroundColor: tracking.isRecordingGpx
                          ? AppTheme.crimson
                          : primary,
                      foregroundColor:
                          tracking.isRecordingGpx ? Colors.white : onPrimary,
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: onToggleGpxRecording,
                    icon: Icon(
                      tracking.isRecordingGpx
                          ? Icons.stop_rounded
                          : Icons.fiber_manual_record_rounded,
                      size: 18,
                    ),
                    label: Text(
                      tracking.isRecordingGpx
                          ? l10n.stopGpxBtn
                          : l10n.recGpxBtn,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13.5),
                    ),
                  ),
                ),
                if (hasCamp) ...[
                  const SizedBox(width: 8),
                  // Battery-smart 3-min Location Share toggle
                  Expanded(
                    flex: 4,
                    child: OutlinedButton.icon(
                      key: const Key('toggle_location_share_btn'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        backgroundColor: tracking.isSharingLocation
                            ? primary.withValues(alpha: 0.14)
                            : null,
                        side: BorderSide(
                          color: tracking.isSearchBoostActive
                              ? AppTheme.amber
                              : primary.withValues(
                                  alpha:
                                      tracking.isSharingLocation ? 0.8 : 0.45,
                                ),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: onToggleLocationShare,
                      icon: Icon(
                        tracking.isSharingLocation
                            ? Icons.share_location_rounded
                            : Icons.location_off_outlined,
                        size: 18,
                        color: tracking.isSearchBoostActive
                            ? AppTheme.amber
                            : primary,
                      ),
                      label: Text(
                        tracking.isSearchBoostActive
                            ? '30s'
                            : (tracking.isSharingLocation
                                ? l10n.pin3mBtn
                                : l10n.pinLocationBtn),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: tracking.isSearchBoostActive
                              ? AppTheme.amber
                              : primary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Compact Alert Icon Button
                  Tooltip(
                    message: l10n.sendAlert,
                    child: InkWell(
                      key: const Key('open_alerts_sheet_btn'),
                      borderRadius: BorderRadius.circular(12),
                      onTap: onOpenAlertsSheet,
                      child: Container(
                        width: 46,
                        height: 44,
                        decoration: BoxDecoration(
                          color: openAlertsCount > 0
                              ? AppTheme.amber.withValues(alpha: 0.14)
                              : primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: openAlertsCount > 0
                                ? AppTheme.amber.withValues(alpha: 0.55)
                                : primary.withValues(alpha: 0.35),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Badge(
                          isLabelVisible: openAlertsCount > 0,
                          backgroundColor: AppTheme.crimson,
                          label: Text('$openAlertsCount'),
                          child: Icon(
                            Icons.campaign_rounded,
                            size: 22,
                            color: openAlertsCount > 0
                                ? AppTheme.amber
                                : primary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
