import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_avatar_image.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _uploadingAvatar = false;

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
                title: Text(
                  user.fullName,
                  style: const TextStyle(fontWeight: FontWeight.w700),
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
