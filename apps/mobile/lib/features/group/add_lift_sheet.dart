import 'package:flutter/material.dart';
import 'package:flutter_core_ui/flutter_core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

import '../../core/providers/app_providers.dart';
import '../../core/services/lift_preferences_service.dart';
import '../../core/ui/app_modal.dart';
import '../../domain/logic/camp_logic.dart';
import '../../domain/models/camp_models.dart';
import '../../domain/models/lift_models.dart';
import '../../domain/repositories/camp_repository.dart';
import '../../l10n/generated/app_localizations.dart';
import 'controllers/add_lift_state.dart';
import 'widgets/add_lift_step1_select_lift.dart';
import 'widgets/add_lift_step2_participants.dart';
import 'widgets/add_lift_step3_guest_search.dart';

/// WoltModalSheet-based Add Lift wizard:
/// - Page 0 (Select Lift — Variant B Thumb-First): compact natural height, radio list on top
///   with inline point editing (for weekday/weather tariff changes), and colorful category tabs
///   right above the sticky "Continuă →" button.
/// - Page 1 (Select Participants): dynamically morphs to fit the group, with checkboxes,
///   Guest picker link, and optional card override.
/// - Page 2 (Guest Search): full-height search view (`forceMaxHeight: true`) so results stay
///   completely visible above the mobile keyboard.
class AddLiftModal {
  static const _uuid = Uuid();

  static Future<List<LiftEvent>?> show({
    required BuildContext context,
    required WidgetRef ref,
    required CampBundle bundle,
    required String day,
    required Participant instructor,
    required List<Participant> groupStudents,
    required List<CardBalanceInfo> instructorCardBalances,
  }) async {
    AppSnackBar.instance.clear();
    final saved = await LiftPreferencesService.load(bundle.camp.id);
    if (!context.mounted) return null;

    final state = AddLiftState(
      bundle: bundle,
      day: day,
      instructor: instructor,
      groupStudents: groupStudents,
      instructorCardBalances: instructorCardBalances,
      saved: saved,
    );
    final pageIndexNotifier = ValueNotifier<int>(0);

    return WoltModalSheet.show<List<LiftEvent>>(
      context: context,
      useRootNavigator: true,
      pageIndexNotifier: pageIndexNotifier,
      modalTypeBuilder: appModalTypeBuilder,
      onModalDismissedWithBarrierTap: () {
        Navigator.of(context, rootNavigator: true).pop();
      },
      pageListBuilder: (modalContext) {
        final l10n = ref.read(l10nProvider);
        return [
          buildAddLiftStep1SelectLiftPage(
            modalContext: modalContext,
            ref: ref,
            state: state,
            pageIndexNotifier: pageIndexNotifier,
            l10n: l10n,
          ),
          buildAddLiftStep2ParticipantsPage(
            modalContext: modalContext,
            state: state,
            pageIndexNotifier: pageIndexNotifier,
            l10n: l10n,
            onSave: () => _saveLifts(modalContext, ref, state, l10n),
          ),
          buildAddLiftStep3GuestSearchPage(
            modalContext: modalContext,
            state: state,
            pageIndexNotifier: pageIndexNotifier,
            l10n: l10n,
          ),
        ];
      },
    );
  }

  static Future<void> _saveLifts(
    BuildContext modalContext,
    WidgetRef ref,
    AddLiftState state,
    AppLocalizations l10n,
  ) async {
    final user = ref.read(currentUserProvider).valueOrNull;
    if (user == null) return;

    final allSelectedIds =
        {...state.selectedPersonIds, ...state.guestPersonIds}.toList();
    if (allSelectedIds.isEmpty) return;

    String liftId;
    String liftName;
    LiftType liftType;
    String locationName;
    int points = 0;
    double directCostRon = 0;

    if (state.mode == LiftPricingMode.points) {
      final lift = state.selectedLift;
      if (lift == null) return;
      liftId = lift.id;
      liftName = lift.name;
      liftType = lift.type;
      locationName = lift.locationName;
      points = state.effectivePoints(lift);
    } else {
      final loc = state.locationCtrl.text.trim();
      final lname = state.customLiftCtrl.text.trim();
      final cost = double.tryParse(
              state.costRonCtrl.text.trim().replaceAll(',', '.')) ??
          0;
      liftId =
          'custom-${lname.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-')}';
      liftName = lname;
      liftType = LiftType.other;
      locationName = loc.isEmpty ? 'Ski de Tură' : loc;
      directCostRon = cost;
    }

    await state.persist();
    final now = DateTime.now().toUtc();

    final dupNames = CampLogic.findRecentDuplicateNames(
      existingEvents: state.bundle.liftEvents,
      allParticipants: state.bundle.participants,
      candidatePersonIds: allSelectedIds,
      liftName: liftName,
      now: now,
    );

    if (dupNames.isNotEmpty) {
      if (!modalContext.mounted) return;
      final proceed = await showDialog<bool>(
        context: modalContext,
        builder: (ctx) => AlertDialog(
          title: Text(l10n.duplicateWarningTitle),
          content: Text(dupNames.join(', ')),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(l10n.saveAnyway),
            ),
          ],
        ),
      );
      if (proceed != true) return;
    }

    state.setSaving(true);
    try {
      final peopleById = {for (final p in state.bundle.participants) p.id: p};
      final nowIso = now.toIso8601String();
      final events = <LiftEvent>[];

      for (final pid in allSelectedIds) {
        final person = peopleById[pid] ??
            (pid == state.instructor.id ? state.instructor : null);
        if (person == null) continue;
        final isGuest = state.guestPersonIds.contains(pid);

        String? cardId;
        PricingCategory? cardType;
        if (state.mode == LiftPricingMode.points) {
          final resolved = CampLogic.resolveCardForPerson(
            person: person,
            camp: state.bundle.camp,
            instructorCards: state.instructorCardBalances,
            allCampCards: state.bundle.cards,
            explicitCardOverrideId: state.cardOverrideId,
          );
          cardId = resolved.cardId;
          cardType = resolved.cardType;
        }

        events.add(LiftEvent(
          id: 'ev-${_uuid.v4().substring(0, 10)}',
          day: state.day,
          timestamp: nowIso,
          personId: person.id,
          personIsInstructor: person.isInstructor,
          personGroupIdAtTime: person.currentGroupId,
          recordedByUid: user.uid,
          isGuestLift: isGuest,
          pricingMode: state.mode,
          liftId: liftId,
          liftName: liftName,
          liftType: liftType,
          locationName: locationName,
          points: points,
          directCostRon: directCostRon,
          paidDirectlyByParticipant:
              state.mode == LiftPricingMode.directRon && state.paidDirectly,
          cardId: cardId,
          cardType: cardType,
          source: LiftEventSource.mobileInstructor,
          createdAt: nowIso,
        ));
      }

      await ref.read(groupLiftRepositoryProvider).addLiftEvents(
            campId: state.bundle.camp.id,
            events: events,
            actorName: user.fullName,
          );

      if (modalContext.mounted) {
        Navigator.of(modalContext).pop(events);
      }
    } finally {
      state.setSaving(false);
    }
  }
}
