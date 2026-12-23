import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/generated/app_localizations.dart';

enum UsersTab { pending, active, deactivated, blocked }

class ManageUsersTabBar extends StatelessWidget {
  final UsersTab selectedTab;
  final int pendingCount;
  final int activeCount;
  final int deactivatedCount;
  final int blockedCount;
  final bool showDeactivatedTab;
  final bool showBlockedTab;
  final AppLocalizations l10n;
  final ValueChanged<UsersTab> onSelectTab;

  const ManageUsersTabBar({
    super.key,
    required this.selectedTab,
    required this.pendingCount,
    required this.activeCount,
    required this.deactivatedCount,
    required this.blockedCount,
    required this.showDeactivatedTab,
    required this.showBlockedTab,
    required this.l10n,
    required this.onSelectTab,
  });

  @override
  Widget build(BuildContext context) {
    final primary = AppTheme.accentPrimary(context);
    final border = AppTheme.subtleBorder(context);
    final tabsCount = 2 + (showDeactivatedTab ? 1 : 0) + (showBlockedTab ? 1 : 0);

    List<Widget> buildTabs({required bool compact}) => <Widget>[
          _TabPill(
            key: const Key('users_tab_pending'),
            label: l10n.manageUsersTabPending(pendingCount),
            selected: selectedTab == UsersTab.pending,
            accentColor: pendingCount > 0 ? AppTheme.amber : primary,
            compact: compact,
            onTap: () => onSelectTab(UsersTab.pending),
          ),
          _TabPill(
            key: const Key('users_tab_active'),
            label: l10n.manageUsersTabActive(activeCount),
            selected: selectedTab == UsersTab.active,
            accentColor: primary,
            compact: compact,
            onTap: () => onSelectTab(UsersTab.active),
          ),
          if (showDeactivatedTab)
            _TabPill(
              key: const Key('users_tab_deactivated'),
              label: l10n.manageUsersTabDeactivated(deactivatedCount),
              selected: selectedTab == UsersTab.deactivated,
              accentColor: AppTheme.amber,
              compact: compact,
              onTap: () => onSelectTab(UsersTab.deactivated),
            ),
          if (showBlockedTab)
            _TabPill(
              key: const Key('users_tab_blocked'),
              label: l10n.manageUsersTabBlocked(blockedCount),
              selected: selectedTab == UsersTab.blocked,
              accentColor: AppTheme.crimson,
              compact: compact,
              onTap: () => onSelectTab(UsersTab.blocked),
            ),
        ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppTheme.surfaceAltColor(context),
          borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
          border: Border.all(color: border),
        ),
        child: LayoutBuilder(
          builder: (ctx, constraints) {
            final fitsEqualWidth = tabsCount <= 2 ||
                (tabsCount == 3 && constraints.maxWidth >= 310) ||
                (tabsCount == 4 && constraints.maxWidth >= 460);
            final visibleTabs = buildTabs(
              compact: fitsEqualWidth && tabsCount >= 3,
            );
            if (fitsEqualWidth) {
              return Row(
                key: const Key('manage_users_tabs_equal'),
                children: [
                  for (var i = 0; i < visibleTabs.length; i++) ...[
                    if (i > 0) const SizedBox(width: 4),
                    Expanded(child: visibleTabs[i]),
                  ],
                ],
              );
            }
            return SingleChildScrollView(
              key: const Key('manage_users_tabs_scroll'),
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < visibleTabs.length; i++) ...[
                    if (i > 0) const SizedBox(width: 4),
                    visibleTabs[i],
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  final String label;
  final bool selected;
  final Color accentColor;
  final bool compact;
  final VoidCallback onTap;

  const _TabPill({
    super.key,
    required this.label,
    required this.selected,
    required this.accentColor,
    this.compact = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = AppTheme.mutedText(context);

    return Material(
      color: selected
          ? (isDark ? AppTheme.darkSurface : Colors.white)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(AppTheme.radiusSmall - 3),
      elevation: selected ? 0.5 : 0,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall - 3),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 6 : 12,
            vertical: 9,
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected ? accentColor : muted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
