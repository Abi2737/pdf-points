import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models/camp_models.dart';
import 'widgets/pending_request_dialogs.dart';
import 'widgets/pending_request_row.dart';

export 'widgets/pending_request_dialogs.dart';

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
      await ref.read(userAdminRepositoryProvider).approvePendingUser(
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
      await ref.read(userAdminRepositoryProvider).rejectPendingUser(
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
      await ref.read(userAdminRepositoryProvider).blockPendingUser(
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
            PendingRequestRow(
              pendingUser: widget.requests[i],
              busy: _busyUids.contains(widget.requests[i].uid),
              showCampChip: widget.showCampChip,
              isAdminActor: widget.actor.isAdmin,
              l10n: l10n,
              onOpenCamp: widget.onOpenCamp,
              onCallPhone: _callPhone,
              onApprove: () => _approve(widget.requests[i]),
              onReject: (campLabel) => _reject(widget.requests[i], campLabel),
              onBlock: () => _block(widget.requests[i]),
            ),
          ],
        ],
      ),
    );
  }
}
