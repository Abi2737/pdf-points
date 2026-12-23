import 'package:flutter/material.dart';
import 'package:flutter_core_ui/flutter_core_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/ui/language_toggle.dart';
import '../../../domain/models/camp_models.dart';
import '../../../l10n/generated/app_localizations.dart';

class SettingsPreferencesCard extends StatelessWidget {
  final AppLocalizations l10n;
  final ThemeMode themeMode;
  final ValueChanged<bool> onDarkModeChanged;
  final AppUser? user;
  final bool biometricSupported;
  final bool biometricEnabled;
  final bool biometricBusy;
  final ValueChanged<bool> onToggleBiometrics;

  const SettingsPreferencesCard({
    super.key,
    required this.l10n,
    required this.themeMode,
    required this.onDarkModeChanged,
    required this.user,
    required this.biometricSupported,
    required this.biometricEnabled,
    required this.biometricBusy,
    required this.onToggleBiometrics,
  });

  @override
  Widget build(BuildContext context) {
    final primary = AppTheme.accentPrimary(context);
    final iconTheme = IconThemeData(color: primary);
    final canToggleBio =
        !biometricBusy && (biometricEnabled || biometricSupported);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsSectionHeader(title: l10n.settingsPreferencesHeader),
        SettingsSectionGroup(
          borderRadius: AppTheme.radiusCard,
          items: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              child: Row(
                children: [
                  SettingsRowIcon(
                    icon: Icons.language_rounded,
                    iconThemeData: iconTheme,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      l10n.language,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const LanguageToggle(compact: false),
                ],
              ),
            ),
            SettingsToggleRow(
              title: l10n.darkMode,
              icon: Icons.dark_mode_outlined,
              iconThemeData: iconTheme,
              value: themeMode == ThemeMode.dark,
              onChanged: onDarkModeChanged,
            ),
            if (user != null)
              Opacity(
                opacity: canToggleBio ? 1.0 : 0.48,
                child: AbsorbPointer(
                  absorbing: !canToggleBio,
                  child: SettingsToggleRow(
                    key: const Key('biometric_settings_switch'),
                    title: l10n.biometricSettingTitle,
                    icon: Icons.fingerprint_rounded,
                    iconThemeData: iconTheme,
                    value: biometricEnabled,
                    onChanged: onToggleBiometrics,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
