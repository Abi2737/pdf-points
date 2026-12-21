import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_avatar_image.dart';
import '../../domain/models/camp_models.dart';
import '../camps/camp_creation_sheets.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _uploadingAvatar = false;
  bool _adminBusy = false;

  String _roleBadgeLabel(UserRole role, bool isRo) {
    switch (role) {
      case UserRole.admin:
        return 'ADMIN';
      case UserRole.campManager:
        return isRo ? 'RESPONSABIL' : 'MANAGER';
      case UserRole.instructor:
        return 'INSTRUCTOR';
    }
  }

  Future<void> _openManageUsersSheet(AppUser actor) async {
    final s = ref.read(stringsProvider);
    setState(() => _adminBusy = true);
    List<AppUser> users;
    try {
      users = await ref.read(campRepositoryProvider).listAllUsers();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(behavior: SnackBarBehavior.floating, content: Text('$e')),
        );
      }
      return;
    } finally {
      if (mounted) setState(() => _adminBusy = false);
    }

    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            return SafeArea(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(sheetCtx).size.height * 0.80,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.isRo
                                ? 'Instructori & Aprobări conturi (${users.length})'
                                : 'Instructors & Account Approvals (${users.length})',
                            style: Theme.of(sheetCtx).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                          if (!actor.isAdmin) ...[
                            const SizedBox(height: 2),
                            Text(
                              s.isRo
                                  ? 'Ca Responsabil de tabără poți aproba conturile noi în așteptare.'
                                  : 'As Camp Manager you can approve pending accounts.',
                              style: Theme.of(sheetCtx).textTheme.bodySmall,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: users.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, idx) {
                          final u = users[idx];
                          final isSelf = u.uid == actor.uid;
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: u.active
                                  ? AppTheme.sprucePrimary
                                  : AppTheme.amber,
                              foregroundColor: Colors.white,
                              child: Text(
                                u.firstName.isNotEmpty
                                    ? u.firstName[0].toUpperCase()
                                    : '?',
                                style: const TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                            title: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    u.fullName,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: (u.active
                                            ? AppTheme.sprucePrimary
                                            : AppTheme.amber)
                                        .withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    u.active
                                        ? _roleBadgeLabel(u.role, s.isRo)
                                        : (s.isRo ? 'ÎN AȘTEPTARE' : 'PENDING'),
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: u.active
                                          ? AppTheme.sprucePrimary
                                          : AppTheme.amber,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            subtitle: Text(
                              u.email,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: isSelf
                                ? null
                                : !u.active
                                    ? FilledButton(
                                        style: FilledButton.styleFrom(
                                          minimumSize: const Size(0, 36),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                          ),
                                        ),
                                        onPressed: () async {
                                          await ref
                                              .read(campRepositoryProvider)
                                              .setUserActiveStatus(
                                                uid: u.uid,
                                                active: true,
                                              );
                                          setSheetState(() {
                                            users[idx] = u.copyWith(active: true);
                                          });
                                        },
                                        child: Text(s.isRo ? 'Aprobă' : 'Approve'),
                                      )
                                    : actor.isAdmin
                                        ? PopupMenuButton<String>(
                                            icon: const Icon(Icons.more_vert_rounded),
                                            onSelected: (action) async {
                                              final repo =
                                                  ref.read(campRepositoryProvider);
                                              if (action == 'role_admin' ||
                                                  action == 'role_manager' ||
                                                  action == 'role_instructor') {
                                                final nextRole = switch (action) {
                                                  'role_admin' => UserRole.admin,
                                                  'role_manager' =>
                                                    UserRole.campManager,
                                                  _ => UserRole.instructor,
                                                };
                                                await repo.setUserRole(
                                                  uid: u.uid,
                                                  role: nextRole,
                                                );
                                                setSheetState(() {
                                                  users[idx] =
                                                      u.copyWith(role: nextRole);
                                                });
                                                return;
                                              }
                                              if (action == 'deactivate') {
                                                final ok = await showDialog<bool>(
                                                  context: sheetCtx,
                                                  builder: (cCtx) => AlertDialog(
                                                    title: Text(
                                                      s.isRo
                                                          ? 'Dezactivezi contul?'
                                                          : 'Deactivate account?',
                                                    ),
                                                    content: Text(
                                                      s.isRo
                                                          ? '${u.fullName} nu va mai putea accesa taberele până la reactivare.'
                                                          : '${u.fullName} will lose access to camps until reactivated.',
                                                    ),
                                                    actions: [
                                                      TextButton(
                                                        onPressed: () =>
                                                            Navigator.of(cCtx)
                                                                .pop(false),
                                                        child: Text(s.cancel),
                                                      ),
                                                      FilledButton(
                                                        style: FilledButton.styleFrom(
                                                          backgroundColor:
                                                              AppTheme.crimson,
                                                        ),
                                                        onPressed: () =>
                                                            Navigator.of(cCtx)
                                                                .pop(true),
                                                        child: Text(
                                                          s.isRo
                                                              ? 'Dezactivează'
                                                              : 'Deactivate',
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                );
                                                if (ok != true) return;
                                                await repo.setUserActiveStatus(
                                                  uid: u.uid,
                                                  active: false,
                                                );
                                                setSheetState(() {
                                                  users[idx] =
                                                      u.copyWith(active: false);
                                                });
                                              }
                                            },
                                            itemBuilder: (_) => [
                                              PopupMenuItem(
                                                value: 'role_instructor',
                                                child: Row(
                                                  children: [
                                                    Icon(
                                                      u.role == UserRole.instructor
                                                          ? Icons.check_rounded
                                                          : Icons.person_outline,
                                                      size: 18,
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Text(s.isRo
                                                        ? 'Rol: Instructor'
                                                        : 'Role: Instructor'),
                                                  ],
                                                ),
                                              ),
                                              PopupMenuItem(
                                                value: 'role_manager',
                                                child: Row(
                                                  children: [
                                                    Icon(
                                                      u.role == UserRole.campManager
                                                          ? Icons.check_rounded
                                                          : Icons
                                                              .admin_panel_settings_outlined,
                                                      size: 18,
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Text(s.isRo
                                                        ? 'Rol: Responsabil de tabără'
                                                        : 'Role: Camp Manager'),
                                                  ],
                                                ),
                                              ),
                                              PopupMenuItem(
                                                value: 'role_admin',
                                                child: Row(
                                                  children: [
                                                    Icon(
                                                      u.role == UserRole.admin
                                                          ? Icons.check_rounded
                                                          : Icons.security_rounded,
                                                      size: 18,
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Text(s.isRo
                                                        ? 'Rol: Admin'
                                                        : 'Role: Admin'),
                                                  ],
                                                ),
                                              ),
                                              const PopupMenuDivider(),
                                              PopupMenuItem(
                                                value: 'deactivate',
                                                child: Row(
                                                  children: [
                                                    const Icon(
                                                      Icons.block_rounded,
                                                      size: 18,
                                                      color: AppTheme.crimson,
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Text(
                                                      s.isRo
                                                          ? 'Dezactivează contul'
                                                          : 'Deactivate account',
                                                      style: const TextStyle(
                                                        color: AppTheme.crimson,
                                                        fontWeight: FontWeight.w600,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          )
                                        : null,
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _pickProfilePhoto() async {
    final s = ref.read(stringsProvider);
    final repo = ref.read(authRepositoryProvider);
    if (repo == null) return;

    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 78,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      setState(() => _uploadingAvatar = true);
      await repo.updateProfilePhoto(bytes: bytes);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(
              s.isRo ? 'Poza de profil a fost actualizată ✓' : 'Profile photo updated ✓',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text('$e'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _uploadingAvatar = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final lang = ref.watch(appLangProvider);
    final themeMode = ref.watch(themeModeProvider);
    final user = ref.watch(currentUserProvider).valueOrNull;
    final bundle = ref.watch(activeCampBundleProvider).valueOrNull;

    return Scaffold(
      appBar: AppBar(title: Text(s.tabSettings)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (user != null)
            Card(
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                leading: GestureDetector(
                  onTap: _uploadingAvatar ? null : _pickProfilePhoto,
                  child: Stack(
                    children: [
                      ClipOval(
                        child: AppPhotoView(
                          photoUrl: user.photoUrl,
                          width: 52,
                          height: 52,
                          fallback: CircleAvatar(
                            radius: 26,
                            backgroundColor: AppTheme.sprucePrimary,
                            foregroundColor: Colors.white,
                            child: Text(
                              user.firstName.isNotEmpty
                                  ? user.firstName[0].toUpperCase()
                                  : 'I',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 18,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(
                            color: AppTheme.sprucePrimary,
                            shape: BoxShape.circle,
                          ),
                          child: _uploadingAvatar
                              ? const SizedBox(
                                  width: 12,
                                  height: 12,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(
                                  Icons.camera_alt_rounded,
                                  size: 12,
                                  color: Colors.white,
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
                title: Row(
                  children: [
                    Flexible(
                      child: Text(
                        user.fullName,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (user.isAdmin || user.isCampManager) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppTheme.sprucePrimary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          _roleBadgeLabel(user.role, s.isRo),
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.sprucePrimary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user.email),
                    const SizedBox(height: 2),
                    Text(
                      s.changeProfilePhoto,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.sprucePrimary,
                      ),
                    ),
                  ],
                ),
                onTap: _uploadingAvatar ? null : _pickProfilePhoto,
              ),
            ),
          const SizedBox(height: 14),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.language_rounded),
                  title: Text(s.language),
                  trailing: SegmentedButton<AppLang>(
                    segments: const [
                      ButtonSegment(value: AppLang.ro, label: Text('RO')),
                      ButtonSegment(value: AppLang.en, label: Text('EN')),
                    ],
                    selected: {lang},
                    onSelectionChanged: (set) {
                      ref.read(appLangProvider.notifier).setLang(set.first);
                    },
                    showSelectedIcon: false,
                  ),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.dark_mode_outlined),
                  title: Text(s.darkMode),
                  subtitle: Text(s.darkModeSub),
                  value: themeMode == ThemeMode.dark,
                  onChanged: (val) {
                    ref.read(themeModeProvider.notifier).setDark(val);
                  },
                ),
              ],
            ),
          ),
          if (user != null && user.canApproveInstructors) ...[
            const SizedBox(height: 14),
            Card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: Text(
                      user.isAdmin
                          ? (s.isRo ? 'Administrare Firebase (v2)' : 'Firebase Admin (v2)')
                          : (s.isRo ? 'Responsabil de tabără (v2)' : 'Camp Manager (v2)'),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.sprucePrimary,
                      ),
                    ),
                  ),
                  ListTile(
                    key: const Key('admin_import_excel_btn'),
                    enabled: !_adminBusy,
                    leading: const Icon(
                      Icons.table_view_rounded,
                      color: AppTheme.sprucePrimary,
                    ),
                    title: Text(
                      s.isRo
                          ? 'Importă tabere din Excel (.xlsx)'
                          : 'Import camps from Excel (.xlsx)',
                    ),
                    subtitle: Text(
                      s.isRo
                          ? 'Încarcă unul sau mai multe fișiere .xlsx pe 2027 direct în Firestore'
                          : 'Upload one or more .xlsx files for 2027 directly to Firestore',
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () =>
                        showImportExcelCampsDialog(context, ref, creator: user),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    key: const Key('admin_manage_users_btn'),
                    enabled: !_adminBusy,
                    leading: const Icon(
                      Icons.manage_accounts_rounded,
                      color: AppTheme.sprucePrimary,
                    ),
                    title: Text(
                      user.isAdmin
                          ? (s.isRo
                              ? 'Instructori, Roluri & Aprobări'
                              : 'Instructors, Roles & Approvals')
                          : (s.isRo
                              ? 'Aprobări instructori noi'
                              : 'Approve New Instructors'),
                    ),
                    subtitle: Text(
                      user.isAdmin
                          ? (s.isRo
                              ? 'Aprobă conturi, setează Responsabili de tabără sau dezactivează'
                              : 'Approve accounts, assign Camp Managers, or revoke access')
                          : (s.isRo
                              ? 'Aprobă conturile noi în așteptare'
                              : 'Approve pending instructor accounts'),
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: _adminBusy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.chevron_right_rounded),
                    onTap: () => _openManageUsersSheet(user),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          Card(
            child: Column(
              children: [
                if (bundle != null) ...[
                  ListTile(
                    leading: const Icon(Icons.terrain_outlined),
                    title: Text(s.changeCamp),
                    subtitle: Text(bundle.camp.name),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.go('/camps'),
                  ),
                  const Divider(height: 1),
                ],
                ListTile(
                  leading: const Icon(Icons.logout_rounded, color: AppTheme.crimson),
                  title: Text(
                    s.logout,
                    style: const TextStyle(
                      color: AppTheme.crimson,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onTap: () => signOutAll(ref),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
