import 'package:flutter/material.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/ui/alpine_dropdown_field.dart';
import '../../../core/ui/app_modal.dart';
import '../../../domain/models/camp_models.dart';
import '../../../domain/models/lift_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../controllers/add_lift_state.dart';

/// PAGE 1: Select Participants (dynamic WoltModalSheet height morph!)
WoltModalSheetPage buildAddLiftStep2ParticipantsPage({
  required BuildContext modalContext,
  required AddLiftState state,
  required ValueNotifier<int> pageIndexNotifier,
  required AppLocalizations l10n,
  required VoidCallback onSave,
}) {
  return WoltModalSheetPage(
    isTopBarLayerAlwaysVisible: true,
    hasSabGradient: false,
    leadingNavBarWidget: IconButton(
      key: const Key('add_lift_back_btn'),
      padding: const EdgeInsets.all(14),
      icon: const Icon(Icons.arrow_back_rounded),
      onPressed: () => pageIndexNotifier.value = 0,
    ),
    topBarTitle: ListenableBuilder(
      listenable: state,
      builder: (ctx, _) {
        final accent = state.mode == LiftPricingMode.points
            ? AppTheme.colorForLiftType(state.selectedCategory)
            : AppTheme.emerald;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.selectParticipants,
              style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            Text(
              state.summaryLabel(l10n),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: accent,
              ),
            ),
          ],
        );
      },
    ),
    trailingNavBarWidget: IconButton(
      padding: const EdgeInsets.all(14),
      icon: const Icon(Icons.close),
      onPressed: () => Navigator.of(modalContext).pop(),
    ),
    stickyActionBar: ListenableBuilder(
      listenable: state,
      builder: (ctx, _) {
        final count = state.totalSelectedCount;
        final accent = state.mode == LiftPricingMode.points
            ? AppTheme.colorForLiftType(state.selectedCategory)
            : AppTheme.emerald;
        return AppModalFooterBar(
          child: FilledButton.icon(
            key: const Key('save_lift_btn'),
            style: FilledButton.styleFrom(
              backgroundColor: accent,
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 54),
            ),
            onPressed: (state.saving || count == 0) ? null : onSave,
            icon: state.saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.check_rounded),
            label: Text('${l10n.saveLift} ($count)'),
          ),
        );
      },
    ),
    child: ListenableBuilder(
      listenable: state,
      builder: (ctx, _) {
        final theme = Theme.of(ctx);
        final peopleById = {for (final p in state.bundle.participants) p.id: p};
        final selectedGuests = state.guestPersonIds
            .map((id) => peopleById[id])
            .whereType<Participant>()
            .toList();
        final allGroupSelected =
            state.selectedPersonIds.length == state.groupMembers.length;
        final accent = state.mode == LiftPricingMode.points
            ? AppTheme.colorForLiftType(state.selectedCategory)
            : AppTheme.emerald;

        return Padding(
          padding: const EdgeInsets.fromLTRB(
            16,
            8,
            16,
            AppModalFooterBar.contentBottomPadding,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${l10n.myGroupLabel} (${state.selectedPersonIds.length}/${state.groupMembers.length})',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: state.toggleSelectAllGroup,
                    child: Text(
                      allGroupSelected ? l10n.clearAll : l10n.selectAll,
                    ),
                  ),
                ],
              ),
              Material(
                color: accent.withValues(alpha: 0.05),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: accent.withValues(alpha: 0.22)),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: List.generate(state.groupMembers.length, (idx) {
                    final person = state.groupMembers[idx];
                    final isSelected =
                        state.selectedPersonIds.contains(person.id);
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (idx > 0)
                          Divider(
                            height: 1,
                            color: accent.withValues(alpha: 0.12),
                          ),
                        CheckboxListTile(
                          key: Key('person_checkbox_${person.id}'),
                          value: isSelected,
                          activeColor: accent,
                          title: Text(
                            person.isInstructor
                                ? '${person.fullName} (Instructor)'
                                : person.fullName,
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                          secondary: person.isInstructor
                              ? Icon(Icons.school_outlined, color: accent)
                              : null,
                          onChanged: (v) =>
                              state.togglePerson(person.id, v == true),
                        ),
                      ],
                    );
                  }),
                ),
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                key: const Key('open_guest_search_btn'),
                onPressed: () {
                  state.guestSearchCtrl.clear();
                  state.setGuestSearch('');
                  pageIndexNotifier.value = 2;
                },
                icon: const Icon(Icons.person_search_outlined),
                label: Text(
                  state.guestPersonIds.isEmpty
                      ? l10n.addGuestTitle
                      : '${l10n.addGuestTitle} (${state.guestPersonIds.length})',
                ),
              ),
              if (selectedGuests.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: selectedGuests.map((g) {
                    final grp = g.currentGroupName != null
                        ? ' · ${g.currentGroupName}'
                        : '';
                    return InputChip(
                      label: Text('${g.fullName}$grp'),
                      selected: true,
                      selectedColor:
                          AppTheme.sprucePrimary.withValues(alpha: 0.16),
                      onDeleted: () => state.toggleGuest(g.id, false),
                    );
                  }).toList(),
                ),
              ],
              if (state.mode == LiftPricingMode.points &&
                  state.bundle.cards.isNotEmpty) ...[
                const SizedBox(height: 14),
                AlpineDropdownField<String?>(
                  value: state.cardOverrideId,
                  labelText: l10n.cardOverride,
                  prefixIcon: Icons.credit_card_rounded,
                  items: [
                    AlpineDropdownItem<String?>(
                      value: null,
                      label: l10n.cardAuto,
                      icon: Icons.auto_awesome_rounded,
                    ),
                    ...state.bundle.cards.map((c) {
                      final t = c.cardType == PricingCategory.child ? 'C' : 'A';
                      final owner = c.assignedInstructorName != null
                          ? ' (${c.assignedInstructorName})'
                          : '';
                      return AlpineDropdownItem<String?>(
                        value: c.id,
                        label: '[$t] ${c.serialNumber}$owner',
                        icon: Icons.nfc_rounded,
                      );
                    }),
                  ],
                  onChanged: state.setCardOverride,
                ),
              ],
            ],
          ),
        );
      },
    ),
  );
}
