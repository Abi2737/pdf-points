import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/ui/app_avatar_image.dart';
import '../../../domain/models/camp_models.dart';
import '../../../l10n/generated/app_localizations.dart';

String userRoleBadgeLabel(UserRole role, AppLocalizations l10n) {
  switch (role) {
    case UserRole.admin:
      return l10n.roleAdminBadge;
    case UserRole.campManager:
      return l10n.roleManagerBadge;
    case UserRole.instructor:
      return l10n.roleInstructorBadge;
  }
}

class ActiveUserCard extends StatelessWidget {
  final AppUser user;
  final AppUser? actor;
  final AppLocalizations l10n;
  final bool busy;
  final ValueChanged<String> onCallPhone;
  final Future<void> Function(UserRole nextRole) onChangeRole;
  final Future<void> Function() onDeactivate;
  final Future<void> Function() onBlock;

  const ActiveUserCard({
    super.key,
    required this.user,
    required this.actor,
    required this.l10n,
    required this.busy,
    required this.onCallPhone,
    required this.onChangeRole,
    required this.onDeactivate,
    required this.onBlock,
  });

  @override
  Widget build(BuildContext context) {
    final primary = AppTheme.accentPrimary(context);
    final muted = AppTheme.mutedText(context);
    final isSelf = actor != null && user.uid == actor!.uid;
    final phone = user.phone?.trim() ?? '';

    return Container(
      key: Key('active_user_card_${user.uid}'),
      decoration: AppTheme.cardDecoration(context),
      padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: AppPhotoView(
              photoUrl: user.photoUrl,
              width: 42,
              height: 42,
              fallback: Container(
                width: 42,
                height: 42,
                color: primary.withValues(alpha: 0.14),
                alignment: Alignment.center,
                child: Text(
                  user.firstName.isNotEmpty
                      ? user.firstName[0].toUpperCase()
                      : '?',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: primary,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        user.fullName.isEmpty ? user.email : user.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        userRoleBadgeLabel(user.role, l10n),
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          color: primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  user.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: muted),
                ),
                if (phone.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  InkWell(
                    borderRadius: BorderRadius.circular(6),
                    onTap: () => onCallPhone(phone),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.call_outlined, size: 12.5, color: primary),
                        const SizedBox(width: 4),
                        Text(
                          phone,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (busy)
            const Padding(
              padding: EdgeInsets.all(10),
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else if ((actor?.isAdmin ?? false) && !isSelf)
            PopupMenuButton<String>(
              key: Key('active_user_menu_${user.uid}'),
              icon: const Icon(Icons.more_vert_rounded),
              onSelected: (action) async {
                if (action == 'role_instructor') {
                  await onChangeRole(UserRole.instructor);
                } else if (action == 'role_manager') {
                  await onChangeRole(UserRole.campManager);
                } else if (action == 'role_admin') {
                  await onChangeRole(UserRole.admin);
                } else if (action == 'deactivate') {
                  await onDeactivate();
                } else if (action == 'block') {
                  await onBlock();
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'role_instructor',
                  child: Row(
                    children: [
                      Icon(
                        user.role == UserRole.instructor
                            ? Icons.check_rounded
                            : Icons.person_outline,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(l10n.roleOptionInstructor),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'role_manager',
                  child: Row(
                    children: [
                      Icon(
                        user.role == UserRole.campManager
                            ? Icons.check_rounded
                            : Icons.admin_panel_settings_outlined,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(l10n.roleOptionCampManager),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'role_admin',
                  child: Row(
                    children: [
                      Icon(
                        user.role == UserRole.admin
                            ? Icons.check_rounded
                            : Icons.security_rounded,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(l10n.roleOptionAdmin),
                    ],
                  ),
                ),
                const PopupMenuDivider(),
                PopupMenuItem(
                  value: 'deactivate',
                  child: Row(
                    children: [
                      const Icon(
                        Icons.person_off_outlined,
                        size: 18,
                        color: AppTheme.amber,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        l10n.deactivateAccountMenu,
                        style: const TextStyle(
                          color: AppTheme.amber,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'block',
                  child: Row(
                    children: [
                      const Icon(
                        Icons.block_rounded,
                        size: 18,
                        color: AppTheme.crimson,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        l10n.blockAccountMenu,
                        style: const TextStyle(
                          color: AppTheme.crimson,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
