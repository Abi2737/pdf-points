import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/providers/tracking_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Top-left overlay showing the compact live status pill, optional web Wake Lock hint,
/// and recovered local GPX draft banner.
class MapTopStatusOverlay extends StatelessWidget {
  final TrackingState tracking;
  final String statusText;
  final Color surfaceCardColor;
  final Color borderColor;
  final AppLocalizations l10n;
  final VoidCallback onStatusTap;
  final ValueChanged<GpxDraftForTrim> onOpenRecoveredDraft;

  const MapTopStatusOverlay({
    super.key,
    required this.tracking,
    required this.statusText,
    required this.surfaceCardColor,
    required this.borderColor,
    required this.l10n,
    required this.onStatusTap,
    required this.onOpenRecoveredDraft,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 12,
      right: 68,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                onTap: onStatusTap,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: surfaceCardColor,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: borderColor),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x1E000000),
                        blurRadius: 8,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: tracking.isRecordingGpx
                              ? AppTheme.crimson
                              : (tracking.isSearchBoostActive
                                  ? AppTheme.amber
                                  : AppTheme.sprucePrimary),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          statusText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                      if (tracking.isSimulatedDemo) ...[
                        const SizedBox(width: 6),
                        const Text(
                          'DEMO',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.sprucePrimary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (kIsWeb && tracking.isRecordingGpx) ...[
                const SizedBox(height: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: surfaceCardColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: borderColor),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.screen_lock_portrait_outlined,
                        size: 13,
                        color: AppTheme.sprucePrimary,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          l10n.pwaKeepScreenAwakeBanner,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (!tracking.isRecordingGpx &&
                  tracking.recoveredDraft != null) ...[
                const SizedBox(height: 8),
                Container(
                  key: const Key('recovered_gpx_banner'),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: surfaceCardColor,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppTheme.sprucePrimary.withValues(alpha: 0.5),
                    ),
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
                        Icons.restore_rounded,
                        size: 18,
                        color: AppTheme.sprucePrimary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.recoveredGpxBanner(
                            tracking.recoveredDraft!.points.length,
                          ),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      TextButton(
                        key: const Key('open_recovered_gpx_btn'),
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        onPressed: () =>
                            onOpenRecoveredDraft(tracking.recoveredDraft!),
                        child: Text(
                          l10n.trimAndSaveBtn,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
