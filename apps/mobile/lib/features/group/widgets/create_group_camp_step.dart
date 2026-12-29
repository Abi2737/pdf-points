import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/logic/camp_logic.dart';
import '../../../domain/models/camp_models.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Step 1 body of the 2-step Create Group modal: lets the instructor choose
/// which LIVE camp they are creating a group for.
class CreateGroupCampStep extends StatelessWidget {
  final List<Camp> camps;
  final Camp? selectedCamp;
  final AppLocalizations l10n;
  final ValueChanged<Camp> onSelect;

  const CreateGroupCampStep({
    super.key,
    required this.camps,
    required this.selectedCamp,
    required this.l10n,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = AppTheme.mutedText(context);
    final primary = AppTheme.accentPrimary(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.createGroupChooseCampSubtitle,
          style: theme.textTheme.bodyMedium?.copyWith(color: muted),
        ),
        const SizedBox(height: 12),
        for (final camp in camps) ...[
          _LiveCampChoiceTile(
            camp: camp,
            selected: selectedCamp?.id == camp.id,
            primary: primary,
            muted: muted,
            l10n: l10n,
            onTap: () => onSelect(camp),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _LiveCampChoiceTile extends StatelessWidget {
  final Camp camp;
  final bool selected;
  final Color primary;
  final Color muted;
  final AppLocalizations l10n;
  final VoidCallback onTap;

  const _LiveCampChoiceTile({
    required this.camp,
    required this.selected,
    required this.primary,
    required this.muted,
    required this.l10n,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final period = CampLogic.formatCampPeriod(camp.skiDays);
    return Material(
      color: selected
          ? primary.withValues(alpha: 0.10)
          : Theme.of(context).colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        key: Key('create_group_camp_option_${camp.id}'),
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? primary : Theme.of(context).dividerColor,
              width: selected ? 1.8 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: selected ? primary : muted,
                size: 22,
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
                            camp.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14.5,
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
                            color: AppTheme.sprucePrimary.withValues(alpha: 0.14),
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
                    if (period.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        period,
                        style: TextStyle(fontSize: 12, color: muted),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
