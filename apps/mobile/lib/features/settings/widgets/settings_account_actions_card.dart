import 'package:flutter/material.dart';
import 'package:flutter_core_ui/flutter_core_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/models/camp_models.dart';
import '../../../l10n/generated/app_localizations.dart';

class SettingsAccountActionsCard extends StatelessWidget {
  final AppLocalizations l10n;
  final String? campName;
  final AppUser? user;
  final bool biometricEnabled;
  final VoidCallback onChangeCamp;
  final VoidCallback onLockBiometric;
  final VoidCallback onSignOut;

  const SettingsAccountActionsCard({
    super.key,
    required this.l10n,
    required this.campName,
    required this.user,
    required this.biometricEnabled,
    required this.onChangeCamp,
    required this.onLockBiometric,
    required this.onSignOut,
  });

  @override
  Widget build(BuildContext context) {
    final primary = AppTheme.accentPrimary(context);
    final iconTheme = IconThemeData(color: primary);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsSectionHeader(title: l10n.settingsAccountHeader),
        SettingsSectionGroup(
          borderRadius: AppTheme.radiusCard,
          items: [
            if (campName != null)
              SettingsNavigationRow(
                title: l10n.changeCamp,
                icon: Icons.terrain_outlined,
                iconThemeData: iconTheme,
                trailingValue: campName!,
                onTap: onChangeCamp,
              ),
            if (user != null && biometricEnabled)
              SettingsNavigationRow(
                key: const Key('lock_now_biometric_btn'),
                title: l10n.lockBiometricTileTitle,
                icon: Icons.lock_outline_rounded,
                iconThemeData: iconTheme,
                showTrailingIcon: false,
                onTap: onLockBiometric,
              ),
            InkWell(
              onTap: onSignOut,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    const SettingsRowIcon(
                      icon: Icons.logout_rounded,
                      iconThemeData: IconThemeData(color: AppTheme.crimson),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        biometricEnabled ? l10n.fullSignOut : l10n.signOut,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.crimson,
                                ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
