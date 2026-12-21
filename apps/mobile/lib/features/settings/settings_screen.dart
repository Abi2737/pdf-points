import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_avatar_image.dart';
import '../../domain/models/camp_models.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _uploadingAvatar = false;
  bool _adminBusy = false;

  Future<void> _runV1Cleanup(AppUser adminUser) async {
    final s = ref.read(stringsProvider);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: Text(
          s.isRo ? 'Curăță datele vechi v1?' : 'Clean up legacy v1 data?',
        ),
        content: Text(
          s.isRo
              ? 'Această acțiune va:\n'
                  '• Șterge câmpurile vechi din users (groupId, is_super, isInstructor, id, username, image_url)\n'
                  '• Șterge colecția todays-pending-lifts-update\n'
                  '• Inițializa colecția globală lift-points (Poiana Brașov)\n'
                  '• Șterge taberele vechi din v1 (taberele noi v2 rămân intacte)'
              : 'This action will:\n'
                  '• Strip legacy v1 fields from users (groupId, is_super, isInstructor, id, username, image_url)\n'
                  '• Delete todays-pending-lifts-update\n'
                  '• Seed global lift-points (Poiana Brașov)\n'
                  '• Delete legacy v1 camps (v2 camps are untouched)',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dCtx).pop(false),
            child: Text(s.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.crimson),
            onPressed: () => Navigator.of(dCtx).pop(true),
            child: Text(s.isRo ? 'Curăță acum' : 'Clean up now'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _adminBusy = true);
    try {
      final res = await ref
          .read(campRepositoryProvider)
          .cleanupLegacyV1Data(adminUser: adminUser);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 6),
            content: Text(
              s.isRo
                  ? 'Curățare gata ✓ Users: ${res.usersCleaned}, Tabere v1: ${res.legacyCampsDeleted}, Pending: ${res.pendingUpdatesDeleted}, lift-points: ${res.liftPointsSeeded}.'
                  : 'Cleanup done ✓ Users: ${res.usersCleaned}, Legacy camps: ${res.legacyCampsDeleted}, Pending: ${res.pendingUpdatesDeleted}, lift-points: ${res.liftPointsSeeded}.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 6),
            content: Text('$e'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _adminBusy = false);
    }
  }

  Future<void> _seedTestCamp(AppUser adminUser) async {
    final s = ref.read(stringsProvider);
    setState(() => _adminBusy = true);
    try {
      final camp = await ref
          .read(campRepositoryProvider)
          .seedV2TestCamp(adminUser: adminUser);
      if (mounted) {
        ref.read(activeCampIdProvider.notifier).state = camp.id;
        ref.read(selectedSkiDayProvider.notifier).state =
            camp.skiDays.isNotEmpty ? camp.skiDays.first : null;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(
              s.isRo
                  ? 'Tabără test creată ✓ Cod intrare: ${camp.joinCode}'
                  : 'Test camp created ✓ Join code: ${camp.joinCode}',
            ),
          ),
        );
        context.go('/home');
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
      if (mounted) setState(() => _adminBusy = false);
    }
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
    final isDemo = ref.watch(isDemoModeProvider);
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
                    if (user.role == UserRole.admin) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppTheme.sprucePrimary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'ADMIN',
                          style: TextStyle(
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
                    Text(isDemo ? '${user.email} · ${s.demoBanner}' : user.email),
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
          if (!isDemo && user != null && user.role == UserRole.admin) ...[
            const SizedBox(height: 14),
            Card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: Text(
                      s.isRo ? 'Admin Firebase (v2)' : 'Firebase Admin Tools (v2)',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.sprucePrimary,
                      ),
                    ),
                  ),
                  ListTile(
                    key: const Key('admin_cleanup_v1_btn'),
                    enabled: !_adminBusy,
                    leading: const Icon(
                      Icons.cleaning_services_rounded,
                      color: AppTheme.amber,
                    ),
                    title: Text(
                      s.isRo
                          ? 'Curăță datele vechi v1 & inițializează lift-points'
                          : 'Clean legacy v1 data & seed global lift-points',
                    ),
                    subtitle: Text(
                      s.isRo
                          ? 'Curăță câmpurile vechi din users, șterge taberele v1 și populează lift-points'
                          : 'Strips old user fields, removes legacy v1 camps & seeds Poiana lift-points',
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: _adminBusy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.chevron_right_rounded),
                    onTap: () => _runV1Cleanup(user),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    key: const Key('admin_seed_camp_btn'),
                    enabled: !_adminBusy,
                    leading: const Icon(
                      Icons.add_business_rounded,
                      color: AppTheme.sprucePrimary,
                    ),
                    title: Text(
                      s.isRo
                          ? 'Creează tabără de test v2 în Firestore'
                          : 'Create v2 test camp in Firestore',
                    ),
                    subtitle: Text(
                      s.isRo
                          ? 'Creează o tabără Poiana Brașov (cod: pdftest) cu tine înrolat'
                          : 'Creates a Poiana Brașov camp (code: pdftest) enrolled for your account',
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _seedTestCamp(user),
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
                    leading: const Icon(Icons.swap_horiz_rounded),
                    title: Text(s.changeCamp),
                    subtitle: Text(bundle.camp.name),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () {
                      ref.read(activeCampIdProvider.notifier).state = null;
                      context.go('/home');
                    },
                  ),
                  const Divider(height: 1),
                ],
                if (isDemo) ...[
                  ListTile(
                    leading: const Icon(Icons.restart_alt_rounded, color: AppTheme.amber),
                    title: Text(s.resetDemo),
                    onTap: () async {
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (dCtx) => AlertDialog(
                          title: Text(s.resetDemo),
                          content: Text(
                            s.isRo
                                ? 'Sigur vrei să ștergi modificările din Modul Demo și să revii la datele inițiale?'
                                : 'Are you sure you want to wipe Demo Mode changes and restore initial data?',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.of(dCtx).pop(false),
                              child: Text(s.cancel),
                            ),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppTheme.crimson,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () => Navigator.of(dCtx).pop(true),
                              child: Text(s.isRo ? 'Resetează' : 'Reset'),
                            ),
                          ],
                        ),
                      );
                      if (confirmed != true) return;
                      await ref.read(campRepositoryProvider).resetDemoData();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            behavior: SnackBarBehavior.floating,
                            content: Text(
                              s.isRo ? 'Datele Demo au fost resetate ✓' : 'Demo data reset ✓',
                            ),
                          ),
                        );
                      }
                    },
                  ),
                ],
                const Divider(height: 1),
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
