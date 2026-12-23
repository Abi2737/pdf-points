import 'package:flutter/material.dart';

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
    final muted = AppTheme.mutedText(context);
    final border = AppTheme.subtleBorder(context);

    return Container(
      decoration: AppTheme.cardDecoration(context),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            ListTile(
              leading: Icon(Icons.language_rounded, color: primary),
              title: Text(
                l10n.language,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              trailing: const LanguageToggle(compact: false),
            ),
            Divider(height: 1, color: border),
            SwitchListTile(
              secondary: Icon(Icons.dark_mode_outlined, color: primary),
              title: Text(
                l10n.darkMode,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              subtitle: Text(
                l10n.darkModeSub,
                style: TextStyle(fontSize: 12, color: muted),
              ),
              value: themeMode == ThemeMode.dark,
              onChanged: onDarkModeChanged,
            ),
            if (user != null) ...[
              Divider(height: 1, color: border),
              SwitchListTile(
                key: const Key('biometric_settings_switch'),
                secondary: Icon(Icons.fingerprint_rounded, color: primary),
                title: Text(
                  l10n.biometricSettingTitle,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                subtitle: Text(
                  biometricEnabled
                      ? l10n.biometricSubActive
                      : (biometricSupported
                          ? l10n.biometricSubSupported
                          : l10n.biometricSubUnsupported),
                  style: TextStyle(fontSize: 12, color: muted),
                ),
                value: biometricEnabled,
                onChanged: (biometricBusy ||
                        (!biometricEnabled && !biometricSupported))
                    ? null
                    : onToggleBiometrics,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
