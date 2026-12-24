import 'package:flutter_core_ui/flutter_core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/l10n/l10n_formatters.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/logic/camp_logic.dart';
import '../../../domain/models/camp_models.dart';
import '../../../l10n/generated/app_localizations.dart';

class CampInfoCard extends StatefulWidget {
  final Camp camp;
  final bool canManage;
  final AppLocalizations l10n;

  const CampInfoCard({
    super.key,
    required this.camp,
    required this.canManage,
    required this.l10n,
  });

  @override
  State<CampInfoCard> createState() => _CampInfoCardState();
}

class _CampInfoCardState extends State<CampInfoCard> {
  bool _showInviteCode = false;

  @override
  Widget build(BuildContext context) {
    final primary = AppTheme.accentPrimary(context);
    final muted = AppTheme.mutedText(context);
    final border = AppTheme.subtleBorder(context);
    final camp = widget.camp;
    final l10n = widget.l10n;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.infoAndScheduleTitle,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: primary,
            ),
          ),
          const SizedBox(height: 8),
          if (camp.skiDays.isNotEmpty) ...[
            Builder(
              builder: (_) {
                final range = CampLogic.extractCampDateRange(camp.skiDays);
                final skiSummary = l10n.campSkiDaysSummary(
                  camp.skiDays.length,
                  CampLogic.formatShortDayMonth(camp.skiDays.first),
                  CampLogic.formatShortDayMonth(camp.skiDays.last),
                );
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.date_range_rounded,
                          size: 15,
                          color: primary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '${CampL10nFormatter.formatCampDate(range.startDate, l10n)}  →  ${CampL10nFormatter.formatCampDate(range.endDate, l10n)}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              fontFeatures: [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Icon(
                          Icons.downhill_skiing_rounded,
                          size: 14,
                          color: muted,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            skiSummary,
                            key: const Key('camp_detail_ski_days_summary'),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ],
          if (widget.canManage && camp.joinCode.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Divider(height: 1, color: border),
            ),
            Row(
              children: [
                Icon(Icons.key_rounded, size: 15, color: primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l10n.inviteCodeLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: muted,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    _showInviteCode ? camp.joinCode : '••••••••',
                    key: const Key('camp_detail_invite_code_text'),
                    softWrap: true,
                    maxLines: _showInviteCode ? 3 : 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14.5,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                IconButton(
                  key: const Key('toggle_camp_detail_code_visibility'),
                  visualDensity: VisualDensity.compact,
                  tooltip: _showInviteCode
                      ? l10n.hideCodeTooltip
                      : l10n.showCodeTooltip,
                  icon: Icon(
                    _showInviteCode
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 19,
                    color: muted,
                  ),
                  onPressed: () =>
                      setState(() => _showInviteCode = !_showInviteCode),
                ),
                const SizedBox(width: 4),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: camp.joinCode));
                    AppSnackBar.instance.showSuccess(
                      l10n.codeCopiedHiddenSnack,
                    );
                  },
                  icon: const Icon(Icons.copy_rounded, size: 15),
                  label: Text(l10n.copy),
                ),
              ],
            ),
            if (camp.allowDirectInstructorJoin) ...[
              const SizedBox(height: 8),
              Container(
                key: const Key('camp_detail_direct_join_badge'),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.emerald.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.bolt_rounded,
                      size: 13,
                      color: AppTheme.emerald,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        l10n.directJoinActiveBadge,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.emerald,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
