import 'package:flutter/material.dart';

import '../../../core/constants/poiana_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/logic/camp_logic.dart';
import '../../../domain/models/camp_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../camps/camp_creation_sheets.dart';

class CampCard extends StatelessWidget {
  final Camp camp;
  final bool isAdmin;
  final bool canManageCamp;
  final int pendingForCamp;
  final AppLocalizations l10n;
  final VoidCallback onTap;

  const CampCard({
    super.key,
    required this.camp,
    required this.isAdmin,
    required this.canManageCamp,
    required this.pendingForCamp,
    required this.l10n,
    required this.onTap,
  });

  (String label, Color color) _statusBadge(CampTimeState timeState) {
    if (camp.status == CampStatus.locked) {
      return (l10n.campStatusBadgeLocked, AppTheme.crimson);
    }
    if (camp.status == CampStatus.archived) {
      return (l10n.campStatusBadgeArchived, const Color(0xFF607D8B));
    }
    switch (timeState) {
      case CampTimeState.live:
        return (l10n.campStatusBadgeLive, AppTheme.emerald);
      case CampTimeState.upcoming:
        return (l10n.campStatusBadgeUpcoming, AppTheme.sprucePrimary);
      case CampTimeState.past:
        return (l10n.campStatusBadgePast, const Color(0xFF607D8B));
    }
  }

  @override
  Widget build(BuildContext context) {
    final muted = AppTheme.mutedText(context);
    final border = AppTheme.subtleBorder(context);
    final timeState = CampLogic.classifyCampTime(camp);
    final (badgeLabel, badgeColor) = _statusBadge(timeState);
    final cover = kCampCoverImages[camp.campType];
    final typeColor = AppTheme.colorForCampType(camp.campType);

    return Container(
      decoration: AppTheme.cardDecoration(
        context,
        borderColor: pendingForCamp > 0
            ? AppTheme.amber.withValues(alpha: 0.55)
            : border,
        borderWidth: pendingForCamp > 0 ? 1.6 : 1.0,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: Key('camp_card_${camp.id}'),
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 118,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (cover != null)
                      Image.asset(
                        cover,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            Container(color: typeColor),
                      )
                    else
                      Container(color: typeColor),
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.14),
                            Colors.black.withValues(alpha: 0.78),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      top: 10,
                      left: 12,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.45),
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: Text(
                              campTypeDisplayLabel(camp.campType, l10n),
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          if (!isAdmin && canManageCamp) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.58),
                                borderRadius: BorderRadius.circular(7),
                              ),
                              child: Text(
                                l10n.roleManagerBadge,
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Positioned(
                      top: 10,
                      right: 12,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (pendingForCamp > 0) ...[
                            Container(
                              key: Key('camp_pending_pill_${camp.id}'),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.amber,
                                borderRadius: BorderRadius.circular(7),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.hourglass_top_rounded,
                                    size: 11,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    l10n.campPendingCountBadge(pendingForCamp),
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                          ],
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: badgeColor,
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: Text(
                              badgeLabel,
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      left: 12,
                      right: 12,
                      bottom: 10,
                      child: Text(
                        camp.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child: Row(
                  children: [
                    Icon(Icons.calendar_today_outlined, size: 14, color: muted),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        camp.skiDays.isEmpty
                            ? camp.campCode
                            : CampLogic.formatCampPeriod(camp.skiDays),
                        key: Key('camp_card_period_${camp.id}'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: muted,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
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
