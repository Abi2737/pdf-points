import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/generated/app_localizations.dart';

class PendingWaitingCard extends StatelessWidget {
  final String requestedCampDisplay;
  final AppLocalizations l10n;
  final VoidCallback onChangeCampCode;

  const PendingWaitingCard({
    super.key,
    required this.requestedCampDisplay,
    required this.l10n,
    required this.onChangeCampCode,
  });

  @override
  Widget build(BuildContext context) {
    final primary = AppTheme.accentPrimary(context);
    final muted = AppTheme.mutedText(context);

    return Container(
      key: const Key('pending_waiting_card'),
      decoration: AppTheme.cardDecoration(
        context,
        borderColor: AppTheme.amber.withValues(alpha: 0.45),
        borderWidth: 1.25,
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppTheme.amber.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.hourglass_top_rounded,
                  color: AppTheme.amber,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.pendingWaitingTitle,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.pendingWaitingSubtitle,
                      style: TextStyle(fontSize: 12, color: muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: primary.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(Icons.terrain_rounded, color: primary, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.pendingRequestedCampLabel,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: muted,
                        ),
                      ),
                      Text(
                        requestedCampDisplay,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            l10n.pendingAutoUnlockNote,
            style: TextStyle(fontSize: 12.5, color: muted, height: 1.35),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            key: const Key('change_camp_code_btn'),
            onPressed: onChangeCampCode,
            icon: const Icon(Icons.edit_rounded, size: 17),
            label: Text(l10n.pendingChangeCampCode),
          ),
        ],
      ),
    );
  }
}
