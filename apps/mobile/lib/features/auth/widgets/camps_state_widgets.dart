import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/generated/app_localizations.dart';

class CampsEmptyView extends StatelessWidget {
  final String pageTitle;
  final bool canCreate;
  final AppLocalizations l10n;
  final VoidCallback onJoinWithCode;

  const CampsEmptyView({
    super.key,
    required this.pageTitle,
    required this.canCreate,
    required this.l10n,
    required this.onJoinWithCode,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = AppTheme.mutedText(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: Text(
            pageTitle,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
        ),
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                24,
                12,
                24,
                AppTheme.floatingDockClearance + 24,
              ),
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: AppTheme.cardDecoration(context),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.terrain_outlined, size: 56, color: muted),
                    const SizedBox(height: 12),
                    Text(
                      l10n.noCampsYet,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    if (canCreate) ...[
                      const SizedBox(height: 8),
                      Text(
                        l10n.emptyCampsAdminHint,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: muted,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: onJoinWithCode,
                      icon: const Icon(Icons.qr_code_2_rounded),
                      label: Text(l10n.joinWithCode),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class CampsPastOnlyView extends StatelessWidget {
  final int pastCount;
  final AppLocalizations l10n;
  final VoidCallback onShowPastCamps;

  const CampsPastOnlyView({
    super.key,
    required this.pastCount,
    required this.l10n,
    required this.onShowPastCamps,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = AppTheme.mutedText(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          24,
          12,
          24,
          AppTheme.floatingDockClearance + 24,
        ),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: AppTheme.cardDecoration(context),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.history_rounded, size: 48, color: muted),
              const SizedBox(height: 10),
              Text(
                l10n.noActiveOrUpcomingCamps,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: onShowPastCamps,
                icon: const Icon(Icons.visibility_outlined),
                label: Text(l10n.showPastCampsBtn(pastCount)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CampsPendingBanner extends StatelessWidget {
  final int pendingCount;
  final AppLocalizations l10n;
  final VoidCallback onTap;

  const CampsPendingBanner({
    super.key,
    required this.pendingCount,
    required this.l10n,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 2, 14, 6),
      child: Container(
        key: const Key('camps_pending_banner'),
        decoration: AppTheme.cardDecoration(
          context,
          radius: AppTheme.radiusControl,
          color: AppTheme.amber.withValues(alpha: 0.11),
          borderColor: AppTheme.amber.withValues(alpha: 0.45),
          elevated: false,
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: AppTheme.amber.withValues(alpha: 0.20),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.how_to_reg_rounded,
                      color: AppTheme.amber,
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.pendingInstructorsBanner(pendingCount),
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppTheme.amber,
                    size: 19,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
