import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../controllers/add_lift_state.dart';

/// Custom lift name + direct RON cost form used in Ski Touring camps
/// on Step 1 of [AddLiftModal].
class AddLiftDirectRonFields extends StatelessWidget {
  final AddLiftState state;
  final AppLocalizations l10n;

  const AddLiftDirectRonFields({
    super.key,
    required this.state,
    required this.l10n,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: state.locationCtrl,
          decoration: InputDecoration(labelText: l10n.locationLabel),
          onChanged: (_) => state.persist(),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              flex: 2,
              child: TextField(
                controller: state.customLiftCtrl,
                decoration: InputDecoration(labelText: l10n.liftNameLabel),
                onChanged: (_) => state.persist(),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: state.costRonCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(labelText: l10n.costRonLabel),
                onChanged: (_) => state.persist(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          value: state.paidDirectly,
          onChanged: (v) => state.setPaidDirectly(v ?? false),
          title: Text(
            l10n.paidDirectlyLabel,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          controlAffinity: ListTileControlAffinity.leading,
        ),
      ],
    );
  }
}
