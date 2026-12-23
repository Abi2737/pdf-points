import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/models/camp_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../camps/pending_requests_widgets.dart';
import 'active_user_card.dart';
import 'blocked_user_card.dart';
import 'deactivated_user_card.dart';
import 'manage_users_tab_bar.dart';
import 'users_empty_state_card.dart';

class ManageUsersTabContent extends StatelessWidget {
  final UsersTab tab;
  final AppUser? actor;
  final AppLocalizations l10n;
  final String query;
  final List<AppUser> pendingUsers;
  final List<AppUser> activeUsers;
  final List<AppUser> deactivatedUsers;
  final List<AppUser> blockedUsers;
  final Set<String> busyUids;
  final ValueChanged<String> onOpenCamp;
  final VoidCallback onReload;
  final ValueChanged<String> onCallPhone;
  final Future<void> Function(AppUser user, UserRole nextRole) onChangeRole;
  final Future<void> Function(AppUser user) onDeactivate;
  final Future<void> Function(AppUser user) onReactivate;
  final Future<void> Function(AppUser user) onBlock;
  final Future<void> Function(AppUser user) onUnblock;
  final Future<void> Function(AppUser user) onDeleteBlocked;

  const ManageUsersTabContent({
    super.key,
    required this.tab,
    required this.actor,
    required this.l10n,
    required this.query,
    required this.pendingUsers,
    required this.activeUsers,
    required this.deactivatedUsers,
    required this.blockedUsers,
    required this.busyUids,
    required this.onOpenCamp,
    required this.onReload,
    required this.onCallPhone,
    required this.onChangeRole,
    required this.onDeactivate,
    required this.onReactivate,
    required this.onBlock,
    required this.onUnblock,
    required this.onDeleteBlocked,
  });

  @override
  Widget build(BuildContext context) {
    const listPadding = EdgeInsets.fromLTRB(
      14,
      2,
      14,
      AppTheme.floatingDockClearance + 24,
    );

    if (tab == UsersTab.pending) {
      if (pendingUsers.isEmpty || actor == null) {
        return ListView(
          padding: listPadding,
          children: [
            UsersEmptyStateCard(
              icon: Icons.how_to_reg_rounded,
              message: query.isNotEmpty
                  ? l10n.manageUsersNoSearchResults
                  : l10n.manageUsersEmptyPending,
            ),
          ],
        );
      }
      return ListView(
        padding: listPadding,
        children: [
          PendingRequestsCard(
            key: const Key('manage_users_pending_card'),
            requests: pendingUsers,
            actor: actor!,
            onOpenCamp: onOpenCamp,
            onActionCompleted: onReload,
          ),
        ],
      );
    }

    if (tab == UsersTab.active) {
      if (activeUsers.isEmpty) {
        return ListView(
          padding: listPadding,
          children: [
            UsersEmptyStateCard(
              icon: Icons.people_outline_rounded,
              message: query.isNotEmpty
                  ? l10n.manageUsersNoSearchResults
                  : l10n.manageUsersEmptyActive,
            ),
          ],
        );
      }
      return ListView.separated(
        padding: listPadding,
        itemCount: activeUsers.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (_, idx) {
          final u = activeUsers[idx];
          return ActiveUserCard(
            user: u,
            actor: actor,
            l10n: l10n,
            busy: busyUids.contains(u.uid),
            onCallPhone: onCallPhone,
            onChangeRole: (role) => onChangeRole(u, role),
            onDeactivate: () => onDeactivate(u),
            onBlock: () => onBlock(u),
          );
        },
      );
    }

    if (tab == UsersTab.deactivated) {
      if (deactivatedUsers.isEmpty) {
        return ListView(
          padding: listPadding,
          children: [
            UsersEmptyStateCard(
              icon: Icons.warning_amber_rounded,
              message: query.isNotEmpty
                  ? l10n.manageUsersNoSearchResults
                  : l10n.manageUsersEmptyDeactivated,
            ),
          ],
        );
      }
      return ListView.separated(
        padding: listPadding,
        itemCount: deactivatedUsers.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (_, idx) {
          final u = deactivatedUsers[idx];
          return DeactivatedUserCard(
            user: u,
            l10n: l10n,
            busy: busyUids.contains(u.uid),
            onReactivate: () => onReactivate(u),
            onBlock: () => onBlock(u),
          );
        },
      );
    }

    if (blockedUsers.isEmpty) {
      return ListView(
        padding: listPadding,
        children: [
          UsersEmptyStateCard(
            icon: Icons.block_rounded,
            message: query.isNotEmpty
                ? l10n.manageUsersNoSearchResults
                : l10n.manageUsersEmptyBlocked,
          ),
        ],
      );
    }
    return ListView.separated(
      padding: listPadding,
      itemCount: blockedUsers.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, idx) {
        final u = blockedUsers[idx];
        return BlockedUserCard(
          user: u,
          l10n: l10n,
          busy: busyUids.contains(u.uid),
          onUnblock: () => onUnblock(u),
          onDelete: () => onDeleteBlocked(u),
        );
      },
    );
  }
}
