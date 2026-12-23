import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/models/camp_models.dart';
import '../../../l10n/generated/app_localizations.dart';

class DeactivatedUserCard extends StatelessWidget {
  final AppUser user;
  final AppLocalizations l10n;
  final bool busy;
  final VoidCallback onReactivate;
  final VoidCallback onBlock;

  const DeactivatedUserCard({
    super.key,
    required this.user,
    required this.l10n,
    required this.busy,
    required this.onReactivate,
    required this.onBlock,
  });

  @override
  Widget build(BuildContext context) {
    final muted = AppTheme.mutedText(context);
    final phone = user.phone?.trim() ?? '';

    return Container(
      key: Key('deactivated_user_card_${user.uid}'),
      decoration: AppTheme.cardDecoration(
        context,
        borderColor: AppTheme.amber.withValues(alpha: 0.45),
        borderWidth: 1.15,
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppTheme.amber.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(11),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.warning_amber_rounded,
                  color: AppTheme.amber,
                  size: 22,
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
                            user.fullName.isEmpty ? user.email : user.fullName,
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
                            l10n.deactivatedBadge,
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
                      phone.isNotEmpty ? '${user.email} · $phone' : user.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: muted),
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
                child: FilledButton.icon(
                  key: Key('reactivate_user_${user.uid}'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  onPressed: busy ? null : onReactivate,
                  icon: const Icon(Icons.check_circle_outline_rounded, size: 17),
                  label: Text(
                    l10n.reactivateAccountBtn,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  key: Key('block_deactivated_user_${user.uid}'),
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
          ),
        ],
      ),
    );
  }
}
