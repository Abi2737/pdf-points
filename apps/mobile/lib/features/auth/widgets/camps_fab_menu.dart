import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/generated/app_localizations.dart';

class CampsFabMenu extends StatelessWidget {
  final bool canCreate;
  final bool expanded;
  final double? bottomPadding;
  final AppLocalizations l10n;
  final VoidCallback onToggleExpanded;
  final VoidCallback onImportExcel;
  final VoidCallback onCreateManual;
  final VoidCallback onJoinWithCode;

  const CampsFabMenu({
    super.key,
    required this.canCreate,
    required this.expanded,
    this.bottomPadding,
    required this.l10n,
    required this.onToggleExpanded,
    required this.onImportExcel,
    required this.onCreateManual,
    required this.onJoinWithCode,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = AppTheme.accentPrimary(context);
    final onPrimary = AppTheme.onAccentPrimary(context);
    final fabShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppTheme.radiusFab),
    );

    return Padding(
      padding: EdgeInsets.only(
        bottom: bottomPadding ?? AppTheme.fabBottomPadding(context),
      ),
      child: canCreate
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (expanded) ...[
                  FloatingActionButton.extended(
                    key: const Key('fab_import_excel'),
                    heroTag: 'fab_import_excel',
                    backgroundColor: primary,
                    foregroundColor: onPrimary,
                    shape: fabShape,
                    onPressed: onImportExcel,
                    icon: const Icon(Icons.table_view_rounded),
                    label: Text(l10n.fabFromExcel),
                  ),
                  const SizedBox(height: 10),
                  FloatingActionButton.extended(
                    key: const Key('fab_create_manual'),
                    heroTag: 'fab_create_manual',
                    backgroundColor: primary,
                    foregroundColor: onPrimary,
                    shape: fabShape,
                    onPressed: onCreateManual,
                    icon: const Icon(Icons.edit_calendar_rounded),
                    label: Text(l10n.fabCreateManual),
                  ),
                  const SizedBox(height: 10),
                  FloatingActionButton.extended(
                    key: const Key('fab_join_with_code'),
                    heroTag: 'fab_join_with_code',
                    backgroundColor: AppTheme.surfaceColor(context),
                    foregroundColor: theme.colorScheme.onSurface,
                    shape: fabShape,
                    onPressed: onJoinWithCode,
                    icon: const Icon(Icons.qr_code_2_rounded),
                    label: Text(l10n.joinWithCode),
                  ),
                  const SizedBox(height: 12),
                ],
                FloatingActionButton(
                  key: const Key('add_camp_expand_fab'),
                  heroTag: 'add_camp_expand_fab',
                  backgroundColor: primary,
                  foregroundColor: onPrimary,
                  shape: fabShape,
                  onPressed: onToggleExpanded,
                  child: AnimatedRotation(
                    turns: expanded ? 0.125 : 0,
                    duration: const Duration(milliseconds: 180),
                    child: const Icon(Icons.add_rounded, size: 28),
                  ),
                ),
              ],
            )
          : FloatingActionButton.extended(
              key: const Key('fab_join_with_code'),
              backgroundColor: primary,
              foregroundColor: onPrimary,
              shape: fabShape,
              onPressed: onJoinWithCode,
              icon: const Icon(Icons.qr_code_2_rounded),
              label: Text(l10n.joinWithCode),
            ),
    );
  }
}
