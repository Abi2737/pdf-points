import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models/camp_models.dart';
import '../../l10n/generated/app_localizations.dart';
import '../camps/pending_requests_widgets.dart';
import 'widgets/manage_users_dialogs.dart';
import 'widgets/manage_users_header.dart';
import 'widgets/manage_users_tab_bar.dart';
import 'widgets/manage_users_tab_content.dart';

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
  UsersTab _selectedTab = UsersTab.pending;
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

  bool _matchesSearch(AppUser u, String query) {
    if (query.isEmpty) return true;
    final q = query.toLowerCase();
    return u.fullName.toLowerCase().contains(q) ||
        u.email.toLowerCase().contains(q) ||
        (u.phone?.toLowerCase().contains(q) ?? false) ||
        (u.requestedCampName?.toLowerCase().contains(q) ?? false);
  }

  Future<void> _runUserAction(
    String uid,
    Future<void> Function() action, {
    String? successSnack,
  }) async {
    setState(() => _busyUids.add(uid));
    try {
      await action();
      if (successSnack != null) _showSnack(successSnack);
      await _loadUsers();
    } catch (e) {
      _showSnack('$e');
    } finally {
      if (mounted) setState(() => _busyUids.remove(uid));
    }
  }

  Future<void> _changeRole(AppUser u, UserRole nextRole) async {
    await _runUserAction(
      u.uid,
      () => ref.read(userAdminRepositoryProvider).setUserRole(
            uid: u.uid,
            role: nextRole,
          ),
    );
  }

  Future<void> _deactivateUser(
    AppUser u,
    AppUser? actor,
    AppLocalizations l10n,
  ) async {
    final ok = await confirmDeactivateUserDialog(context, user: u, l10n: l10n);
    if (!ok || !mounted) return;
    final name = u.fullName.isEmpty ? u.email : u.fullName;
    await _runUserAction(
      u.uid,
      () => ref.read(userAdminRepositoryProvider).setUserActiveStatus(
            uid: u.uid,
            active: false,
            actor: actor,
          ),
      successSnack: l10n.accountDeactivatedSnack(name),
    );
  }

  Future<void> _reactivateUser(
    AppUser u,
    AppUser? actor,
    AppLocalizations l10n,
  ) async {
    final ok = await confirmReactivateUserDialog(context, user: u, l10n: l10n);
    if (!ok || !mounted) return;
    final name = u.fullName.isEmpty ? u.email : u.fullName;
    await _runUserAction(
      u.uid,
      () => ref.read(userAdminRepositoryProvider).setUserActiveStatus(
            uid: u.uid,
            active: true,
            actor: actor,
          ),
      successSnack: l10n.accountReactivatedSnack(name),
    );
  }

  Future<void> _blockUser(AppUser u, AppLocalizations l10n) async {
    final ok = await confirmBlockPendingUserDialog(
      context,
      pendingUser: u,
      l10n: l10n,
    );
    if (!ok || !mounted) return;
    final name = u.fullName.isEmpty ? u.email : u.fullName;
    await _runUserAction(
      u.uid,
      () => ref.read(userAdminRepositoryProvider).blockPendingUser(
            uid: u.uid,
            phone: u.phone,
          ),
      successSnack: l10n.pendingBlockedSnack(name),
    );
  }

  Future<void> _unblockUser(AppUser u, AppLocalizations l10n) async {
    final ok = await confirmUnblockUserDialog(
      context,
      blockedUser: u,
      l10n: l10n,
    );
    if (!ok || !mounted) return;
    final name = u.fullName.isEmpty ? u.email : u.fullName;
    await _runUserAction(
      u.uid,
      () => ref.read(userAdminRepositoryProvider).unblockUser(uid: u.uid),
      successSnack: l10n.accountUnblockedSnack(name),
    );
  }

  Future<void> _deleteBlockedUser(AppUser u, AppLocalizations l10n) async {
    final ok = await confirmDeleteBlockedUserDialog(
      context,
      blockedUser: u,
      l10n: l10n,
    );
    if (!ok || !mounted) return;
    final name = u.fullName.isEmpty ? u.email : u.fullName;
    await _runUserAction(
      u.uid,
      () => ref.read(userAdminRepositoryProvider).deleteUserProfile(
            uid: u.uid,
            phone: u.phone,
          ),
      successSnack: l10n.profileDeletedSnack(name),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = ref.watch(l10nProvider);
    final actor = ref.watch(currentUserProvider).valueOrNull;
    final camps = ref.watch(enrolledCampsProvider).valueOrNull ?? const <Camp>[];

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

    if (!_loading && !_initializedDefaultTab) {
      _initializedDefaultTab = true;
      _selectedTab =
          allPending.isNotEmpty ? UsersTab.pending : UsersTab.active;
    }

    final showDeactivatedTab =
        (actor?.isAdmin ?? false) && allDeactivated.isNotEmpty;
    final showBlockedTab = (actor?.isAdmin ?? false) && allBlocked.isNotEmpty;

    UsersTab effectiveTab = _selectedTab;
    if (!showDeactivatedTab && effectiveTab == UsersTab.deactivated) {
      effectiveTab = UsersTab.active;
    }
    if (!showBlockedTab && effectiveTab == UsersTab.blocked) {
      effectiveTab = UsersTab.active;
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

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ManageUsersHeader(
              actor: actor,
              l10n: l10n,
              loading: _loading,
              searchController: _searchCtrl,
              onBack: () => Navigator.of(context).maybePop(),
              onRefresh: _loadUsers,
              onSearchChanged: () => setState(() {}),
            ),
            ManageUsersTabBar(
              selectedTab: effectiveTab,
              pendingCount: allPending.length,
              activeCount: allActive.length,
              deactivatedCount: allDeactivated.length,
              blockedCount: allBlocked.length,
              showDeactivatedTab: showDeactivatedTab,
              showBlockedTab: showBlockedTab,
              l10n: l10n,
              onSelectTab: (tab) => setState(() => _selectedTab = tab),
            ),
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
                                  style:
                                      const TextStyle(color: AppTheme.crimson),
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
                          child: ManageUsersTabContent(
                            tab: effectiveTab,
                            actor: actor,
                            l10n: l10n,
                            query: query,
                            pendingUsers: filteredPending,
                            activeUsers: filteredActive,
                            deactivatedUsers: filteredDeactivated,
                            blockedUsers: filteredBlocked,
                            busyUids: _busyUids,
                            onOpenCamp: (campId) =>
                                context.push('/camps/$campId'),
                            onReload: _loadUsers,
                            onCallPhone: _callPhone,
                            onChangeRole: _changeRole,
                            onDeactivate: (u) => _deactivateUser(u, actor, l10n),
                            onReactivate: (u) => _reactivateUser(u, actor, l10n),
                            onBlock: (u) => _blockUser(u, l10n),
                            onUnblock: (u) => _unblockUser(u, l10n),
                            onDeleteBlocked: (u) => _deleteBlockedUser(u, l10n),
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
