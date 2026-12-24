import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/l10n_formatters.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/ui/alpine_dropdown_field.dart';
import '../../../domain/logic/gpx_logic.dart';
import '../../../domain/models/tracking_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'elevation_trim_scrubber.dart';

/// Auto-trim suggestion banner with 1-tap toggle between suggested bounds and full track.
class GpxTrimAutoSuggestionBanner extends StatelessWidget {
  final String explanation;
  final bool isAtFullTrack;
  final AppLocalizations l10n;
  final VoidCallback onToggleSuggestion;

  const GpxTrimAutoSuggestionBanner({
    super.key,
    required this.explanation,
    required this.isAtFullTrack,
    required this.l10n,
    required this.onToggleSuggestion,
  });

  @override
  Widget build(BuildContext context) {
    final primary = AppTheme.accentPrimary(context);
    return Container(
      key: const Key('auto_trim_suggestion_banner'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: primary.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.auto_fix_high_rounded,
            size: 18,
            color: primary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              explanation,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            key: const Key('trim_suggestion_toggle_btn'),
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            onPressed: onToggleSuggestion,
            child: Text(
              isAtFullTrack ? l10n.gpxApplySuggestionBtn : l10n.gpxFullTrackBtn,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

/// Start/Finish timestamp header row + audio-style ElevationTrimScrubber.
class GpxTrimScrubberSection extends StatelessWidget {
  final List<GpxPoint> points;
  final int startIndex;
  final int endIndex;
  final AppLocalizations l10n;
  final void Function(int startIndex, int endIndex) onRangeChanged;

  const GpxTrimScrubberSection({
    super.key,
    required this.points,
    required this.startIndex,
    required this.endIndex,
    required this.l10n,
    required this.onRangeChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxIdx = points.length - 1;
    final keptCount = endIndex - startIndex + 1;
    final startPt = points[startIndex];
    final endPt = points[endIndex];
    final timeFmt = DateFormat('HH:mm:ss');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                startPt.altitudeM != 0
                    ? 'S: ${timeFmt.format(startPt.timestamp.toLocal())} · ${startPt.altitudeM.round()}m'
                    : 'S: ${timeFmt.format(startPt.timestamp.toLocal())}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.accentPrimary(context),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '$keptCount/${points.length} ${l10n.ptsUnit}',
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
                fontSize: 11.5,
              ),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                endPt.altitudeM != 0
                    ? 'F: ${timeFmt.format(endPt.timestamp.toLocal())} · ${endPt.altitudeM.round()}m'
                    : 'F: ${timeFmt.format(endPt.timestamp.toLocal())}',
                textAlign: TextAlign.right,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.crimson,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (maxIdx >= 1)
          ElevationTrimScrubber(
            key: const Key('gpx_elevation_trim_scrubber'),
            points: points,
            startIndex: startIndex,
            endIndex: endIndex,
            speedLabel: l10n.gpxSpeedLabel,
            onChanged: onRangeChanged,
          ),
      ],
    );
  }
}

/// Live stats pills, editable track title + Strava activity dropdown, and save/export/discard actions.
class GpxTrimControls extends StatelessWidget {
  final GpxTrackStats stats;
  final String initialTrackName;
  final GpxActivityType activityType;
  final bool busy;
  final AppLocalizations l10n;
  final ValueChanged<String> onTrackNameChanged;
  final ValueChanged<GpxActivityType> onActivityTypeChanged;
  final VoidCallback onSaveAndShare;
  final VoidCallback onSaveAndDownload;
  final VoidCallback onSaveOnly;
  final VoidCallback onDiscard;

  const GpxTrimControls({
    super.key,
    required this.stats,
    required this.initialTrackName,
    required this.activityType,
    required this.busy,
    required this.l10n,
    required this.onTrackNameChanged,
    required this.onActivityTypeChanged,
    required this.onSaveAndShare,
    required this.onSaveAndDownload,
    required this.onSaveOnly,
    required this.onDiscard,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Live recalculated stats
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            _StatPill(
              icon: Icons.straighten_rounded,
              label: '${stats.distanceKm} km',
            ),
            _StatPill(
              icon: Icons.south_east_rounded,
              label: '${stats.verticalDropM.toInt()} m↓',
            ),
            _StatPill(
              icon: Icons.speed_rounded,
              label: '${stats.maxSpeedKmh} km/h',
            ),
            _StatPill(
              icon: Icons.timer_outlined,
              label: '${stats.durationMinutes} min',
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Editable track name & Strava activity type
        TextFormField(
          key: const Key('gpx_track_name_input'),
          initialValue: initialTrackName,
          onChanged: onTrackNameChanged,
          decoration: InputDecoration(
            labelText: l10n.gpxTrackTitleLabel,
            isDense: true,
          ),
        ),
        const SizedBox(height: 10),
        AlpineDropdownField<GpxActivityType>(
          key: const Key('gpx_activity_type_dropdown'),
          value: activityType,
          isDense: true,
          labelText: l10n.gpxActivityTypeLabel,
          items: GpxActivityType.values
              .map(
                (t) => AlpineDropdownItem<GpxActivityType>(
                  value: t,
                  label: t.localizedLabel(l10n),
                ),
              )
              .toList(),
          onChanged: onActivityTypeChanged,
        ),
        const SizedBox(height: 14),

        // Save & Share / Download / Save only / Discard buttons
        FilledButton.icon(
          key: const Key('trim_save_and_share_btn'),
          onPressed: busy ? null : onSaveAndShare,
          icon: busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.ios_share_rounded, size: 19),
          label: Text(l10n.gpxSaveAndShareBtn),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                key: const Key('trim_download_gpx_btn'),
                onPressed: busy ? null : onSaveAndDownload,
                icon: const Icon(Icons.download_rounded, size: 18),
                label: Text(
                  l10n.gpxDownloadBtn,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(
                key: const Key('trim_save_only_btn'),
                onPressed: busy ? null : onSaveOnly,
                child: Text(
                  l10n.gpxSaveOnlyBtn,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Center(
          child: TextButton.icon(
            key: const Key('trim_discard_btn'),
            style: TextButton.styleFrom(foregroundColor: AppTheme.crimson),
            onPressed: busy ? null : onDiscard,
            icon: const Icon(Icons.delete_outline, size: 18),
            label: Text(l10n.gpxDiscardBtn),
          ),
        ),
      ],
    );
  }
}

class _StatPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _StatPill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final primary = AppTheme.accentPrimary(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: primary),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: primary,
            ),
          ),
        ],
      ),
    );
  }
}
