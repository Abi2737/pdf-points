import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/ui/app_avatar_image.dart';
import '../../../domain/models/camp_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../account_status_badge.dart';

class CampGroupsSection extends StatelessWidget {
  final List<SkiGroup> groups;
  final List<Participant> students;
  final List<Participant> unassigned;
  final Map<String, AppUser> usersMap;
  final AppUser? currentUser;
  final AppLocalizations l10n;
  final ValueChanged<String> onCallPhone;
  final bool canManageGroups;
  final ValueChanged<SkiGroup>? onRenameGroup;
  final void Function(SkiGroup group, int studentCount)? onDeleteGroup;

  const CampGroupsSection({
    super.key,
    required this.groups,
    required this.students,
    required this.unassigned,
    required this.usersMap,
    required this.currentUser,
    required this.l10n,
    required this.onCallPhone,
    this.canManageGroups = false,
    this.onRenameGroup,
    this.onDeleteGroup,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = AppTheme.accentPrimary(context);
    final onPrimary = AppTheme.onAccentPrimary(context);
    final muted = AppTheme.mutedText(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.groupsSectionHeader(groups.length),
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: primary,
          ),
        ),
        const SizedBox(height: 8),
        if (groups.isEmpty)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: AppTheme.cardDecoration(context),
            child: Text(
              l10n.noGroupsCreatedYet,
              style: TextStyle(fontSize: 13, color: muted),
            ),
          )
        else
          ...groups.map((grp) {
            final members =
                students.where((p) => p.currentGroupId == grp.id).toList();
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Container(
                decoration: AppTheme.cardDecoration(context),
                clipBehavior: Clip.antiAlias,
                child: Material(
                  type: MaterialType.transparency,
                  child: ExpansionTile(
                    shape: const Border(),
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: AppPhotoView(
                        photoUrl: grp.photoUrl,
                        width: 40,
                        height: 40,
                        fallback: Container(
                          width: 40,
                          height: 40,
                          color: primary,
                          alignment: Alignment.center,
                          child: Text(
                            grp.name.isNotEmpty
                                ? grp.name[0].toUpperCase()
                                : 'G',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: onPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                    title: Row(
                      children: [
                        Flexible(
                          child: Text(
                            grp.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14.5,
                            ),
                          ),
                        ),
                        if (usersMap[grp.instructorUid] != null &&
                            (!usersMap[grp.instructorUid]!.active ||
                                usersMap[grp.instructorUid]!.blocked)) ...[
                          const SizedBox(width: 6),
                          AccountStatusWarningButton(
                            linkedUser: usersMap[grp.instructorUid],
                            currentActor: currentUser,
                            fallbackName: grp.instructorName,
                          ),
                        ],
                      ],
                    ),
                    subtitle: Text(
                      '${grp.instructorName} · ${members.length} ${l10n.studentsCountWord}',
                      style: TextStyle(fontSize: 12, color: muted),
                    ),
                    trailing: canManageGroups &&
                            (onRenameGroup != null || onDeleteGroup != null)
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              PopupMenuButton<String>(
                                key: Key('camp_group_menu_${grp.id}'),
                                tooltip: l10n.groupActionsMenuTooltip,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 34,
                                  minHeight: 34,
                                ),
                                icon: Icon(
                                  Icons.more_vert_rounded,
                                  size: 20,
                                  color: muted,
                                ),
                                onSelected: (val) {
                                  if (val == 'rename') onRenameGroup?.call(grp);
                                  if (val == 'delete') {
                                    onDeleteGroup?.call(grp, members.length);
                                  }
                                },
                                itemBuilder: (_) => [
                                  if (onRenameGroup != null)
                                    PopupMenuItem<String>(
                                      value: 'rename',
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.edit_outlined,
                                            size: 18,
                                          ),
                                          const SizedBox(width: 10),
                                          Flexible(
                                            child: Text(
                                              l10n.renameGroupAction,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  if (onDeleteGroup != null)
                                    PopupMenuItem<String>(
                                      key: Key('camp_group_delete_${grp.id}'),
                                      value: 'delete',
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.delete_outline_rounded,
                                            size: 18,
                                            color: AppTheme.crimson,
                                          ),
                                          const SizedBox(width: 10),
                                          Flexible(
                                            child: Text(
                                              l10n.deleteGroupAction,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: AppTheme.crimson,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                              Icon(Icons.expand_more_rounded, color: muted),
                            ],
                          )
                        : null,
                    children: members.isEmpty
                        ? [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                              child: Text(
                                l10n.noStudentsAssignedYet,
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                          ]
                        : members.map((st) {
                            final hasPhone =
                                (st.phone ?? '').trim().isNotEmpty;
                            return ListTile(
                              dense: true,
                              leading: const Icon(
                                Icons.person_outline,
                                size: 20,
                              ),
                              title: Text(
                                st.fullName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: hasPhone
                                  ? Text(st.phone!)
                                  : Text(
                                      l10n.noPhone,
                                      style: TextStyle(color: muted),
                                    ),
                              trailing: hasPhone
                                  ? IconButton(
                                      icon: Icon(
                                        Icons.call_rounded,
                                        size: 18,
                                        color: primary,
                                      ),
                                      onPressed: () => onCallPhone(st.phone!),
                                    )
                                  : null,
                            );
                          }).toList(),
                  ),
                ),
              ),
            );
          }),
        if (unassigned.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Container(
              decoration: AppTheme.cardDecoration(context),
              clipBehavior: Clip.antiAlias,
              child: Material(
                type: MaterialType.transparency,
                child: ExpansionTile(
                  shape: const Border(),
                  leading: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppTheme.amber.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.person_search_rounded,
                      size: 20,
                      color: AppTheme.amber,
                    ),
                  ),
                  title: Text(
                    l10n.unassignedParticipantsHeader(unassigned.length),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  children: unassigned
                      .map(
                        (st) => ListTile(
                          dense: true,
                          leading: const Icon(
                            Icons.person_outline,
                            size: 18,
                          ),
                          title: Text(st.fullName),
                          subtitle: (st.phone ?? '').trim().isNotEmpty
                              ? Text(st.phone!)
                              : null,
                        ),
                      )
                      .toList(),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
