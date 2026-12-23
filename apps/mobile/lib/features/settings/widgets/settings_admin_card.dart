import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/models/camp_models.dart';
import '../../../l10n/generated/app_localizations.dart';

class SettingsAdminCard extends StatelessWidget {
  final AppUser user;
  final AppLocalizations l10n;
  final VoidCallback onImportExcel;
  final VoidCallback onManageUsers;

  const SettingsAdminCard({
    super.key,
    required this.user,
    required this.l10n,
    required this.onImportExcel,
    required this.onManageUsers,
  });

  @override
  Widget build(BuildContext context) {
    final primary = AppTheme.accentPrimary(context);
    final muted = AppTheme.mutedText(context);
    final border = AppTheme.subtleBorder(context);

    return Container(
      decoration: AppTheme.cardDecoration(context),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Text(
                user.isAdmin
                    ? l10n.adminSectionTitle
                    : l10n.managerSectionTitle,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: primary,
                ),
              ),
            ),
            ListTile(
              key: const Key('admin_import_excel_btn'),
              leading: Icon(
                Icons.table_view_rounded,
                color: primary,
              ),
              title: Text(
                l10n.importExcelTileTitle,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              subtitle: Text(
                l10n.importExcelTileSubtitle,
                style: TextStyle(fontSize: 12, color: muted),
              ),
              trailing: Icon(Icons.chevron_right_rounded, color: muted),
              onTap: onImportExcel,
            ),
            Divider(height: 1, color: border),
            ListTile(
              key: const Key('admin_manage_users_btn'),
              leading: Icon(
                Icons.manage_accounts_rounded,
                color: primary,
              ),
              title: Text(
                user.isAdmin
                    ? l10n.adminUsersTileTitle
                    : l10n.managerUsersTileTitle,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              subtitle: Text(
                user.isAdmin
                    ? l10n.adminUsersTileSubtitle
                    : l10n.managerUsersTileSubtitle,
                style: TextStyle(fontSize: 12, color: muted),
              ),
              trailing: Icon(Icons.chevron_right_rounded, color: muted),
              onTap: onManageUsers,
            ),
          ],
        ),
      ),
    );
  }
}
