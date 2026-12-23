import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../../domain/models/camp_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../controllers/add_lift_state.dart';

Future<void> showEditLiftPointsDialog(
  BuildContext context,
  WidgetRef ref,
  AddLiftState state,
  LiftDefinition lift,
  AppLocalizations l10n,
) async {
  int pts = state.effectivePoints(lift);
  bool saveAsCampDefault = true;

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dCtx) => StatefulBuilder(
      builder: (dCtx, setDialogState) {
        return AlertDialog(
          title: Text(l10n.editLiftPointsTitle(lift.name)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.editLiftPointsHelp,
                style: Theme.of(dCtx).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton.filledTonal(
                    key: const Key('edit_pts_minus'),
                    onPressed:
                        pts > 1 ? () => setDialogState(() => pts--) : null,
                    icon: const Icon(Icons.remove_rounded),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    child: Text(
                      '$pts ${l10n.ptsUnit}',
                      key: const Key('edit_pts_value'),
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton.filledTonal(
                    key: const Key('edit_pts_plus'),
                    onPressed:
                        pts < 30 ? () => setDialogState(() => pts++) : null,
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: saveAsCampDefault,
                onChanged: (v) =>
                    setDialogState(() => saveAsCampDefault = v ?? true),
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(
                  l10n.editLiftPointsGlobalToggle,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dCtx).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              key: const Key('confirm_edit_pts_btn'),
              onPressed: () => Navigator.of(dCtx).pop(true),
              child: Text(l10n.confirmPointsBtn(pts, l10n.ptsUnit)),
            ),
          ],
        );
      },
    ),
  );

  if (confirmed != true) return;
  state.setLiftPointsOverride(lift.id, pts, updateDefault: saveAsCampDefault);

  if (saveAsCampDefault) {
    final user = ref.read(currentUserProvider).valueOrNull;
    if (user != null) {
      await ref.read(groupLiftRepositoryProvider).updateLiftDefaultPoints(
            campId: state.bundle.camp.id,
            liftId: lift.id,
            newPoints: pts,
            actorUid: user.uid,
            actorName: user.fullName,
          );
    }
  }
}
