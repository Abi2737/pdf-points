import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_avatar_image.dart';
import '../../domain/models/camp_models.dart';
import '../../l10n/generated/app_localizations.dart';
import '../camps/pending_requests_widgets.dart';

enum _UsersTab { pending, active, deactivated, blocked }

/// Dedicated full-screen page for managing instructors, roles, pending approval
/// requests, and (for Admins) deactivated & blocked accounts.
class ManageUsersScreen extends ConsumerStatefulWidget {
  const ManageUsersScreen({super.key});

  @override
  ConsumerState<ManageUsersScreen> createState() => _ManageUsersScreenState();
}

class _ManageUsersScreenState extends ConsumerState<ManageUsersScreen> {
  final _searchCtrl = TextEditingController();
  List<AppUser> _allUsers = const [];
  bool _loading = true;
  String? _loadError;
  _UsersTab _selectedTab = _UsersTab.pending;
  bool _initializedDefaultTab = false;
  final Set<String> _busyUids = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadUsers());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final fetched = await ref.read(userAdminRepositoryProvider).listAllUsers();
      if (!mounted) return;
      setState(() {
        _allUsers = fetched;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = '$e';
        _loading = false;
      });
    }
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(
          16,
          0,
          16,
          AppTheme.floatingDockClearance + 12,
        ),
        content: Text(message),
      ),
    );
  }

  Future<void> _callPhone(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone.trim());
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  String _roleBadgeLabel(UserRole role, AppLocalizations l10n) {
    switch (role) {
      case UserRole.admin:
        return l10n.roleAdminBadge;
      case UserRole.campManager:
        return l10n.roleManagerBadge;
      case UserRole.instructor:
        return l10n.roleInstructorBadge;
    }
  }

  bool _matchesSearch(AppUser u, String query) {
    if (query.isEmpty) return true;
    final q = query.toLowerCase();
    return u.fullName.toLowerCase().contains(q) ||
        u.email.toLowerCase().contains(q) ||
        (u.phone?.toLowerCase().contains(q) ?? false) ||
        (u.requestedCampName?.toLowerCase().contains(q) ?? false);
  }

  Future<void> _changeRole(AppUser u, UserRole nextRole) async {
    setState(() => _busyUids.add(u.uid));
    try {
      await ref.read(userAdminRepositoryProvider).setUserRole(
            uid: u.uid,
            role: nextRole,
          );
      await _loadUsers();
    } catch (e) {
      _showSnack('$e');
    } finally {
      if (mounted) setState(() => _busyUids.remove(u.uid));
    }
  }

  Future<void> _deactivateUser(
    AppUser u,
    AppUser? actor,
    AppLocalizations l10n,
  ) async {
    final name = u.fullName.isEmpty ? u.email : u.fullName;
    final ok = await showDialog<bool>(
      context: context,
      builder: (cCtx) => AlertDialog(
        title: Text(l10n.deactivateAccountTitle),
        content: Text(l10n.deactivateAccountBody(name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(cCtx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const Key('confirm_deactivate_user_btn'),
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.amber,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(cCtx).pop(true),
            child: Text(l10n.deactivateBtn),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busyUids.add(u.uid));
    try {
      await ref.read(userAdminRepositoryProvider).setUserActiveStatus(
            uid: u.uid,
            active: false,
            actor: actor,
          );
      _showSnack(l10n.accountDeactivatedSnack(name));
      await _loadUsers();
    } catch (e) {
      _showSnack('$e');
    } finally {
      if (mounted) setState(() => _busyUids.remove(u.uid));
    }
  }

  Future<void> _reactivateUser(
    AppUser u,
    AppUser? actor,
    AppLocalizations l10n,
  ) async {
    final name = u.fullName.isEmpty ? u.email : u.fullName;
    final ok = await showDialog<bool>(
      context: context,
      builder: (cCtx) => AlertDialog(
        title: Text(l10n.reactivateDialogTitle),
        content: Text(l10n.reactivateDialogBody(name, u.email)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(cCtx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const Key('confirm_reactivate_user_btn'),
            onPressed: () => Navigator.of(cCtx).pop(true),
            child: Text(l10n.reactivateConfirmBtn),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busyUids.add(u.uid));
    try {
      await ref.read(userAdminRepositoryProvider).setUserActiveStatus(
            uid: u.uid,
            active: true,
            actor: actor,
          );
      _showSnack(l10n.accountReactivatedSnack(name));
      await _loadUsers();
    } catch (e) {
      _showSnack('$e');
    } finally {
      if (mounted) setState(() => _busyUids.remove(u.uid));
    }
  }

  Future<void> _blockUser(AppUser u, AppLocalizations l10n) async {
    final ok = await confirmBlockPendingUserDialog(
      context,
      pendingUser: u,
      l10n: l10n,
    );
    if (!ok || !mounted) return;
    setState(() => _busyUids.add(u.uid));
    try {
      await ref.read(userAdminRepositoryProvider).blockPendingUser(
            uid: u.uid,
            phone: u.phone,
          );
      _showSnack(
        l10n.pendingBlockedSnack(u.fullName.isEmpty ? u.email : u.fullName),
      );
      await _loadUsers();
    } catch (e) {
      _showSnack('$e');
    } finally {
      if (mounted) setState(() => _busyUids.remove(u.uid));
    }
  }

  Future<void> _unblockUser(AppUser u, AppLocalizations l10n) async {
    final ok = await confirmUnblockUserDialog(
      context,
      blockedUser: u,
      l10n: l10n,
    );
    if (!ok || !mounted) return;
    setState(() => _busyUids.add(u.uid));
    try {
      await ref.read(userAdminRepositoryProvider).unblockUser(uid: u.uid);
      _showSnack(
        l10n.accountUnblockedSnack(u.fullName.isEmpty ? u.email : u.fullName),
      );
      await _loadUsers();
    } catch (e) {
      _showSnack('$e');
    } finally {
      if (mounted) setState(() => _busyUids.remove(u.uid));
    }
  }

  Future<void> _deleteBlockedUser(AppUser u, AppLocalizations l10n) async {
    final ok = await confirmDeleteBlockedUserDialog(
      context,
      blockedUser: u,
      l10n: l10n,
    );
    if (!ok || !mounted) return;
    setState(() => _busyUids.add(u.uid));
    try {
      await ref.read(userAdminRepositoryProvider).deleteUserProfile(
            uid: u.uid,
            phone: u.phone,
          );
      _showSnack(
        l10n.profileDeletedSnack(u.fullName.isEmpty ? u.email : u.fullName),
      );
      await _loadUsers();
    } catch (e) {
      _showSnack('$e');
    } finally {
      if (mounted) setState(() => _busyUids.remove(u.uid));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = ref.watch(l10nProvider);
    final actor = ref.watch(currentUserProvider).valueOrNull;
    final camps = ref.watch(enrolledCampsProvider).valueOrNull ?? const <Camp>[];
    final theme = Theme.of(context);
    final primary = AppTheme.accentPrimary(context);
    final muted = AppTheme.mutedText(context);
    final border = AppTheme.subtleBorder(context);

    final managedCampIds = actor == null
        ? const <String>{}
        : camps
            .where((c) => c.managerIds.contains(actor.uid))
            .map((c) => c.id)
            .toSet();

    final allPending = _allUsers.where((u) {
      if (!u.hasPendingCampRequest) return false;
      if (actor?.isAdmin ?? false) return true;
      return managedCampIds.contains(u.requestedCampId);
    }).toList();

    final allActive = _allUsers
        .where((u) => u.active && !u.blocked && !u.deactivated)
        .toList();

    final allDeactivated = (actor?.isAdmin ?? false)
        ? _allUsers.where((u) => u.isDeactivated).toList()
        : const <AppUser>[];

    final allBlocked = (actor?.isAdmin ?? false)
        ? _allUsers.where((u) => u.blocked).toList()
        : const <AppUser>[];

    // Pick initial tab once data loads (Pending if any pending exist, else Active)
    if (!_loading && !_initializedDefaultTab) {
      _initializedDefaultTab = true;
      _selectedTab =
          allPending.isNotEmpty ? _UsersTab.pending : _UsersTab.active;
    }

    final showDeactivatedTab =
        (actor?.isAdmin ?? false) && allDeactivated.isNotEmpty;
    final showBlockedTab = (actor?.isAdmin ?? false) && allBlocked.isNotEmpty;

    _UsersTab effectiveTab = _selectedTab;
    if (!showDeactivatedTab && effectiveTab == _UsersTab.deactivated) {
      effectiveTab = _UsersTab.active;
    }
    if (!showBlockedTab && effectiveTab == _UsersTab.blocked) {
      effectiveTab = _UsersTab.active;
    }

    final query = _searchCtrl.text.trim();
    final filteredPending =
        allPending.where((u) => _matchesSearch(u, query)).toList();
    final filteredActive =
        allActive.where((u) => _matchesSearch(u, query)).toList();
    final filteredDeactivated =
        allDeactivated.where((u) => _matchesSearch(u, query)).toList();
    final filteredBlocked =
        allBlocked.where((u) => _matchesSearch(u, query)).toList();

    final tabsCount = 2 + (showDeactivatedTab ? 1 : 0) + (showBlockedTab ? 1 : 0);

    List<Widget> buildTabs({required bool compact}) => <Widget>[
          _TabPill(
            key: const Key('users_tab_pending'),
            label: l10n.manageUsersTabPending(allPending.length),
            selected: effectiveTab == _UsersTab.pending,
            accentColor: allPending.isNotEmpty ? AppTheme.amber : primary,
            compact: compact,
            onTap: () => setState(() => _selectedTab = _UsersTab.pending),
          ),
          _TabPill(
            key: const Key('users_tab_active'),
            label: l10n.manageUsersTabActive(allActive.length),
            selected: effectiveTab == _UsersTab.active,
            accentColor: primary,
            compact: compact,
            onTap: () => setState(() => _selectedTab = _UsersTab.active),
          ),
          if (showDeactivatedTab)
            _TabPill(
              key: const Key('users_tab_deactivated'),
              label: l10n.manageUsersTabDeactivated(allDeactivated.length),
              selected: effectiveTab == _UsersTab.deactivated,
              accentColor: AppTheme.amber,
              compact: compact,
              onTap: () => setState(() => _selectedTab = _UsersTab.deactivated),
            ),
          if (showBlockedTab)
            _TabPill(
              key: const Key('users_tab_blocked'),
              label: l10n.manageUsersTabBlocked(allBlocked.length),
              selected: effectiveTab == _UsersTab.blocked,
              accentColor: AppTheme.crimson,
              compact: compact,
              onTap: () => setState(() => _selectedTab = _UsersTab.blocked),
            ),
        ];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Clean Inline Header with Back + Refresh
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 12, 4),
              child: Row(
                children: [
                  IconButton(
                    key: const Key('manage_users_back_btn'),
                    icon: const Icon(Icons.arrow_back_rounded),
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  const SizedBox(width: 2),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.manageUsersPageTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                        ),
                        if (actor != null && !actor.isAdmin)
                          Text(
                            l10n.manageUsersManagerSubtitle,
                            maxLines: 2,
                            style: TextStyle(fontSize: 11.5, color: muted),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.refresh,
                    onPressed: _loading ? null : _loadUsers,
                    icon: Icon(Icons.refresh_rounded, color: primary),
                  ),
                ],
              ),
            ),

            // Search Field
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
              child: TextField(
                key: const Key('manage_users_search_input'),
                controller: _searchCtrl,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: l10n.manageUsersSearchHint,
                  prefixIcon: Icon(Icons.search_rounded, color: muted),
                  isDense: true,
                  suffixIcon: _searchCtrl.text.isNotEmpty
                      ? IconButton(
                          tooltip: l10n.clear,
                          icon: Icon(
                            Icons.cancel_rounded,
                            size: 19,
                            color: muted,
                          ),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() {});
                          },
                        )
                      : null,
                ),
              ),
            ),

            // Dynamic Segmented Tab Bar: fills 100% edge-to-edge symmetrically for 2-3 tabs on phones
            // (and 4 tabs on wide screens), switching to horizontal scroll only when genuinely too narrow.
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceAltColor(context),
                  borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                  border: Border.all(color: border),
                ),
                child: LayoutBuilder(
                  builder: (ctx, constraints) {
                    final fitsEqualWidth = tabsCount <= 2 ||
                        (tabsCount == 3 && constraints.maxWidth >= 310) ||
                        (tabsCount == 4 && constraints.maxWidth >= 460);
                    final visibleTabs = buildTabs(
                      compact: fitsEqualWidth && tabsCount >= 3,
                    );
                    if (fitsEqualWidth) {
                      return Row(
                        key: const Key('manage_users_tabs_equal'),
                        children: [
                          for (var i = 0; i < visibleTabs.length; i++) ...[
                            if (i > 0) const SizedBox(width: 4),
                            Expanded(child: visibleTabs[i]),
                          ],
                        ],
                      );
                    }
                    return SingleChildScrollView(
                      key: const Key('manage_users_tabs_scroll'),
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (var i = 0; i < visibleTabs.length; i++) ...[
                            if (i > 0) const SizedBox(width: 4),
                            visibleTabs[i],
                          ],
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),

            // Tab Body
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _loadError != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _loadError!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: AppTheme.crimson),
                                ),
                                const SizedBox(height: 12),
                                OutlinedButton.icon(
                                  onPressed: _loadUsers,
                                  icon: const Icon(Icons.refresh_rounded),
                                  label: Text(l10n.retry),
                                ),
                              ],
                            ),
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _loadUsers,
                          child: _buildTabContent(
                            context,
                            tab: effectiveTab,
                            actor: actor,
                            l10n: l10n,
                            query: query,
                            pendingUsers: filteredPending,
                            activeUsers: filteredActive,
                            deactivatedUsers: filteredDeactivated,
                            blockedUsers: filteredBlocked,
                            primary: primary,
                            muted: muted,
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabContent(
    BuildContext context, {
    required _UsersTab tab,
    required AppUser? actor,
    required AppLocalizations l10n,
    required String query,
    required List<AppUser> pendingUsers,
    required List<AppUser> activeUsers,
    required List<AppUser> deactivatedUsers,
    required List<AppUser> blockedUsers,
    required Color primary,
    required Color muted,
  }) {
    const listPadding = EdgeInsets.fromLTRB(
      14,
      2,
      14,
      AppTheme.floatingDockClearance + 24,
    );

    if (tab == _UsersTab.pending) {
      if (pendingUsers.isEmpty || actor == null) {
        return ListView(
          padding: listPadding,
          children: [
            _EmptyStateCard(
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
            actor: actor,
            onOpenCamp: (campId) => context.push('/camps/$campId'),
            onActionCompleted: _loadUsers,
          ),
        ],
      );
    }

    if (tab == _UsersTab.active) {
      if (activeUsers.isEmpty) {
        return ListView(
          padding: listPadding,
          children: [
            _EmptyStateCard(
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
        itemBuilder: (ctx, idx) {
          final u = activeUsers[idx];
          return _buildActiveUserCard(
            ctx,
            user: u,
            actor: actor,
            l10n: l10n,
            primary: primary,
            muted: muted,
          );
        },
      );
    }

    if (tab == _UsersTab.deactivated) {
      if (deactivatedUsers.isEmpty) {
        return ListView(
          padding: listPadding,
          children: [
            _EmptyStateCard(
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
        itemBuilder: (ctx, idx) {
          final u = deactivatedUsers[idx];
          return _buildDeactivatedUserCard(
            ctx,
            user: u,
            actor: actor,
            l10n: l10n,
            muted: muted,
          );
        },
      );
    }

    // Blocked tab
    if (blockedUsers.isEmpty) {
      return ListView(
        padding: listPadding,
        children: [
          _EmptyStateCard(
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
      itemBuilder: (ctx, idx) {
        final u = blockedUsers[idx];
        return _buildBlockedUserCard(
          ctx,
          user: u,
          l10n: l10n,
          primary: primary,
          muted: muted,
        );
      },
    );
  }

  Widget _buildActiveUserCard(
    BuildContext context, {
    required AppUser user,
    required AppUser? actor,
    required AppLocalizations l10n,
    required Color primary,
    required Color muted,
  }) {
    final isSelf = actor != null && user.uid == actor.uid;
    final busy = _busyUids.contains(user.uid);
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
                        _roleBadgeLabel(user.role, l10n),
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
                    onTap: () => _callPhone(phone),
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
                  await _changeRole(user, UserRole.instructor);
                } else if (action == 'role_manager') {
                  await _changeRole(user, UserRole.campManager);
                } else if (action == 'role_admin') {
                  await _changeRole(user, UserRole.admin);
                } else if (action == 'deactivate') {
                  await _deactivateUser(user, actor, l10n);
                } else if (action == 'block') {
                  await _blockUser(user, l10n);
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

  Widget _buildDeactivatedUserCard(
    BuildContext context, {
    required AppUser user,
    required AppUser? actor,
    required AppLocalizations l10n,
    required Color muted,
  }) {
    final busy = _busyUids.contains(user.uid);
    final phone = user.phone?.trim() ?? '';

    return Container(
      key: Key('deactivated_user_card_${user.uid}'),
      decoration: AppTheme.cardDecoration(
        context,
        borderColor: AppTheme.amber.withValues(alpha: 0.45),
        borderWidth: 1.15,
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppTheme.amber.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(11),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.warning_amber_rounded,
                  color: AppTheme.amber,
                  size: 22,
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
                            color: AppTheme.amber.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            l10n.deactivatedBadge,
                            style: const TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.amber,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      phone.isNotEmpty ? '${user.email} · $phone' : user.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  key: Key('reactivate_user_${user.uid}'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  onPressed:
                      busy ? null : () => _reactivateUser(user, actor, l10n),
                  icon: const Icon(Icons.check_circle_outline_rounded, size: 17),
                  label: Text(
                    l10n.reactivateAccountBtn,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  key: Key('block_deactivated_user_${user.uid}'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    foregroundColor: AppTheme.crimson,
                    side: BorderSide(
                      color: AppTheme.crimson.withValues(alpha: 0.55),
                    ),
                  ),
                  onPressed: busy ? null : () => _blockUser(user, l10n),
                  icon: const Icon(Icons.block_rounded, size: 16),
                  label: Text(
                    l10n.pendingShortBlockBtn,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBlockedUserCard(
    BuildContext context, {
    required AppUser user,
    required AppLocalizations l10n,
    required Color primary,
    required Color muted,
  }) {
    final busy = _busyUids.contains(user.uid);
    final phone = user.phone?.trim() ?? '';

    return Container(
      key: Key('blocked_user_card_${user.uid}'),
      decoration: AppTheme.cardDecoration(
        context,
        borderColor: AppTheme.crimson.withValues(alpha: 0.38),
        borderWidth: 1.15,
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppTheme.crimson.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(11),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.block_rounded,
                  color: AppTheme.crimson,
                  size: 21,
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
                            color: AppTheme.crimson.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            l10n.blockedBadge,
                            style: const TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.crimson,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      phone.isNotEmpty
                          ? '${user.email} · $phone'
                          : user.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: Key('unblock_user_${user.uid}'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    foregroundColor: primary,
                    side: BorderSide(color: primary.withValues(alpha: 0.45)),
                  ),
                  onPressed: busy ? null : () => _unblockUser(user, l10n),
                  icon: const Icon(Icons.lock_open_rounded, size: 17),
                  label: Text(
                    l10n.unblockAccountBtn,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  key: Key('delete_blocked_user_${user.uid}'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    foregroundColor: AppTheme.crimson,
                    side: BorderSide(
                      color: AppTheme.crimson.withValues(alpha: 0.55),
                    ),
                  ),
                  onPressed: busy ? null : () => _deleteBlockedUser(user, l10n),
                  icon: const Icon(Icons.delete_outline_rounded, size: 17),
                  label: Text(
                    l10n.deleteProfileBtn,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  final String label;
  final bool selected;
  final Color accentColor;
  final bool compact;
  final VoidCallback onTap;

  const _TabPill({
    super.key,
    required this.label,
    required this.selected,
    required this.accentColor,
    this.compact = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = AppTheme.mutedText(context);

    return Material(
      color: selected
          ? (isDark ? AppTheme.darkSurface : Colors.white)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(AppTheme.radiusSmall - 3),
      elevation: selected ? 0.5 : 0,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall - 3),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 6 : 12,
            vertical: 9,
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected ? accentColor : muted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyStateCard extends StatelessWidget {
  final IconData icon;
  final String message;

  const _EmptyStateCard({
    required this.icon,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    final muted = AppTheme.mutedText(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: AppTheme.cardDecoration(context),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 32, color: muted.withValues(alpha: 0.7)),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              color: muted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
