import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_avatar_image.dart';
import '../../domain/models/camp_models.dart';

/// Shows a mandatory confirmation modal before permanently deleting a pending account request.
Future<bool> confirmDeletePendingUserDialog(
  BuildContext context, {
  required AppUser pendingUser,
  required AppStrings strings,
}) async {
  final isRo = strings.isRo;
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(
        isRo ? 'Ștergi cererea de activare?' : 'Delete activation request?',
      ),
      content: Text(
        isRo
            ? 'Contul în așteptare pentru ${pendingUser.fullName} (${pendingUser.email}) va fi șters. Utilizatorul va fi deconectat automat și va trebui să se reconecteze dacă dorește să trimită o nouă cerere.'
            : 'The pending account for ${pendingUser.fullName} (${pendingUser.email}) will be deleted. They will be signed out automatically and can sign in again to submit a new request.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(strings.cancel),
        ),
        FilledButton(
          key: const Key('confirm_delete_pending_btn'),
          style: FilledButton.styleFrom(
            backgroundColor: AppTheme.crimson,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(isRo ? 'Șterge cererea' : 'Delete request'),
        ),
      ],
    ),
  );
  return result == true;
}

String _formatRelativeTime(String? iso, bool isRo) {
  if (iso == null || iso.isEmpty) return '';
  final dt = DateTime.tryParse(iso)?.toLocal();
  if (dt == null) return '';
  final diff = DateTime.now().difference(dt);
  if (diff.inMinutes < 1) {
    return isRo ? 'chiar acum' : 'just now';
  }
  if (diff.inMinutes < 60) {
    return isRo ? 'acum ${diff.inMinutes} min' : '${diff.inMinutes}m ago';
  }
  if (diff.inHours < 24) {
    return isRo ? 'acum ${diff.inHours} h' : '${diff.inHours}h ago';
  }
  if (diff.inDays < 7) {
    return isRo ? 'acum ${diff.inDays} zile' : '${diff.inDays}d ago';
  }
  return '${dt.day.toString().padLeft(2, '0')}.${dt.month.toString().padLeft(2, '0')}.${dt.year}';
}

/// Reusable Alpine Glass Crisp card displaying pending instructor approval requests
/// with 1-tap Approve and confirmation-guarded Delete actions.
class PendingRequestsCard extends ConsumerStatefulWidget {
  final List<AppUser> requests;
  final AppUser actor;
  final String? titleOverride;
  final String? subtitleOverride;
  final bool showCampChip;
  final ValueChanged<String>? onOpenCamp;

  const PendingRequestsCard({
    super.key,
    required this.requests,
    required this.actor,
    this.titleOverride,
    this.subtitleOverride,
    this.showCampChip = true,
    this.onOpenCamp,
  });

  @override
  ConsumerState<PendingRequestsCard> createState() =>
      _PendingRequestsCardState();
}

class _PendingRequestsCardState extends ConsumerState<PendingRequestsCard> {
  final Set<String> _busyUids = {};

  Future<void> _approve(AppUser pendingUser) async {
    final s = ref.read(stringsProvider);
    setState(() => _busyUids.add(pendingUser.uid));
    try {
      await ref.read(campRepositoryProvider).approvePendingUser(
            pendingUser: pendingUser,
            actor: widget.actor,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.fromLTRB(
              16,
              0,
              16,
              AppTheme.floatingDockClearance + 12,
            ),
            content: Text(
              s.isRo
                  ? '${pendingUser.fullName} a fost aprobat și înrolat în tabără ✓'
                  : '${pendingUser.fullName} approved and enrolled in camp ✓',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.fromLTRB(
              16,
              0,
              16,
              AppTheme.floatingDockClearance + 12,
            ),
            content: Text('$e'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busyUids.remove(pendingUser.uid));
    }
  }

  Future<void> _delete(AppUser pendingUser) async {
    final s = ref.read(stringsProvider);
    final confirmed = await confirmDeletePendingUserDialog(
      context,
      pendingUser: pendingUser,
      strings: s,
    );
    if (!confirmed || !mounted) return;

    setState(() => _busyUids.add(pendingUser.uid));
    try {
      await ref
          .read(campRepositoryProvider)
          .deletePendingUser(uid: pendingUser.uid);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.fromLTRB(
              16,
              0,
              16,
              AppTheme.floatingDockClearance + 12,
            ),
            content: Text(
              s.isRo
                  ? 'Cererea pentru ${pendingUser.fullName} a fost ștearsă.'
                  : 'Request for ${pendingUser.fullName} was deleted.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.fromLTRB(
              16,
              0,
              16,
              AppTheme.floatingDockClearance + 12,
            ),
            content: Text('$e'),
          ),
        );
      }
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

    final s = ref.watch(stringsProvider);
    final primary = AppTheme.accentPrimary(context);
    final muted = AppTheme.mutedText(context);
    final border = AppTheme.subtleBorder(context);
    final count = widget.requests.length;

    final title = widget.titleOverride ??
        (s.isRo
            ? 'Cereri de activare · $count'
            : 'Activation Requests · $count');
    final subtitle = widget.subtitleOverride ??
        (s.isRo
            ? 'Instructori care au introdus codul taberei și așteaptă confirmarea ta.'
            : 'Instructors who entered a camp code and are waiting for approval.');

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
              isRo: s.isRo,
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
    required bool isRo,
    required Color primary,
    required Color muted,
  }) {
    final busy = _busyUids.contains(pendingUser.uid);
    final relTime = _formatRelativeTime(pendingUser.requestedAt, isRo);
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
                            isRo ? 'ÎN AȘTEPTARE' : 'PENDING',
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
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: Key('delete_pending_${pendingUser.uid}'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    foregroundColor: AppTheme.crimson,
                    side: BorderSide(
                      color: AppTheme.crimson.withValues(alpha: 0.45),
                    ),
                  ),
                  onPressed: busy ? null : () => _delete(pendingUser),
                  icon: const Icon(Icons.delete_outline_rounded, size: 17),
                  label: Text(isRo ? 'Șterge' : 'Delete'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  key: Key('approve_pending_${pendingUser.uid}'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 40),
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
                  label: Text(isRo ? 'Aprobă & Înrolează' : 'Approve & Enroll'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
