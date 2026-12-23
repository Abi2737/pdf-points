import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/ui/language_toggle.dart';
import '../../../l10n/generated/app_localizations.dart';

class PendingTopBar extends StatelessWidget {
  final AppLocalizations l10n;

  const PendingTopBar({super.key, required this.l10n});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = AppTheme.mutedText(context);

    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            gradient:
                isDark ? AppTheme.darkHeaderGradient : AppTheme.headerGradient,
            borderRadius: BorderRadius.circular(10),
          ),
          padding: const EdgeInsets.all(7),
          child: Image.asset(
            'assets/images/logo.png',
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Icon(
              Icons.downhill_skiing_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.appTitle,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  letterSpacing: -0.2,
                ),
              ),
              Text(
                l10n.pendingVerificationSubtitle,
                style: TextStyle(fontSize: 11.5, color: muted),
              ),
            ],
          ),
        ),
        const LanguageToggle(
          key: Key('pending_lang_switch'),
          compact: false,
        ),
      ],
    );
  }
}

class PendingInstructorsNotice extends StatelessWidget {
  final AppLocalizations l10n;

  const PendingInstructorsNotice({super.key, required this.l10n});

  @override
  Widget build(BuildContext context) {
    final primary = AppTheme.accentPrimary(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
        border: Border.all(color: primary.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(Icons.shield_outlined, size: 16, color: primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              l10n.instructorsOnlyNotice,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: primary,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PendingRejectedBanner extends StatelessWidget {
  final String rejectedCampName;
  final AppLocalizations l10n;

  const PendingRejectedBanner({
    super.key,
    required this.rejectedCampName,
    required this.l10n,
  });

  @override
  Widget build(BuildContext context) {
    final muted = AppTheme.mutedText(context);

    return Container(
      key: const Key('pending_rejected_banner'),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppTheme.amber.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(AppTheme.radiusControl),
        border: Border.all(color: AppTheme.amber.withValues(alpha: 0.48)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              Icons.info_outline_rounded,
              color: AppTheme.amber,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.pendingRejectedTitle(rejectedCampName),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  l10n.pendingRejectedBody,
                  style: TextStyle(fontSize: 12, color: muted, height: 1.35),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
