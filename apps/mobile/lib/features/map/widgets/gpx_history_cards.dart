import 'package:flutter/material.dart';

import '../../../core/providers/tracking_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/logic/camp_logic.dart';
import '../../../domain/models/tracking_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'map_ui_primitives.dart';

/// Card displaying an unsaved local GPX draft (ready to resume Trim & Save or delete).
class GpxPendingDraftCard extends StatelessWidget {
  final GpxDraftForTrim draft;
  final AppLocalizations l10n;
  final VoidCallback onOpenTrim;
  final VoidCallback onDelete;

  const GpxPendingDraftCard({
    super.key,
    required this.draft,
    required this.l10n,
    required this.onOpenTrim,
    required this.onDelete,
  });

  String _formatDateTime(DateTime dt) {
    final local = dt.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final mon = local.month.toString().padLeft(2, '0');
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '$day.$mon · $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final stats = draft.stats;
    return Container(
      key: Key('gpx_draft_card_${draft.id}'),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.amber.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.amber.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.pending_actions_rounded,
                color: AppTheme.amber,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${_formatDateTime(draft.startedAt)} · ${l10n.gpxHistoryDraftPointsLabel(draft.points.length)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                  ),
                ),
              ),
              IconButton(
                key: Key('delete_draft_btn_${draft.id}'),
                tooltip: l10n.discardGpxConfirmBtn,
                visualDensity: VisualDensity.compact,
                onPressed: onDelete,
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  size: 19,
                  color: AppTheme.crimson,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              MapMetaChip(
                icon: Icons.straighten_rounded,
                label: '${stats.distanceKm} km',
              ),
              MapMetaChip(
                icon: Icons.south_east_rounded,
                label: '${stats.verticalDropM.toInt()} m↓',
              ),
              MapMetaChip(
                icon: Icons.timer_outlined,
                label: '${stats.durationMinutes} min',
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: Key('resume_draft_trim_btn_${draft.id}'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 40),
              ),
              onPressed: onOpenTrim,
              icon: const Icon(Icons.content_cut_rounded, size: 17),
              label: Text(l10n.trimAndSaveBtn),
            ),
          ),
        ],
      ),
    );
  }
}

/// Reusable card displaying a saved GPX track with map focus, Strava export,
/// optional Re-Trim, and optional delete actions.
class GpxSavedTrackCard extends StatelessWidget {
  final GpxTrack track;
  final AppLocalizations l10n;
  final bool isHighlighted;
  final String? sourceTag;
  final VoidCallback onShowOnMap;
  final VoidCallback onShareStrava;
  final VoidCallback onDownload;
  final VoidCallback? onReTrim;
  final VoidCallback? onDelete;

  const GpxSavedTrackCard({
    super.key,
    required this.track,
    required this.l10n,
    this.isHighlighted = false,
    this.sourceTag,
    required this.onShowOnMap,
    required this.onShareStrava,
    required this.onDownload,
    this.onReTrim,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final primary = AppTheme.accentPrimary(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      key: Key('gpx_saved_card_${track.id}'),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isHighlighted
            ? primary.withValues(alpha: 0.08)
            : Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isHighlighted
              ? primary
              : (isDark ? const Color(0xFF283D42) : const Color(0xFFD5E0E5)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.route_rounded, color: primary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${track.groupName ?? track.instructorName} · ${CampLogic.formatIsoDateDisplay(track.day)}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13.8,
                  ),
                ),
              ),
              if (sourceTag != null) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    sourceTag!,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: primary,
                    ),
                  ),
                ),
              ],
              if (onDelete != null)
                IconButton(
                  key: Key('delete_saved_track_btn_${track.id}'),
                  tooltip: l10n.delete,
                  visualDensity: VisualDensity.compact,
                  onPressed: onDelete,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 19,
                    color: AppTheme.crimson,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              MapMetaChip(
                icon: Icons.straighten_rounded,
                label: '${track.stats.distanceKm} km',
              ),
              MapMetaChip(
                icon: Icons.south_east_rounded,
                label: '${track.stats.verticalDropM.toInt()} m↓',
              ),
              MapMetaChip(
                icon: Icons.speed_rounded,
                label: '${track.stats.maxSpeedKmh} km/h',
              ),
              MapMetaChip(
                icon: Icons.timer_outlined,
                label: '${track.stats.durationMinutes} min',
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: Key('show_track_on_map_btn_${track.id}'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  onPressed: onShowOnMap,
                  icon: const Icon(Icons.map_outlined, size: 16),
                  label: Text(
                    l10n.showOnMapBtn,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  onPressed: onShareStrava,
                  icon: const Icon(Icons.ios_share_rounded, size: 16),
                  label: const Text(
                    'Strava .gpx',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              if (onReTrim != null) ...[
                const SizedBox(width: 4),
                IconButton.outlined(
                  key: Key('retrim_track_btn_${track.id}'),
                  tooltip: l10n.gpxHistoryReTrimBtn,
                  onPressed: onReTrim,
                  icon: const Icon(Icons.content_cut_rounded, size: 17),
                ),
              ],
              const SizedBox(width: 4),
              IconButton.outlined(
                tooltip: l10n.gpxDownloadBtn,
                onPressed: onDownload,
                icon: const Icon(Icons.download_rounded, size: 17),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
