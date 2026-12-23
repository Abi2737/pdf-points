import 'package:flutter/material.dart';

import '../../../core/auth/biometric_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/ui/app_avatar_image.dart';
import '../../../domain/models/camp_models.dart';
import '../../../l10n/generated/app_localizations.dart';

class BiometricLockCard extends StatelessWidget {
  final AppUser? currentUser;
  final BiometricState biometric;
  final AppLocalizations l10n;
  final String? resolvedError;
  final bool biometricBusy;
  final bool anyBusy;
  final VoidCallback onUnlock;
  final VoidCallback onSwitchAccount;

  const BiometricLockCard({
    super.key,
    required this.currentUser,
    required this.biometric,
    required this.l10n,
    required this.resolvedError,
    required this.biometricBusy,
    required this.anyBusy,
    required this.onUnlock,
    required this.onSwitchAccount,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final initial = (currentUser?.firstName.isNotEmpty == true
            ? currentUser!.firstName[0]
            : (biometric.cachedName?.isNotEmpty == true
                ? biometric.cachedName![0]
                : 'I'))
        .toUpperCase();
    final displayName = currentUser?.firstName.isNotEmpty == true
        ? currentUser!.firstName
        : (biometric.cachedName ?? 'Instructor');

    return Container(
      key: const Key('biometric_unlock_card'),
      decoration: AppTheme.cardDecoration(context),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: AppPhotoView(
                photoUrl: currentUser?.photoUrl ?? biometric.cachedPhotoUrl,
                width: 58,
                height: 58,
                fallback: Container(
                  width: 58,
                  height: 58,
                  decoration: const BoxDecoration(
                    gradient: AppTheme.headerGradient,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    initial,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            l10n.authWelcomeBack(displayName),
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            currentUser?.email ?? biometric.cachedEmail ?? '',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              color: AppTheme.mutedText(context),
            ),
          ),
          if (resolvedError != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.crimson.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppTheme.crimson.withValues(alpha: 0.35),
                ),
              ),
              child: Text(
                resolvedError!,
                style: const TextStyle(
                  color: AppTheme.crimson,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            key: const Key('biometric_unlock_btn'),
            onPressed: anyBusy ? null : onUnlock,
            icon: biometricBusy
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: AppTheme.onAccentPrimary(context),
                    ),
                  )
                : const Icon(
                    Icons.fingerprint_rounded,
                    size: 22,
                  ),
            label: Text(l10n.authBiometricButton),
          ),
          const SizedBox(height: 10),
          TextButton.icon(
            key: const Key('biometric_switch_account_btn'),
            onPressed: anyBusy ? null : onSwitchAccount,
            icon: const Icon(
              Icons.switch_account_outlined,
              size: 18,
            ),
            label: Text(l10n.authBiometricSwitchAccount),
          ),
        ],
      ),
    );
  }
}
