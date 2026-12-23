import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_avatar_image.dart';
import '../../domain/models/camp_models.dart';
import '../../l10n/generated/app_localizations.dart';

/// Shows a mandatory confirmation modal before rejecting a pending camp request.
/// Rejecting preserves the user's account and personal details so they can
/// re-enter a different camp code if needed.
Future<bool> confirmRejectPendingUserDialog(
  BuildContext context, {
  required AppUser pendingUser,
  required String campName,
  required AppLocalizations l10n,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l10n.rejectPendingDialogTitle),
      content: Text(
        l10n.rejectPendingDialogBody(
          pendingUser.fullName.isEmpty
              ? pendingUser.email
              : pendingUser.fullName,
          pendingUser.email,
          campName,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('confirm_reject_pending_btn'),
          style: FilledButton.styleFrom(
            backgroundColor: AppTheme.amber,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(l10n.rejectPendingConfirm),
        ),
      ],
    ),
  );
  return result == true;
}

/// Shows a mandatory confirmation modal before an Admin blocks an account
/// (e.g. a camp participant who registered by mistake).
Future<bool> confirmBlockPendingUserDialog(
  BuildContext context, {
  required AppUser pendingUser,
  required AppLocalizations l10n,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l10n.blockPendingDialogTitle),
      content: Text(
        l10n.blockPendingDialogBody(
          pendingUser.fullName.isEmpty
              ? pendingUser.email
              : pendingUser.fullName,
          pendingUser.email,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('confirm_block_pending_btn'),
          style: FilledButton.styleFrom(
            backgroundColor: AppTheme.crimson,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(l10n.blockPendingConfirm),
        ),
      ],
    ),
  );
  return result == true;
}

/// Shows a mandatory confirmation modal before an Admin unblocks a blocked account.
Future<bool> confirmUnblockUserDialog(
  BuildContext context, {
  required AppUser blockedUser,
  required AppLocalizations l10n,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l10n.unblockDialogTitle),
      content: Text(
        l10n.unblockDialogBody(
          blockedUser.fullName.isEmpty
              ? blockedUser.email
              : blockedUser.fullName,
          blockedUser.email,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('confirm_unblock_user_btn'),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(l10n.unblockConfirmBtn),
        ),
      ],
    ),
  );
  return result == true;
}

/// Shows a mandatory confirmation modal before an Admin deletes a blocked user's
/// Firestore profile (explicitly noting that Firebase Auth credentials remain).
Future<bool> confirmDeleteBlockedUserDialog(
  BuildContext context, {
  required AppUser blockedUser,
  required AppLocalizations l10n,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l10n.deleteBlockedDialogTitle),
      content: Text(
        l10n.deleteBlockedDialogBody(
          blockedUser.fullName.isEmpty
              ? blockedUser.email
              : blockedUser.fullName,
          blockedUser.email,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('confirm_delete_blocked_user_btn'),
          style: FilledButton.styleFrom(
            backgroundColor: AppTheme.crimson,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(l10n.deleteBlockedConfirmBtn),
        ),
      ],
    ),
  );
  return result == true;
}

String _formatRelativeTime(String? iso, AppLocalizations l10n) {
  if (iso == null || iso.isEmpty) return '';
  final dt = DateTime.tryParse(iso)?.toLocal();
  if (dt == null) return '';
  final diff = DateTime.now().difference(dt);
  if (diff.inMinutes < 1) return l10n.timeJustNow;
  if (diff.inMinutes < 60) return l10n.timeMinutesAgo(diff.inMinutes);
  if (diff.inHours < 24) return l10n.timeHoursAgo(diff.inHours);
  if (diff.inDays < 7) return l10n.timeDaysAgo(diff.inDays);
  return '${dt.day.toString().padLeft(2, '0')}.${dt.month.toString().padLeft(2, '0')}.${dt.year}';
}

/// Reusable Alpine Glass Crisp card displaying pending instructor approval requests
/// with 1-tap Approve, confirmation-guarded Reject (keeps profile), and
/// Admin-only confirmation-guarded Block (for non-instructor/participant accounts).
class PendingRequestsCard extends ConsumerStatefulWidget {
  final List<AppUser> requests;
  final AppUser actor;
  final String? titleOverride;
  final String? subtitleOverride;
  final bool showCampChip;
  final ValueChanged<String>? onOpenCamp;
  final VoidCallback? onActionCompleted;

  const PendingRequestsCard({
    super.key,
    required this.requests,
    required this.actor,
    this.titleOverride,
    this.subtitleOverride,
    this.showCampChip = true,
    this.onOpenCamp,
    this.onActionCompleted,
  });

  @override
  ConsumerState<PendingRequestsCard> createState() =>
      _PendingRequestsCardState();
}

class _PendingRequestsCardState extends ConsumerState<PendingRequestsCard> {
  final Set<String> _busyUids = {};

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(
          16,
          0,
          16,
          AppTheme.floatingDockClearance + 12,
        ),
        content: Text(message),
      ),
    );
  }

  Future<void> _approve(AppUser pendingUser) async {
    final l10n = ref.read(l10nProvider);
    setState(() => _busyUids.add(pendingUser.uid));
    try {
      await ref.read(campRepositoryProvider).approvePendingUser(
            pendingUser: pendingUser,
            actor: widget.actor,
          );
      _showSnack(
        l10n.pendingApprovedSnack(
          pendingUser.fullName.isEmpty
              ? pendingUser.email
              : pendingUser.fullName,
        ),
      );
      widget.onActionCompleted?.call();
    } catch (e) {
      _showSnack('$e');
    } finally {
      if (mounted) setState(() => _busyUids.remove(pendingUser.uid));
    }
  }

  Future<void> _reject(AppUser pendingUser, String campLabel) async {
    final l10n = ref.read(l10nProvider);
    final confirmed = await confirmRejectPendingUserDialog(
      context,
      pendingUser: pendingUser,
      campName: campLabel,
      l10n: l10n,
    );
    if (!confirmed || !mounted) return;

    setState(() => _busyUids.add(pendingUser.uid));
    try {
      await ref.read(campRepositoryProvider).rejectPendingUser(
            uid: pendingUser.uid,
            campName: campLabel,
          );
      _showSnack(
        l10n.pendingRejectedSnack(
          pendingUser.fullName.isEmpty
              ? pendingUser.email
              : pendingUser.fullName,
        ),
      );
      widget.onActionCompleted?.call();
    } catch (e) {
      _showSnack('$e');
    } finally {
      if (mounted) setState(() => _busyUids.remove(pendingUser.uid));
    }
  }

  Future<void> _block(AppUser pendingUser) async {
    final l10n = ref.read(l10nProvider);
    final confirmed = await confirmBlockPendingUserDialog(
      context,
      pendingUser: pendingUser,
      l10n: l10n,
    );
    if (!confirmed || !mounted) return;

    setState(() => _busyUids.add(pendingUser.uid));
    try {
      await ref.read(campRepositoryProvider).blockPendingUser(
            uid: pendingUser.uid,
            phone: pendingUser.phone,
          );
      _showSnack(
        l10n.pendingBlockedSnack(
          pendingUser.fullName.isEmpty
              ? pendingUser.email
              : pendingUser.fullName,
        ),
      );
      widget.onActionCompleted?.call();
    } catch (e) {
      _showSnack('$e');
    } finally {
      if (mounted) setState(() => _busyUids.remove(pendingUser.uid));
    }
  }

  Future<void> _callPhone(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone.trim());
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.requests.isEmpty) return const SizedBox.shrink();

    final l10n = ref.watch(l10nProvider);
    final primary = AppTheme.accentPrimary(context);
    final muted = AppTheme.mutedText(context);
    final border = AppTheme.subtleBorder(context);
    final count = widget.requests.length;

    final title = widget.titleOverride ?? l10n.pendingRequestsTitle(count);
    final subtitle = widget.subtitleOverride ?? l10n.pendingRequestsSubtitle;

    return Container(
      decoration: AppTheme.cardDecoration(
        context,
        borderColor: AppTheme.amber.withValues(alpha: 0.48),
        borderWidth: 1.25,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            decoration: BoxDecoration(
              color: AppTheme.amber.withValues(alpha: 0.09),
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppTheme.amber.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.how_to_reg_rounded,
                    color: AppTheme.amber,
                    size: 19,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        subtitle,
                        style: TextStyle(fontSize: 11.5, color: muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          for (var i = 0; i < widget.requests.length; i++) ...[
            if (i > 0) Divider(height: 1, color: border),
            _buildRequestRow(
              context,
              pendingUser: widget.requests[i],
              l10n: l10n,
              primary: primary,
              muted: muted,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRequestRow(
    BuildContext context, {
    required AppUser pendingUser,
    required AppLocalizations l10n,
    required Color primary,
    required Color muted,
  }) {
    final busy = _busyUids.contains(pendingUser.uid);
    final relTime = _formatRelativeTime(pendingUser.requestedAt, l10n);
    final campLabel = (pendingUser.requestedCampName?.trim().isNotEmpty ?? false)
        ? pendingUser.requestedCampName!.trim()
        : (pendingUser.requestedJoinCode ?? pendingUser.requestedCampId ?? '');
    final phone = pendingUser.phone?.trim() ?? '';

    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(11),
                child: AppPhotoView(
                  photoUrl: pendingUser.photoUrl,
                  width: 42,
                  height: 42,
                  fallback: Container(
                    width: 42,
                    height: 42,
                    color: AppTheme.amber.withValues(alpha: 0.18),
                    alignment: Alignment.center,
                    child: Text(
                      pendingUser.firstName.isNotEmpty
                          ? pendingUser.firstName[0].toUpperCase()
                          : '?',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: AppTheme.amber,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            pendingUser.fullName.isEmpty
                                ? pendingUser.email
                                : pendingUser.fullName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14.5,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.amber.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            l10n.pendingBadge,
                            style: const TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.amber,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      relTime.isNotEmpty
                          ? '${pendingUser.email} · $relTime'
                          : pendingUser.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: muted),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (widget.showCampChip && campLabel.isNotEmpty)
                          InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: (widget.onOpenCamp != null &&
                                    pendingUser.requestedCampId != null)
                                ? () => widget
                                    .onOpenCamp!(pendingUser.requestedCampId!)
                                : null,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: primary.withValues(alpha: 0.11),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.terrain_rounded,
                                    size: 13,
                                    color: primary,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      campLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        if (phone.isNotEmpty)
                          InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () => _callPhone(phone),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.surfaceAltColor(context),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.call_outlined,
                                    size: 13,
                                    color: primary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    phone,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            key: Key('approve_pending_${pendingUser.uid}'),
            style: FilledButton.styleFrom(
              minimumSize: const Size(double.infinity, 44),
            ),
            onPressed: busy ? null : () => _approve(pendingUser),
            icon: busy
                ? SizedBox(
                    width: 15,
                    height: 15,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppTheme.onAccentPrimary(context),
                    ),
                  )
                : const Icon(Icons.check_rounded, size: 18),
            label: Text(
              l10n.pendingApproveEnroll,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: Key('reject_pending_${pendingUser.uid}'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    foregroundColor: AppTheme.amber,
                    side: BorderSide(
                      color: AppTheme.amber.withValues(alpha: 0.55),
                    ),
                  ),
                  onPressed: busy ? null : () => _reject(pendingUser, campLabel),
                  icon: const Icon(Icons.close_rounded, size: 17),
                  label: Text(
                    l10n.pendingRejectBtn,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              if (widget.actor.isAdmin) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    key: Key('block_pending_${pendingUser.uid}'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      foregroundColor: AppTheme.crimson,
                      side: BorderSide(
                        color: AppTheme.crimson.withValues(alpha: 0.55),
                      ),
                    ),
                    onPressed: busy ? null : () => _block(pendingUser),
                    icon: const Icon(Icons.block_rounded, size: 16),
                    label: Text(
                      l10n.pendingShortBlockBtn,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
