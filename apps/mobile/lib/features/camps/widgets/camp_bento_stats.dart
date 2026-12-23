import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/generated/app_localizations.dart';

class CampBentoStats extends StatelessWidget {
  final int studentCount;
  final int groupCount;
  final int cardCount;
  final AppLocalizations l10n;

  const CampBentoStats({
    super.key,
    required this.studentCount,
    required this.groupCount,
    required this.cardCount,
    required this.l10n,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _BentoCountTile(
            value: '$studentCount',
            label: l10n.bentoStudentsLabel,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _BentoCountTile(
            value: '$groupCount',
            label: l10n.bentoGroupsLabel,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _BentoCountTile(
            value: '$cardCount',
            label: l10n.bentoCardsLabel,
          ),
        ),
      ],
    );
  }
}

class _BentoCountTile extends StatelessWidget {
  final String value;
  final String label;

  const _BentoCountTile({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final primary = AppTheme.accentPrimary(context);
    final muted = AppTheme.mutedText(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: AppTheme.cardDecoration(context),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: primary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: muted,
            ),
          ),
        ],
      ),
    );
  }
}
