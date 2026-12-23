import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/models/camp_models.dart';
import '../../../l10n/generated/app_localizations.dart';

class ManageUsersHeader extends StatelessWidget {
  final AppUser? actor;
  final AppLocalizations l10n;
  final bool loading;
  final TextEditingController searchController;
  final VoidCallback onBack;
  final VoidCallback onRefresh;
  final VoidCallback onSearchChanged;

  const ManageUsersHeader({
    super.key,
    required this.actor,
    required this.l10n,
    required this.loading,
    required this.searchController,
    required this.onBack,
    required this.onRefresh,
    required this.onSearchChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = AppTheme.accentPrimary(context);
    final muted = AppTheme.mutedText(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 12, 4),
          child: Row(
            children: [
              IconButton(
                key: const Key('manage_users_back_btn'),
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: onBack,
              ),
              const SizedBox(width: 2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.manageUsersPageTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    if (actor != null && !actor!.isAdmin)
                      Text(
                        l10n.manageUsersManagerSubtitle,
                        maxLines: 2,
                        style: TextStyle(fontSize: 11.5, color: muted),
                      ),
                  ],
                ),
              ),
              IconButton(
                tooltip: l10n.refresh,
                onPressed: loading ? null : onRefresh,
                icon: Icon(Icons.refresh_rounded, color: primary),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
          child: TextField(
            key: const Key('manage_users_search_input'),
            controller: searchController,
            onChanged: (_) => onSearchChanged(),
            decoration: InputDecoration(
              hintText: l10n.manageUsersSearchHint,
              prefixIcon: Icon(Icons.search_rounded, color: muted),
              isDense: true,
              suffixIcon: searchController.text.isNotEmpty
                  ? IconButton(
                      tooltip: l10n.clear,
                      icon: Icon(
                        Icons.cancel_rounded,
                        size: 19,
                        color: muted,
                      ),
                      onPressed: () {
                        searchController.clear();
                        onSearchChanged();
                      },
                    )
                  : null,
            ),
          ),
        ),
      ],
    );
  }
}
