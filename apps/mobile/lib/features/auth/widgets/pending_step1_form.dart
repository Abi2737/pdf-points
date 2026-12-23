import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/generated/app_localizations.dart';

class PendingStep1Form extends StatelessWidget {
  final TextEditingController codeCtrl;
  final bool changingCode;
  final bool obscureInviteCode;
  final bool busyCode;
  final String? resolvedError;
  final AppLocalizations l10n;
  final VoidCallback onToggleCodeVisibility;
  final VoidCallback onSubmitCode;
  final VoidCallback onCancelChangeCode;

  const PendingStep1Form({
    super.key,
    required this.codeCtrl,
    required this.changingCode,
    required this.obscureInviteCode,
    required this.busyCode,
    required this.resolvedError,
    required this.l10n,
    required this.onToggleCodeVisibility,
    required this.onSubmitCode,
    required this.onCancelChangeCode,
  });

  @override
  Widget build(BuildContext context) {
    final primary = AppTheme.accentPrimary(context);
    final onPrimary = AppTheme.onAccentPrimary(context);
    final muted = AppTheme.mutedText(context);

    return Container(
      key: const Key('pending_code_form_card'),
      decoration: AppTheme.cardDecoration(context),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.key_rounded, color: primary, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      changingCode
                          ? l10n.pendingChangeCodeTitle
                          : l10n.pendingStep2Title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      l10n.pendingStep2Subtitle,
                      style: TextStyle(fontSize: 12, color: muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextFormField(
            key: const Key('camp_invite_code_input'),
            controller: codeCtrl,
            obscureText: obscureInviteCode,
            enableSuggestions: false,
            autocorrect: false,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => onSubmitCode(),
            decoration: InputDecoration(
              labelText: l10n.pendingCampCodeLabel,
              prefixIcon: const Icon(Icons.qr_code_2_rounded),
              suffixIcon: IconButton(
                key: const Key('toggle_pending_code_visibility'),
                tooltip: obscureInviteCode
                    ? l10n.showCodeTooltip
                    : l10n.hideCodeTooltip,
                icon: Icon(
                  obscureInviteCode
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 20,
                  color: muted,
                ),
                onPressed: onToggleCodeVisibility,
              ),
            ),
          ),
          if (resolvedError != null) ...[
            const SizedBox(height: 12),
            Container(
              key: const Key('pending_error_banner'),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.crimson.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppTheme.crimson.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: AppTheme.crimson,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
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
              ),
            ),
          ],
          const SizedBox(height: 14),
          FilledButton.icon(
            key: const Key('submit_camp_code_btn'),
            onPressed: busyCode ? null : onSubmitCode,
            icon: busyCode
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: onPrimary,
                    ),
                  )
                : const Icon(Icons.send_rounded, size: 18),
            label: Text(l10n.pendingSubmitRequest),
          ),
          if (changingCode) ...[
            const SizedBox(height: 6),
            TextButton(
              onPressed: busyCode ? null : onCancelChangeCode,
              child: Text(l10n.cancel),
            ),
          ],
        ],
      ),
    );
  }
}
