import 'package:flutter/material.dart';

import '../../../domain/logic/camp_logic.dart';
import '../../../domain/logic/my_group_home_resolver.dart';
import '../../../domain/models/camp_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../theme/app_theme.dart';

/// Picker shown on "My Group" when the instructor has groups in 2+ LIVE camps
/// simultaneously and no camp is currently active.
class MyGroupLivePicker extends StatelessWidget {
  final List<CampGroupEntry> entries;
  final AppLocalizations l10n;
  final ValueChanged<Camp> onSelectCamp;
  final VoidCallback onBrowseCamps;

  const MyGroupLivePicker({
    super.key,
    required this.entries,
    required this.l10n,
    required this.onSelectCamp,
    required this.onBrowseCamps,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = AppTheme.mutedText(context);
    final primary = AppTheme.accentPrimary(context);

    return ListView(
      padding: EdgeInsets.fromLTRB(
        16,
        8,
        16,
        AppTheme.dockClearance(context, extra: 20),
      ),
      children: [
        Text(
          l10n.myGroupPickLiveTitle,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          l10n.myGroupPickLiveSubtitle,
          style: theme.textTheme.bodyMedium?.copyWith(color: muted),
        ),
        const SizedBox(height: 14),
        for (final entry in entries) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: AppTheme.cardDecoration(context),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: Key('pick_live_group_${entry.camp.id}'),
              onTap: () => onSelectCamp(entry.camp),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.groups_rounded, color: primary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  entry.group.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.sprucePrimary
                                      .withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  l10n.campStatusBadgeLive,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.sprucePrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            entry.camp.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: muted,
                            ),
                          ),
                          if (entry.camp.skiDays.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              CampLogic.formatCampPeriod(entry.camp.skiDays),
                              style: TextStyle(fontSize: 11.5, color: muted),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: muted),
                  ],
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 6),
        Center(
          child: TextButton.icon(
            onPressed: onBrowseCamps,
            icon: const Icon(Icons.terrain_rounded, size: 18),
            label: Text(l10n.browseCamps),
          ),
        ),
      ],
    );
  }
}
