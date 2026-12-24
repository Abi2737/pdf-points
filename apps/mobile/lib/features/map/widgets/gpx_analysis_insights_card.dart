import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/logic/gpx_analyzer.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Displays Poiana Brașov pistes detected from the GPX track and 1-tap
/// suggestions for GPX-detected lifts missing from today's manual log.
class GpxAnalysisInsightsCard extends StatelessWidget {
  final GpxAnalysisResult analysis;
  final Set<String> addedMissedKeys;
  final bool canQuickAddLift;
  final AppLocalizations l10n;
  final Future<void> Function(DetectedGpxLift lift) onQuickAddMissedLift;

  const GpxAnalysisInsightsCard({
    super.key,
    required this.analysis,
    required this.addedMissedKeys,
    required this.canQuickAddLift,
    required this.l10n,
    required this.onQuickAddMissedLift,
  });

  static String liftSuggestionKey(DetectedGpxLift lift) =>
      '${lift.liftId}_${lift.startedAt.millisecondsSinceEpoch}';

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
    final pendingMissed = canQuickAddLift
        ? analysis.missedLifts
            .where((l) => !addedMissedKeys.contains(liftSuggestionKey(l)))
            .toList()
        : const <DetectedGpxLift>[];
    final hasRuns = analysis.detectedRuns.isNotEmpty;
    if (!hasRuns && pendingMissed.isEmpty) return const SizedBox.shrink();

    final primary = AppTheme.accentPrimary(context);
    final muted = AppTheme.mutedText(context);

    // Aggregate run counts per piste preserving chronological order
    final counts = <String, ({DetectedPisteRun sample, int count})>{};
    for (final run in analysis.detectedRuns) {
      final prev = counts[run.pisteId];
      counts[run.pisteId] = (
        sample: prev?.sample ?? run,
        count: (prev?.count ?? 0) + 1,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hasRuns) ...[
          Container(
            key: const Key('gpx_detected_pistes_card'),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: primary.withValues(alpha: 0.24)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.downhill_skiing_rounded, size: 15, color: primary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        l10n.gpxDetectedPistesTitle,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: counts.values.map((entry) {
                    final dotColor = _difficultyColor(entry.sample.difficulty);
                    final label = entry.count > 1
                        ? '${entry.sample.pisteName} ×${entry.count}'
                        : entry.sample.pisteName;
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppTheme.subtleBorder(context),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: dotColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            label,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
        if (pendingMissed.isNotEmpty) ...[
          if (hasRuns) const SizedBox(height: 8),
          ...pendingMissed.map((lift) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Container(
                key: Key('gpx_missed_lift_${lift.liftId}'),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.amber.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppTheme.amber.withValues(alpha: 0.40),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.confirmation_number_outlined,
                          size: 16,
                          color: AppTheme.amber,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            l10n.gpxMissedLiftSuggestionTitle,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.amber,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.gpxMissedLiftSuggestionBody(
                        lift.liftName,
                        lift.formattedLocalTime,
                      ),
                      style: TextStyle(fontSize: 12, color: muted),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton.icon(
                        key: Key('add_missed_lift_btn_${lift.liftId}'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.amber,
                          foregroundColor: Colors.white,
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                        ),
                        onPressed: () => onQuickAddMissedLift(lift),
                        icon: const Icon(Icons.add_rounded, size: 16),
                        label: Text(l10n.gpxAddMissedLiftBtn),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ],
    );
  }
}
