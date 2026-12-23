import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Dedicated Restricted View for Blocked (non-instructor) accounts.
class PendingBlockedView extends StatelessWidget {
  final AppLocalizations l10n;

  const PendingBlockedView({super.key, required this.l10n});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = AppTheme.mutedText(context);

    return Container(
      key: const Key('pending_blocked_card'),
      decoration: AppTheme.cardDecoration(
        context,
        borderColor: AppTheme.crimson.withValues(alpha: 0.45),
        borderWidth: 1.25,
      ),
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppTheme.crimson.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.block_rounded,
              color: AppTheme.crimson,
              size: 30,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.crimson.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              l10n.pendingBlockedTitle.toUpperCase(),
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                color: AppTheme.crimson,
                letterSpacing: 0.4,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            l10n.pendingBlockedHeadline,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.pendingBlockedBody,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: muted,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
