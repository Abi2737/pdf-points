import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/ui/app_avatar_image.dart';
import '../../../domain/models/camp_models.dart';
import '../../../l10n/generated/app_localizations.dart';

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

class PendingRequestRow extends StatelessWidget {
  final AppUser pendingUser;
  final bool busy;
  final bool showCampChip;
  final bool isAdminActor;
  final AppLocalizations l10n;
  final ValueChanged<String>? onOpenCamp;
  final ValueChanged<String> onCallPhone;
  final VoidCallback onApprove;
  final ValueChanged<String> onReject;
  final VoidCallback onBlock;

  const PendingRequestRow({
    super.key,
    required this.pendingUser,
    required this.busy,
    required this.showCampChip,
    required this.isAdminActor,
    required this.l10n,
    required this.onOpenCamp,
    required this.onCallPhone,
    required this.onApprove,
    required this.onReject,
    required this.onBlock,
  });

  @override
  Widget build(BuildContext context) {
    final primary = AppTheme.accentPrimary(context);
    final muted = AppTheme.mutedText(context);
    final relTime = _formatRelativeTime(pendingUser.requestedAt, l10n);
    final campLabel = (pendingUser.requestedCampName?.trim().isNotEmpty ?? false)
        ? pendingUser.requestedCampName!.trim()
        : (pendingUser.requestedCampId ?? '');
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
                        if (showCampChip && campLabel.isNotEmpty)
                          InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: (onOpenCamp != null &&
                                    pendingUser.requestedCampId != null)
                                ? () =>
                                    onOpenCamp!(pendingUser.requestedCampId!)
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
                            onTap: () => onCallPhone(phone),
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
            onPressed: busy ? null : onApprove,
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
                  onPressed: busy ? null : () => onReject(campLabel),
                  icon: const Icon(Icons.close_rounded, size: 17),
                  label: Text(
                    l10n.pendingRejectBtn,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              if (isAdminActor) ...[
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
                    onPressed: busy ? null : onBlock,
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
