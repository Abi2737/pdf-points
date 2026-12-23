import 'package:flutter/material.dart';
import 'package:flutter_core_ui/flutter_core_ui.dart';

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
          child: CenteredInfoMessage(
            icon: Icons.terrain_outlined,
            message: l10n.noCampsYet,
            subtitle: canCreate ? l10n.emptyCampsAdminHint : null,
            buttonText: l10n.joinWithCode,
            buttonIcon: Icons.qr_code_2_rounded,
            onButtonPressed: onJoinWithCode,
            padding: EdgeInsets.fromLTRB(
              24,
              12,
              24,
              AppTheme.dockClearance(context, extra: 20),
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
    return CenteredInfoMessage(
      icon: Icons.history_rounded,
      message: l10n.noActiveOrUpcomingCamps,
      buttonText: l10n.showPastCampsBtn(pastCount),
      buttonIcon: Icons.visibility_outlined,
      onButtonPressed: onShowPastCamps,
      padding: EdgeInsets.fromLTRB(
        24,
        12,
        24,
        AppTheme.dockClearance(context, extra: 20),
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
