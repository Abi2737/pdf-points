import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models/camp_models.dart';

/// Compact tappable status marker shown next to any instructor/account across the
/// app whenever their account is deactivated (yellow warning triangle) or blocked
/// (red block icon).
///
/// Tapping the marker opens a clear explanation popup describing the account state,
/// how to restore access, and—if [currentActor] is an Admin—a direct action button
/// to reactivate (or unblock) the account right away.
class AccountStatusWarningButton extends ConsumerWidget {
  final AppUser? linkedUser;
  final AppUser? currentActor;
  final String? fallbackName;

  const AccountStatusWarningButton({
    super.key,
    required this.linkedUser,
    required this.currentActor,
    this.fallbackName,
  });

  bool get _isBlocked => linkedUser?.blocked ?? false;

  /// Covers both explicit `deactivated: true` and legacy `active: false && !blocked`
  /// accounts (e.g. deactivated before the explicit `deactivated` field existed).
  bool get _isInactiveOrDeactivated =>
      linkedUser != null && !linkedUser!.blocked && !linkedUser!.active;

  Future<void> _showStatusPopup(BuildContext context, WidgetRef ref) async {
    final u = linkedUser;
    if (u == null) return;
    final l10n = ref.read(l10nProvider);
    final isAdmin = currentActor?.isAdmin ?? false;
    final displayName = u.fullName.isNotEmpty
        ? u.fullName
        : ((fallbackName?.trim().isNotEmpty ?? false)
            ? fallbackName!.trim()
            : u.email);
    final isBlocked = u.blocked;

    final bodyText = isBlocked
        ? l10n.accountStatusBlockedBody(displayName)
        : ((u.deactivatedByName?.trim().isNotEmpty ?? false)
            ? l10n.accountStatusDeactivatedBodyBy(
                displayName,
                u.deactivatedByName!.trim(),
              )
            : l10n.accountStatusDeactivatedBody(displayName));

    final accent = isBlocked ? AppTheme.crimson : AppTheme.amber;

    final action = await showDialog<String>(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                isBlocked ? Icons.block_rounded : Icons.warning_amber_rounded,
                color: accent,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                isBlocked
                    ? l10n.accountStatusBlockedTitle
                    : l10n.accountStatusDeactivatedTitle,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        content: Text(bodyText),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dCtx).pop(null),
            child: Text(l10n.closeBtn),
          ),
          if (isAdmin && !isBlocked)
            FilledButton.icon(
              key: const Key('popup_reactivate_user_btn'),
              onPressed: () => Navigator.of(dCtx).pop('reactivate'),
              icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
              label: Text(l10n.reactivateAccountBtn),
            ),
          if (isAdmin && isBlocked)
            OutlinedButton.icon(
              key: const Key('popup_unblock_user_btn'),
              onPressed: () => Navigator.of(dCtx).pop('unblock'),
              icon: const Icon(Icons.lock_open_rounded, size: 17),
              label: Text(l10n.unblockAccountBtn),
            ),
        ],
      ),
    );

    if (action == null || !context.mounted) return;
    final repo = ref.read(userAdminRepositoryProvider);
    try {
      if (action == 'reactivate') {
        await repo.setUserActiveStatus(
          uid: u.uid,
          active: true,
          actor: currentActor,
        );
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              margin: const EdgeInsets.fromLTRB(
                16,
                0,
                16,
                AppTheme.floatingDockClearance + 12,
              ),
              content: Text(l10n.accountReactivatedSnack(displayName)),
            ),
          );
        }
      } else if (action == 'unblock') {
        await repo.unblockUser(uid: u.uid);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              margin: const EdgeInsets.fromLTRB(
                16,
                0,
                16,
                AppTheme.floatingDockClearance + 12,
              ),
              content: Text(l10n.accountUnblockedSnack(displayName)),
            ),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text('$e'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!_isBlocked && !_isInactiveOrDeactivated) {
      return const SizedBox.shrink();
    }
    final l10n = ref.watch(l10nProvider);
    final isBlocked = _isBlocked;
    final color = isBlocked ? AppTheme.crimson : AppTheme.amber;

    return Tooltip(
      message: isBlocked
          ? l10n.accountStatusTooltipBlocked
          : l10n.accountStatusTooltipDeactivated,
      child: InkWell(
        key: Key('account_status_warning_${linkedUser!.uid}'),
        borderRadius: BorderRadius.circular(14),
        onTap: () => _showStatusPopup(context, ref),
        child: Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            shape: BoxShape.circle,
            border: Border.all(
              color: color.withValues(alpha: 0.45),
              width: 1,
            ),
          ),
          alignment: Alignment.center,
          child: Icon(
            isBlocked ? Icons.block_rounded : Icons.warning_amber_rounded,
            size: 16,
            color: color,
          ),
        ),
      ),
    );
  }
}
