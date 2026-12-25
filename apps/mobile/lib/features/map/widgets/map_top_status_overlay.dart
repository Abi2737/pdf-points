import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/providers/tracking_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'map_battery_banner.dart';

/// Top-left overlay showing the compact live status pill, interactive
/// Pistes & Lifts explorer chip, optional web Wake Lock hint, and recovered GPX draft.
class MapTopStatusOverlay extends StatelessWidget {
  final TrackingState tracking;
  final String statusText;
  final String? selectedFeatureLabel;
  final Color surfaceCardColor;
  final Color borderColor;
  final AppLocalizations l10n;
  final VoidCallback onStatusTap;
  final VoidCallback onOpenSkiExplorer;
  final VoidCallback? onClearSelectedFeature;
  final ValueChanged<GpxDraftForTrim> onOpenRecoveredDraft;
  final VoidCallback? onOpenBatterySettings;
  final VoidCallback? onDismissBatteryTip;

  const MapTopStatusOverlay({
    super.key,
    required this.tracking,
    required this.statusText,
    this.selectedFeatureLabel,
    required this.surfaceCardColor,
    required this.borderColor,
    required this.l10n,
    required this.onStatusTap,
    required this.onOpenSkiExplorer,
    this.onClearSelectedFeature,
    required this.onOpenRecoveredDraft,
    this.onOpenBatterySettings,
    this.onDismissBatteryTip,
  });

  @override
  Widget build(BuildContext context) {
    final primary = AppTheme.accentPrimary(context);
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
                                  : primary),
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
                        Text(
                          'DEMO',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: primary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              _SkiExplorerChip(
                selectedLabel: selectedFeatureLabel,
                surfaceCardColor: surfaceCardColor,
                borderColor: borderColor,
                primary: primary,
                l10n: l10n,
                onTap: onOpenSkiExplorer,
                onClear: onClearSelectedFeature,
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
                      Icon(
                        Icons.screen_lock_portrait_outlined,
                        size: 13,
                        color: primary,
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
              if (tracking.isRecordingGpx &&
                  tracking.androidBatteryRestricted &&
                  onOpenBatterySettings != null) ...[
                const SizedBox(height: 6),
                MapBatteryRestrictionBanner(
                  surfaceCardColor: surfaceCardColor,
                  l10n: l10n,
                  onOpenSettings: onOpenBatterySettings!,
                  onDismiss: onDismissBatteryTip,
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
                      color: primary.withValues(alpha: 0.5),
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
                      Icon(
                        Icons.restore_rounded,
                        size: 18,
                        color: primary,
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


class _SkiExplorerChip extends StatelessWidget {
  final String? selectedLabel;
  final Color surfaceCardColor;
  final Color borderColor;
  final Color primary;
  final AppLocalizations l10n;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  const _SkiExplorerChip({
    required this.selectedLabel,
    required this.surfaceCardColor,
    required this.borderColor,
    required this.primary,
    required this.l10n,
    required this.onTap,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final hasSelection = selectedLabel != null && selectedLabel!.isNotEmpty;
    return Material(
      color: hasSelection ? primary : surfaceCardColor,
      borderRadius: BorderRadius.circular(18),
      elevation: 2,
      shadowColor: const Color(0x28000000),
      child: InkWell(
        key: const Key('open_ski_explorer_btn'),
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.fromLTRB(11, 7, hasSelection ? 6 : 10, 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: hasSelection ? Colors.white.withValues(alpha: 0.4) : borderColor,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.terrain_rounded,
                size: 15,
                color: hasSelection ? AppTheme.onAccentPrimary(context) : primary,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  hasSelection ? selectedLabel! : l10n.mapSkiExplorerChip,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                    color: hasSelection
                        ? AppTheme.onAccentPrimary(context)
                        : null,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              if (hasSelection && onClear != null)
                GestureDetector(
                  onTap: onClear,
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: Icon(
                      Icons.close_rounded,
                      size: 15,
                      color: AppTheme.onAccentPrimary(context),
                    ),
                  ),
                )
              else
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 16,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.65),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

