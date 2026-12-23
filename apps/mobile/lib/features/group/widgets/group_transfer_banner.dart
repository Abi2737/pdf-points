import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/models/tracking_models.dart';
import '../../../l10n/generated/app_localizations.dart';

class GroupTransferBanner extends StatelessWidget {
  final GroupTransferNotice notice;
  final AppLocalizations l10n;
  final VoidCallback onAcknowledge;

  const GroupTransferBanner({
    super.key,
    required this.notice,
    required this.l10n,
    required this.onAcknowledge,
  });

  @override
  Widget build(BuildContext context) {
    final primary = AppTheme.accentPrimary(context);
    final onPrimary = AppTheme.onAccentPrimary(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        key: Key('transfer_notice_${notice.id}'),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: primary.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(AppTheme.radiusCard),
          border: Border.all(
            color: primary.withValues(alpha: 0.30),
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: primary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.swap_horiz_rounded,
                color: onPrimary,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                l10n.transferNoticeText(
                  notice.participantName,
                  notice.toGroupName ?? '-',
                  notice.movedByName,
                ),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 6),
            TextButton(
              key: Key('ack_transfer_${notice.id}'),
              onPressed: onAcknowledge,
              child: Text(l10n.acknowledgeNotice),
            ),
          ],
        ),
      ),
    );
  }
}
