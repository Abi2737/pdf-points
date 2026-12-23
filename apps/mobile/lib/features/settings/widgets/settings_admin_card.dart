import 'package:flutter/material.dart';
import 'package:flutter_core_ui/flutter_core_ui.dart';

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
    final iconTheme = IconThemeData(color: primary);
    final sectionTitle = (user.isAdmin
            ? l10n.adminSectionTitle
            : l10n.managerSectionTitle)
        .toUpperCase();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsSectionHeader(title: sectionTitle),
        SettingsSectionGroup(
          borderRadius: AppTheme.radiusCard,
          items: [
            SettingsNavigationRow(
              key: const Key('admin_import_excel_btn'),
              title: l10n.importExcelTileTitle,
              icon: Icons.table_view_rounded,
              iconThemeData: iconTheme,
              onTap: onImportExcel,
            ),
            SettingsNavigationRow(
              key: const Key('admin_manage_users_btn'),
              title: user.isAdmin
                  ? l10n.adminUsersTileTitle
                  : l10n.managerUsersTileTitle,
              icon: Icons.manage_accounts_rounded,
              iconThemeData: iconTheme,
              onTap: onManageUsers,
            ),
          ],
        ),
      ],
    );
  }
}
