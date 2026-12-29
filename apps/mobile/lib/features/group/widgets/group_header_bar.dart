import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/generated/app_localizations.dart';

class GroupHeaderBar extends StatelessWidget {
  final String campName;
  final String statusLabel;
  final Color statusColor;
  final String title;
  final bool isLocked;
  final AppLocalizations l10n;
  final VoidCallback onReportTap;
  final VoidCallback? onRenameGroup;
  final VoidCallback? onChangeGroupPhoto;
  final VoidCallback? onDeleteGroup;

  const GroupHeaderBar({
    super.key,
    required this.campName,
    required this.statusLabel,
    required this.statusColor,
    required this.title,
    required this.isLocked,
    required this.l10n,
    required this.onReportTap,
    this.onRenameGroup,
    this.onChangeGroupPhoto,
    this.onDeleteGroup,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = AppTheme.accentPrimary(context);
    final muted = AppTheme.mutedText(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: statusColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          '$campName · $statusLabel',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                      height: 1.15,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  key: const Key('whatsapp_report_btn'),
                  borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                  onTap: onReportTap,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 8,
                    ),
                    decoration: AppTheme.cardDecoration(
                      context,
                      radius: AppTheme.radiusSmall,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.chat_outlined,
                          size: 16,
                          color: primary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          l10n.reportBtnShort,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (onRenameGroup != null ||
                onChangeGroupPhoto != null ||
                onDeleteGroup != null) ...[
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Container(
                  decoration: AppTheme.cardDecoration(
                    context,
                    radius: AppTheme.radiusSmall,
                  ),
                  child: PopupMenuButton<String>(
                    key: const Key('group_actions_menu_btn'),
                    tooltip: l10n.groupActionsMenuTooltip,
                    padding: EdgeInsets.zero,
                    constraints:
                        const BoxConstraints(minWidth: 36, minHeight: 36),
                    icon: Icon(
                      Icons.more_horiz_rounded,
                      size: 20,
                      color: primary,
                    ),
                    onSelected: (value) {
                      if (value == 'rename') onRenameGroup?.call();
                      if (value == 'photo') onChangeGroupPhoto?.call();
                      if (value == 'delete') onDeleteGroup?.call();
                    },
                    itemBuilder: (_) => [
                      if (onRenameGroup != null)
                        PopupMenuItem<String>(
                          key: const Key('group_menu_rename'),
                          value: 'rename',
                          child: Row(
                            children: [
                              const Icon(Icons.edit_outlined, size: 18),
                              const SizedBox(width: 10),
                              Flexible(
                                child: Text(
                                  l10n.renameGroupAction,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (onChangeGroupPhoto != null)
                        PopupMenuItem<String>(
                          key: const Key('group_menu_photo'),
                          value: 'photo',
                          child: Row(
                            children: [
                              const Icon(Icons.add_a_photo_outlined, size: 18),
                              const SizedBox(width: 10),
                              Flexible(
                                child: Text(
                                  l10n.changeGroupPhoto,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (onDeleteGroup != null)
                        PopupMenuItem<String>(
                          key: const Key('group_menu_delete'),
                          value: 'delete',
                          child: Row(
                            children: [
                              const Icon(
                                Icons.delete_outline_rounded,
                                size: 18,
                                color: AppTheme.crimson,
                              ),
                              const SizedBox(width: 10),
                              Flexible(
                                child: Text(
                                  l10n.deleteGroupAction,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppTheme.crimson,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
        if (isLocked) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: AppTheme.crimson,
              borderRadius: BorderRadius.circular(AppTheme.radiusControl),
            ),
            child: Row(
              children: [
                const Icon(Icons.lock_rounded, color: Colors.white, size: 17),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.campLocked,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
