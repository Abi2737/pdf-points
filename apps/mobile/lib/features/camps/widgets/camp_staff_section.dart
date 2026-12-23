import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/models/camp_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../account_status_badge.dart';

class CampStaffSection extends StatelessWidget {
  final Camp camp;
  final List<Participant> campInstructors;
  final Map<String, AppUser> usersMap;
  final AppUser? currentUser;
  final bool canManage;
  final AppLocalizations l10n;
  final VoidCallback? onManageManagers;
  final VoidCallback? onManageInstructors;
  final ValueChanged<String> onCallPhone;

  const CampStaffSection({
    super.key,
    required this.camp,
    required this.campInstructors,
    required this.usersMap,
    required this.currentUser,
    required this.canManage,
    required this.l10n,
    this.onManageManagers,
    this.onManageInstructors,
    required this.onCallPhone,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = AppTheme.accentPrimary(context);
    final muted = AppTheme.mutedText(context);
    final border = AppTheme.subtleBorder(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 4,
          children: [
            Text(
              l10n.instructorsSectionHeader(campInstructors.length),
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: primary,
              ),
            ),
            if (canManage && currentUser != null)
              Wrap(
                spacing: 4,
                runSpacing: 0,
                children: [
                  TextButton.icon(
                    key: const Key('manage_camp_managers_btn'),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                    ),
                    onPressed: onManageManagers,
                    icon: const Icon(
                      Icons.admin_panel_settings_outlined,
                      size: 16,
                    ),
                    label: Text(
                      l10n.managersCountBtn(camp.managerIds.length),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  TextButton.icon(
                    key: const Key('manage_camp_instructors_btn'),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                    ),
                    onPressed: onManageInstructors,
                    icon: const Icon(
                      Icons.person_add_alt_1_rounded,
                      size: 16,
                    ),
                    label: Text(
                      l10n.enrolledCountBtn(camp.instructorIds.length),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          decoration: AppTheme.cardDecoration(context),
          clipBehavior: Clip.antiAlias,
          child: Material(
            type: MaterialType.transparency,
            child: campInstructors.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      l10n.instructorsEnrolledSummary(
                        camp.instructorIds.length,
                      ),
                      style: TextStyle(fontSize: 13, color: muted),
                    ),
                  )
                : Column(
                    children: List.generate(campInstructors.length, (idx) {
                      final instr = campInstructors[idx];
                      final hasPhone = (instr.phone ?? '').trim().isNotEmpty;
                      final enrolled = instr.linkedUserId != null &&
                          camp.instructorIds.contains(instr.linkedUserId);
                      final linkedUid = instr.linkedUserId ?? instr.id;
                      final linkedUser = usersMap[linkedUid];
                      final hasAccountWarning = linkedUser != null &&
                          (!linkedUser.active || linkedUser.blocked);
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (idx > 0) Divider(height: 1, color: border),
                          ListTile(
                            leading: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: primary.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                instr.firstName.isNotEmpty
                                    ? instr.firstName[0].toUpperCase()
                                    : 'I',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: primary,
                                ),
                              ),
                            ),
                            title: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    instr.fullName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14.5,
                                    ),
                                  ),
                                ),
                                if (hasAccountWarning) ...[
                                  const SizedBox(width: 6),
                                  AccountStatusWarningButton(
                                    linkedUser: linkedUser,
                                    currentActor: currentUser,
                                    fallbackName: instr.fullName,
                                  ),
                                ],
                              ],
                            ),
                            subtitle: Text(
                              [
                                if (instr.currentGroupName != null &&
                                    instr.currentGroupName!.isNotEmpty)
                                  '${l10n.groupLabel}: ${instr.currentGroupName}',
                                if (enrolled) l10n.appEnrolledLabel,
                                if (hasPhone) instr.phone!,
                              ].join(' · '),
                              style: TextStyle(
                                fontSize: 12,
                                color: muted,
                              ),
                            ),
                            trailing: hasPhone
                                ? IconButton(
                                    icon: Icon(
                                      Icons.call_rounded,
                                      color: primary,
                                    ),
                                    onPressed: () => onCallPhone(instr.phone!),
                                  )
                                : null,
                          ),
                        ],
                      );
                    }),
                  ),
          ),
        ),
      ],
    );
  }
}
