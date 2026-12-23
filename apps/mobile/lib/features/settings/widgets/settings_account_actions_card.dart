import 'package:flutter/material.dart';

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
    final muted = AppTheme.mutedText(context);
    final border = AppTheme.subtleBorder(context);

    return Container(
      decoration: AppTheme.cardDecoration(context),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            if (campName != null) ...[
              ListTile(
                leading: Icon(Icons.terrain_outlined, color: primary),
                title: Text(
                  l10n.changeCamp,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                subtitle: Text(
                  campName!,
                  style: TextStyle(fontSize: 12, color: muted),
                ),
                trailing: Icon(Icons.chevron_right_rounded, color: muted),
                onTap: onChangeCamp,
              ),
              Divider(height: 1, color: border),
            ],
            if (user != null && biometricEnabled) ...[
              ListTile(
                key: const Key('lock_now_biometric_btn'),
                leading: Icon(Icons.lock_outline_rounded, color: primary),
                title: Text(
                  l10n.lockBiometricTileTitle,
                  style: TextStyle(
                    color: primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                subtitle: Text(
                  l10n.lockBiometricTileSubtitle,
                  style: TextStyle(fontSize: 12, color: muted),
                ),
                onTap: onLockBiometric,
              ),
              Divider(height: 1, color: border),
            ],
            ListTile(
              leading: const Icon(
                Icons.logout_rounded,
                color: AppTheme.crimson,
              ),
              title: Text(
                biometricEnabled ? l10n.fullSignOut : l10n.signOut,
                style: const TextStyle(
                  color: AppTheme.crimson,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              onTap: onSignOut,
            ),
          ],
        ),
      ),
    );
  }
}
