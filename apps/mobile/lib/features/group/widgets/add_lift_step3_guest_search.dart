import 'package:flutter/material.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../controllers/add_lift_state.dart';

/// PAGE 2: Full-height Guest Search (`forceMaxHeight: true`) so mobile keyboard never covers results
WoltModalSheetPage buildAddLiftStep3GuestSearchPage({
  required BuildContext modalContext,
  required AddLiftState state,
  required ValueNotifier<int> pageIndexNotifier,
  required AppLocalizations l10n,
}) {
  return WoltModalSheetPage(
    isTopBarLayerAlwaysVisible: true,
    forceMaxHeight: true,
    leadingNavBarWidget: IconButton(
      key: const Key('guest_search_back_btn'),
      padding: const EdgeInsets.all(14),
      icon: const Icon(Icons.arrow_back_rounded),
      onPressed: () {
        FocusScope.of(modalContext).unfocus();
        pageIndexNotifier.value = 1;
      },
    ),
    topBarTitle: ListenableBuilder(
      listenable: state,
      builder: (ctx, _) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            l10n.guestStudentTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          Text(
            l10n.guestSelectedCount(state.guestPersonIds.length),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: AppTheme.sprucePrimary,
            ),
          ),
        ],
      ),
    ),
    trailingNavBarWidget: Padding(
      padding: const EdgeInsets.only(right: 10),
      child: FilledButton(
        key: const Key('guest_search_done_btn'),
        onPressed: () {
          FocusScope.of(modalContext).unfocus();
          pageIndexNotifier.value = 1;
        },
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 38),
          padding: const EdgeInsets.symmetric(horizontal: 14),
        ),
        child: Text(l10n.done),
      ),
    ),
    child: ListenableBuilder(
      listenable: state,
      builder: (ctx, _) {
        final theme = Theme.of(ctx);
        final groupStudentIds = state.groupStudents.map((e) => e.id).toSet();
        final query = state.guestSearch.trim().toLowerCase();
        final candidates = state.bundle.participants.where((p) {
          if (p.isInstructor || groupStudentIds.contains(p.id)) return false;
          if (query.isEmpty) return true;
          return '${p.fullName} ${p.currentGroupName ?? ''}'
              .toLowerCase()
              .contains(query);
        }).toList();

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                key: const Key('guest_search_input'),
                controller: state.guestSearchCtrl,
                autofocus: true,
                onChanged: state.setGuestSearch,
                decoration: InputDecoration(
                  hintText: l10n.searchParticipant,
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: state.guestSearch.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            state.guestSearchCtrl.clear();
                            state.setGuestSearch('');
                          },
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 10),
              if (candidates.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Text(
                    l10n.noOtherGroupParticipants,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                )
              else
                ...candidates.map((p) {
                  final sel = state.guestPersonIds.contains(p.id);
                  return CheckboxListTile(
                    key: Key('guest_option_${p.id}'),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    value: sel,
                    activeColor: AppTheme.sprucePrimary,
                    title: Text(
                      p.fullName,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: sel ? FontWeight.w700 : FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      p.currentGroupName != null
                          ? '${l10n.groupLabel}: ${p.currentGroupName}'
                          : l10n.unassigned,
                    ),
                    onChanged: (v) => state.toggleGuest(p.id, v == true),
                  );
                }),
            ],
          ),
        );
      },
    ),
  );
}
