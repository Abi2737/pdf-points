import 'package:flutter/material.dart';

import '../../../core/constants/poiana_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/logic/camp_logic.dart';
import '../../../domain/models/camp_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'camp_form_fields.dart';

String _statusLabel(
  Camp camp,
  CampTimeState timeState,
  AppLocalizations l10n,
) {
  if (camp.status == CampStatus.archived) return l10n.campStatusBadgeArchived;
  if (camp.status == CampStatus.locked) return l10n.campStatusBadgeLocked;
  switch (timeState) {
    case CampTimeState.live:
      return l10n.campStatusBadgeLive;
    case CampTimeState.upcoming:
      return l10n.campStatusBadgeUpcoming;
    case CampTimeState.past:
      return l10n.campStatusBadgePast;
  }
}

Color _statusColor(Camp camp, CampTimeState timeState) {
  if (camp.status == CampStatus.locked) return AppTheme.crimson;
  if (camp.status == CampStatus.archived || timeState == CampTimeState.past) {
    return const Color(0xFF607D8B);
  }
  if (timeState == CampTimeState.live) return AppTheme.emerald;
  return AppTheme.sprucePrimary;
}

class CampDetailHeader extends StatelessWidget {
  final Camp camp;
  final CampTimeState timeState;
  final bool canManage;
  final AppLocalizations l10n;
  final VoidCallback? onEdit;

  const CampDetailHeader({
    super.key,
    required this.camp,
    required this.timeState,
    required this.canManage,
    required this.l10n,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.paddingOf(context).top;
    final cover = kCampCoverImages[camp.campType];
    final typeColor = AppTheme.colorForCampType(camp.campType);
    final statusColor = _statusColor(camp, timeState);

    return SizedBox(
      height: 176 + topPadding,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (cover != null)
            Image.asset(
              cover,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                decoration: const BoxDecoration(
                  gradient: AppTheme.headerGradient,
                ),
              ),
            )
          else
            Container(
              decoration: const BoxDecoration(
                gradient: AppTheme.headerGradient,
              ),
            ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.35),
                  Colors.black.withValues(alpha: 0.80),
                ],
              ),
            ),
          ),
          // Top floating Back + Status + Edit controls
          Positioned(
            top: topPadding + 10,
            left: 14,
            right: 14,
            child: Row(
              children: [
                Material(
                  color: Colors.black.withValues(alpha: 0.36),
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => Navigator.of(context).maybePop(),
                    child: const SizedBox(
                      width: 38,
                      height: 38,
                      child: Icon(
                        Icons.arrow_back_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _statusLabel(camp, timeState, l10n),
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
                if (canManage && onEdit != null) ...[
                  const SizedBox(width: 8),
                  Material(
                    color: Colors.black.withValues(alpha: 0.36),
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      key: const Key('edit_camp_btn'),
                      borderRadius: BorderRadius.circular(10),
                      onTap: onEdit,
                      child: Tooltip(
                        message: l10n.editCampTooltip,
                        child: const SizedBox(
                          width: 38,
                          height: 38,
                          child: Icon(
                            Icons.edit_rounded,
                            color: Colors.white,
                            size: 19,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          // Bottom title & type pill
          Positioned(
            left: 16,
            right: 16,
            bottom: 14,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: typeColor.withValues(alpha: 0.90),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(
                    campDetailTypeLabel(camp.campType, l10n),
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  camp.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  camp.skiDays.isEmpty
                      ? camp.campCode
                      : CampLogic.formatCampPeriod(camp.skiDays),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
