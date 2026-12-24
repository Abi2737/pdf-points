import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/models/camp_models.dart';
import '../../../domain/models/tracking_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'map_alert_helpers.dart';
import 'map_ui_primitives.dart';

/// Page 1 of the Alerts Composer sheet: participant picker (own group first) + optional note + Pin / WhatsApp.
class AlertsComposerDetailPage extends StatefulWidget {
  final AlertType alertType;
  final SkiGroup? myGroup;
  final List<Participant> myStudents;
  final List<Participant> otherStudents;
  final AppLocalizations l10n;
  final Future<void> Function({
    required Participant? participant,
    required String note,
    required bool alsoShareWhatsApp,
  }) onSubmit;

  const AlertsComposerDetailPage({
    super.key,
    required this.alertType,
    required this.myGroup,
    required this.myStudents,
    required this.otherStudents,
    required this.l10n,
    required this.onSubmit,
  });

  @override
  State<AlertsComposerDetailPage> createState() =>
      _AlertsComposerDetailPageState();
}

class _AlertsComposerDetailPageState extends State<AlertsComposerDetailPage> {
  Participant? _selectedParticipant;
  String _searchQuery = '';
  String _note = '';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = widget.l10n;
    final needsParticipant = widget.alertType == AlertType.lostParticipant ||
        widget.alertType == AlertType.emergency;
    final q = _searchQuery.trim().toLowerCase();
    final filteredMy = widget.myStudents
        .where((p) => q.isEmpty || p.fullName.toLowerCase().contains(q))
        .toList();
    final filteredOther = widget.otherStudents
        .where((p) =>
            q.isEmpty ||
            p.fullName.toLowerCase().contains(q) ||
            (p.currentGroupName?.toLowerCase().contains(q) ?? false))
        .toList();

    final canSubmit = !needsParticipant || _selectedParticipant != null;
    final accent = mapAlertColor(widget.alertType, context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (needsParticipant) ...[
            TextFormField(
              key: const Key('alert_participant_search'),
              initialValue: _searchQuery,
              onChanged: (v) => setState(() => _searchQuery = v),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search, size: 20),
                hintText: l10n.searchStudentGroupFirstHint,
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 260),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (filteredMy.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          l10n.myGroupNamedHeader(widget.myGroup?.name ?? ''),
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppTheme.accentPrimary(context),
                          ),
                        ),
                      ),
                      ...filteredMy.map((p) => AlertStudentOption(
                            key: Key('alert_student_${p.id}'),
                            participant: p,
                            selected: _selectedParticipant?.id == p.id,
                            accent: accent,
                            isOwnGroup: true,
                            onTap: () =>
                                setState(() => _selectedParticipant = p),
                          )),
                    ],
                    if (filteredOther.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.only(top: 10, bottom: 6),
                        child: Text(
                          l10n.otherCampParticipantsHeader,
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      ...filteredOther.map((p) => AlertStudentOption(
                            key: Key('alert_student_${p.id}'),
                            participant: p,
                            selected: _selectedParticipant?.id == p.id,
                            accent: accent,
                            isOwnGroup: false,
                            onTap: () =>
                                setState(() => _selectedParticipant = p),
                          )),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          TextFormField(
            key: const Key('alert_note_input'),
            initialValue: _note,
            maxLines: 2,
            onChanged: (v) => _note = v,
            decoration: InputDecoration(
              labelText: l10n.shortDetailsOptionalLabel,
              hintText: mapDefaultAlertMessage(
                widget.alertType,
                _selectedParticipant,
                l10n,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('submit_alert_pin_only_btn'),
                  onPressed: canSubmit
                      ? () => widget.onSubmit(
                            participant: _selectedParticipant,
                            note: _note,
                            alsoShareWhatsApp: false,
                          )
                      : null,
                  icon: const Icon(Icons.push_pin_outlined, size: 18),
                  label: Text(
                    l10n.pinOnlyBtn,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  key: const Key('submit_alert_whatsapp_btn'),
                  style: FilledButton.styleFrom(
                    backgroundColor: widget.alertType == AlertType.emergency
                        ? AppTheme.crimson
                        : AppTheme.accentPrimary(context),
                    foregroundColor: widget.alertType == AlertType.emergency
                        ? Colors.white
                        : AppTheme.onAccentPrimary(context),
                  ),
                  onPressed: canSubmit
                      ? () => widget.onSubmit(
                            participant: _selectedParticipant,
                            note: _note,
                            alsoShareWhatsApp: true,
                          )
                      : null,
                  icon: const Icon(Icons.share_rounded, size: 18),
                  label: Text(
                    l10n.pinAndWhatsAppBtn,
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
