import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
                leading: CircleAvatar(
                  backgroundColor: AppTheme.sprucePrimary,
                  foregroundColor: Colors.white,
                  child: Text(
                    user.firstName.isNotEmpty ? user.firstName[0].toUpperCase() : 'I',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                title: Text(
                  user.fullName,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  isDemo ? '${user.email} · ${s.demoBanner}' : user.email,
                ),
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
                ListTile(
                  leading: const Icon(Icons.swap_horiz_rounded),
                  title: Text(s.changeCamp),
                  subtitle: bundle != null ? Text(bundle.camp.name) : null,
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    ref.read(activeCampIdProvider.notifier).state = null;
                  },
                ),
                if (isDemo) ...[
                  const Divider(height: 1),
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
