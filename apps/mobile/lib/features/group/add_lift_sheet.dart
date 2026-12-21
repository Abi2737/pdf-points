import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

import '../../core/constants/poiana_constants.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/lift_preferences_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_modal.dart';
import '../../domain/logic/camp_logic.dart';
import '../../domain/models/camp_models.dart';
import '../../domain/models/lift_models.dart';
import '../../domain/repositories/camp_repository.dart';

const _kLiftCategories = [
  LiftType.cableCar,
  LiftType.gondola,
  LiftType.chairlift,
  LiftType.skilift,
];

class _AddLiftState extends ChangeNotifier {
  final CampBundle bundle;
  final String day;
  final Participant instructor;
  final List<Participant> groupStudents;
  final List<CardBalanceInfo> instructorCardBalances;

  late List<LiftDefinition> lifts;
  late List<Participant> groupMembers;

  LiftPricingMode mode = LiftPricingMode.points;
  LiftType selectedCategory = LiftType.gondola;
  LiftDefinition? selectedLift;

  /// Optional per-lift point overrides adjusted by the instructor in this session
  /// (and optionally persisted to camp liftOverrides for the day/season).
  final Map<String, int> sessionPointOverrides = {};

  late Set<String> selectedPersonIds;
  final Set<String> guestPersonIds = {};
  String guestSearch = '';
  String? cardOverrideId;
  bool saving = false;

  final TextEditingController locationCtrl = TextEditingController(text: 'Sinaia');
  final TextEditingController customLiftCtrl = TextEditingController(text: 'Telegondola');
  final TextEditingController costRonCtrl = TextEditingController(text: '85');
  final TextEditingController guestSearchCtrl = TextEditingController();
  bool paidDirectly = false;

  _AddLiftState({
    required this.bundle,
    required this.day,
    required this.instructor,
    required this.groupStudents,
    required this.instructorCardBalances,
    required SavedLiftPrefs saved,
  }) {
    lifts = List<LiftDefinition>.from(bundle.camp.lifts);
    groupMembers = [instructor, ...groupStudents];
    selectedPersonIds = groupMembers.map((p) => p.id).toSet();

    // Restore saved preferences synchronously before WoltModalSheet opens
    if (bundle.camp.isSkiTouring) {
      mode = saved.pricingMode;
    }
    if (saved.tourLocation != null && saved.tourLocation!.isNotEmpty) {
      locationCtrl.text = saved.tourLocation!;
    }
    if (saved.tourLiftName != null && saved.tourLiftName!.isNotEmpty) {
      customLiftCtrl.text = saved.tourLiftName!;
    }
    if (saved.tourCostRon != null && saved.tourCostRon!.isNotEmpty) {
      costRonCtrl.text = saved.tourCostRon!;
    }
    paidDirectly = saved.tourPaidDirectly;

    LiftDefinition? initialLift;
    if (saved.lastLiftId != null) {
      for (final l in lifts) {
        if (l.id == saved.lastLiftId) {
          initialLift = l;
          break;
        }
      }
    }
    initialLift ??= lifts.firstWhere(
      (l) => l.id == 'postavaru-express-c',
      orElse: () => lifts.first,
    );
    selectedLift = initialLift;
    selectedCategory = _kLiftCategories.contains(initialLift.type)
        ? initialLift.type
        : LiftType.gondola;

    if (saved.unselectedPersonIds.isNotEmpty) {
      selectedPersonIds = groupMembers
          .map((p) => p.id)
          .where((id) => !saved.unselectedPersonIds.contains(id))
          .toSet();
    }
  }

  List<LiftDefinition> liftsForCategory(LiftType cat) {
    return lifts.where((l) => l.type == cat && l.active).toList();
  }

  int get maxLiftsPerCategory {
    int maxCount = 1;
    for (final cat in _kLiftCategories) {
      final c = liftsForCategory(cat).length;
      if (c > maxCount) maxCount = c;
    }
    return maxCount;
  }

  int effectivePoints(LiftDefinition lift) {
    return sessionPointOverrides[lift.id] ?? lift.defaultPoints;
  }

  int get totalSelectedCount => selectedPersonIds.length + guestPersonIds.length;

  void selectCategory(LiftType cat) {
    selectedCategory = cat;
    final inCat = liftsForCategory(cat);
    if (inCat.isNotEmpty && (selectedLift == null || selectedLift!.type != cat)) {
      selectedLift = inCat.first;
    }
    notifyListeners();
    persist();
  }

  void selectLift(LiftDefinition lift) {
    selectedLift = lift;
    if (_kLiftCategories.contains(lift.type)) {
      selectedCategory = lift.type;
    }
    notifyListeners();
    persist();
  }

  void setMode(LiftPricingMode nextMode) {
    mode = nextMode;
    notifyListeners();
    persist();
  }

  void setPaidDirectly(bool value) {
    paidDirectly = value;
    notifyListeners();
    persist();
  }

  void setLiftPointsOverride(String liftId, int newPoints, {bool updateDefault = false}) {
    sessionPointOverrides[liftId] = newPoints;
    if (updateDefault) {
      final todayIso = DateTime.now().toUtc().toIso8601String().substring(0, 10);
      lifts = lifts
          .map((l) => l.id == liftId
              ? l.copyWith(defaultPoints: newPoints, verifiedDay: todayIso)
              : l)
          .toList();
      if (selectedLift?.id == liftId) {
        selectedLift =
            selectedLift!.copyWith(defaultPoints: newPoints, verifiedDay: todayIso);
      }
    }
    notifyListeners();
  }

  void togglePerson(String id, bool checked) {
    if (checked) {
      selectedPersonIds.add(id);
    } else {
      selectedPersonIds.remove(id);
    }
    notifyListeners();
    persist();
  }

  void toggleSelectAllGroup() {
    if (selectedPersonIds.length == groupMembers.length) {
      selectedPersonIds.clear();
    } else {
      selectedPersonIds = groupMembers.map((p) => p.id).toSet();
    }
    notifyListeners();
    persist();
  }

  void toggleGuest(String id, bool checked) {
    if (checked) {
      guestPersonIds.add(id);
    } else {
      guestPersonIds.remove(id);
    }
    notifyListeners();
  }

  void setGuestSearch(String q) {
    guestSearch = q;
    notifyListeners();
  }

  void setCardOverride(String? cardId) {
    cardOverrideId = cardId;
    notifyListeners();
  }

  void setSaving(bool val) {
    saving = val;
    notifyListeners();
  }

  Future<void> persist() async {
    final allMemberIds = groupMembers.map((p) => p.id).toSet();
    final unselected = allMemberIds.difference(selectedPersonIds);
    await LiftPreferencesService.save(
      bundle.camp.id,
      SavedLiftPrefs(
        lastLiftId: selectedLift?.id,
        pricingMode: mode,
        tourLocation: locationCtrl.text.trim(),
        tourLiftName: customLiftCtrl.text.trim(),
        tourCostRon: costRonCtrl.text.trim(),
        tourPaidDirectly: paidDirectly,
        unselectedPersonIds: unselected,
      ),
    );
  }

  String summaryLabel(AppStrings s) {
    if (mode == LiftPricingMode.directRon) {
      final loc = locationCtrl.text.trim();
      final name = customLiftCtrl.text.trim();
      final cost = costRonCtrl.text.trim();
      return '${loc.isNotEmpty ? '$loc · ' : ''}$name · $cost RON';
    }
    final lift = selectedLift;
    if (lift == null) return '';
    return '${lift.name} · ${effectivePoints(lift)} ${s.ptsUnit}';
  }

  @override
  void dispose() {
    locationCtrl.dispose();
    customLiftCtrl.dispose();
    costRonCtrl.dispose();
    guestSearchCtrl.dispose();
    super.dispose();
  }
}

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

  static Future<int?> show({
    required BuildContext context,
    required WidgetRef ref,
    required CampBundle bundle,
    required String day,
    required Participant instructor,
    required List<Participant> groupStudents,
    required List<CardBalanceInfo> instructorCardBalances,
  }) async {
    final saved = await LiftPreferencesService.load(bundle.camp.id);
    if (!context.mounted) return null;

    final state = _AddLiftState(
      bundle: bundle,
      day: day,
      instructor: instructor,
      groupStudents: groupStudents,
      instructorCardBalances: instructorCardBalances,
      saved: saved,
    );
    final pageIndexNotifier = ValueNotifier<int>(0);

    return WoltModalSheet.show<int>(
      context: context,
      useRootNavigator: true,
      pageIndexNotifier: pageIndexNotifier,
      modalTypeBuilder: appModalTypeBuilder,
      onModalDismissedWithBarrierTap: () {
        Navigator.of(context, rootNavigator: true).pop();
      },
      pageListBuilder: (modalContext) {
        final s = ref.read(stringsProvider);
        return [
          _buildStep1SelectLiftPage(modalContext, ref, state, pageIndexNotifier, s),
          _buildStep2ParticipantsPage(modalContext, ref, state, pageIndexNotifier, s),
          _buildStep3GuestSearchPage(modalContext, ref, state, pageIndexNotifier, s),
        ];
      },
    );
  }

  static String _catLabel(LiftType type, AppStrings s) {
    switch (type) {
      case LiftType.cableCar:
        return s.liftCatCableCar;
      case LiftType.gondola:
        return s.liftCatGondola;
      case LiftType.chairlift:
        return s.liftCatChairlift;
      case LiftType.skilift:
        return s.liftCatSkilift;
      case LiftType.other:
        return s.liftCatGondola;
    }
  }

  static Future<void> _showEditPointsDialog(
    BuildContext context,
    WidgetRef ref,
    _AddLiftState state,
    LiftDefinition lift,
    AppStrings s,
  ) async {
    int pts = state.effectivePoints(lift);
    bool saveAsCampDefault = true;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dCtx) => StatefulBuilder(
        builder: (dCtx, setDialogState) {
          return AlertDialog(
            title: Text(
              s.isRo ? 'Modifică punctele · ${lift.name}' : 'Edit points · ${lift.name}',
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  s.isRo
                      ? 'Util când tariful în puncte se schimbă în timpul sezonului sau în funcție de zi/condiții.'
                      : 'Use when lift point tariffs change mid-season by weekday or conditions.',
                  style: Theme.of(dCtx).textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton.filledTonal(
                      key: const Key('edit_pts_minus'),
                      onPressed: pts > 1
                          ? () => setDialogState(() => pts--)
                          : null,
                      icon: const Icon(Icons.remove_rounded),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                      child: Text(
                        '$pts ${s.ptsUnit}',
                        key: const Key('edit_pts_value'),
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton.filledTonal(
                      key: const Key('edit_pts_plus'),
                      onPressed: pts < 30
                          ? () => setDialogState(() => pts++)
                          : null,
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
                    s.isRo
                        ? 'Actualizează global pentru toate taberele din Poiana Brașov și confirmă pt azi'
                        : 'Update globally for all Poiana Brașov camps & verify for today',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dCtx).pop(false),
                child: Text(s.cancel),
              ),
              FilledButton(
                key: const Key('confirm_edit_pts_btn'),
                onPressed: () => Navigator.of(dCtx).pop(true),
                child: Text(
                  s.isRo ? 'Confirmă $pts ${s.ptsUnit}' : 'Confirm $pts ${s.ptsUnit}',
                ),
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
        await ref.read(campRepositoryProvider).updateLiftDefaultPoints(
              campId: state.bundle.camp.id,
              liftId: lift.id,
              newPoints: pts,
              actorUid: user.uid,
              actorName: user.fullName,
            );
      }
    }
  }

  static Future<void> _saveLifts(
    BuildContext modalContext,
    WidgetRef ref,
    _AddLiftState state,
    AppStrings s,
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
      final cost =
          double.tryParse(state.costRonCtrl.text.trim().replaceAll(',', '.')) ?? 0;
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
          title: Text(s.duplicateWarningTitle),
          content: Text(dupNames.join(', ')),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(s.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(s.saveAnyway),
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

      await ref.read(campRepositoryProvider).addLiftEvents(
            campId: state.bundle.camp.id,
            events: events,
            actorName: user.fullName,
          );

      if (modalContext.mounted) {
        Navigator.of(modalContext).pop(events.length);
      }
    } finally {
      state.setSaving(false);
    }
  }

  /// PAGE 0: Compact Thumb-First Select Lift (Variant B — radio list on top, 4 colorful tabs at bottom)
  static WoltModalSheetPage _buildStep1SelectLiftPage(
    BuildContext modalContext,
    WidgetRef ref,
    _AddLiftState state,
    ValueNotifier<int> pageIndexNotifier,
    AppStrings s,
  ) {
    return WoltModalSheetPage(
      isTopBarLayerAlwaysVisible: true,
      hasSabGradient: true,
      topBarTitle: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            s.selectLift,
            style: Theme.of(modalContext).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          Text(
            '${s.isRo ? 'Pasul 1 din 2' : 'Step 1 of 2'} · ${state.day}',
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: AppTheme.sprucePrimary,
            ),
          ),
        ],
      ),
      trailingNavBarWidget: IconButton(
        padding: const EdgeInsets.all(14),
        icon: const Icon(Icons.close),
        onPressed: () => Navigator.of(modalContext).pop(),
      ),
      stickyActionBar: ListenableBuilder(
        listenable: state,
        builder: (ctx, _) {
          final accent = state.mode == LiftPricingMode.points
              ? AppTheme.colorForLiftType(state.selectedCategory)
              : AppTheme.emerald;
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: FilledButton.icon(
              key: const Key('add_lift_next_btn'),
              style: FilledButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 54),
              ),
              onPressed: () {
                if (state.mode == LiftPricingMode.directRon) {
                  final lname = state.customLiftCtrl.text.trim();
                  final cost = double.tryParse(
                          state.costRonCtrl.text.trim().replaceAll(',', '.')) ??
                      0;
                  if (lname.isEmpty || cost <= 0) {
                    ScaffoldMessenger.of(modalContext).showSnackBar(
                      SnackBar(
                        behavior: SnackBarBehavior.floating,
                        content: Text(
                          s.isRo
                              ? 'Completează mijlocul de urcare și costul în RON.'
                              : 'Please enter lift name and RON cost.',
                        ),
                      ),
                    );
                    return;
                  }
                }
                state.persist();
                pageIndexNotifier.value = 1;
              },
              icon: const Icon(Icons.arrow_forward_rounded),
              iconAlignment: IconAlignment.end,
              label: Text(s.next),
            ),
          );
        },
      ),
      child: ListenableBuilder(
        listenable: state,
        builder: (ctx, _) {
          final theme = Theme.of(ctx);
          final camp = state.bundle.camp;
          final cat = state.selectedCategory;
          final liftsInCat = state.liftsForCategory(cat);

          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 86),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (camp.isSkiTouring) ...[
                  SegmentedButton<LiftPricingMode>(
                    segments: [
                      ButtonSegment(
                        value: LiftPricingMode.points,
                        label: Text(s.pointsPoiana),
                        icon: const Icon(Icons.confirmation_number_outlined),
                      ),
                      ButtonSegment(
                        value: LiftPricingMode.directRon,
                        label: Text(s.otherResortRon),
                        icon: const Icon(Icons.payments_outlined),
                      ),
                    ],
                    selected: {state.mode},
                    onSelectionChanged: (set) => state.setMode(set.first),
                    showSelectedIcon: false,
                  ),
                  const SizedBox(height: 12),
                ],
                if (state.mode == LiftPricingMode.points)
                  Material(
                    color: AppTheme.spruceSeed.withValues(alpha: 0.05),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(
                        color: AppTheme.spruceSeed.withValues(alpha: 0.28),
                        width: 1.2,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // 1. Fixed-height lift list matching the tallest category (zero jump when switching tabs!)
                        SizedBox(
                          height: (state.maxLiftsPerCategory * 58.0).clamp(174.0, 348.0),
                          child: ListView.separated(
                            padding: EdgeInsets.zero,
                            itemCount: liftsInCat.length,
                            separatorBuilder: (_, __) => Divider(
                              height: 1,
                              color: AppTheme.spruceSeed.withValues(alpha: 0.14),
                            ),
                            itemBuilder: (_, idx) {
                              final lift = liftsInCat[idx];
                              final isSelected = state.selectedLift?.id == lift.id;
                              final pts = state.effectivePoints(lift);
                              final todayIso = DateTime.now()
                                  .toUtc()
                                  .toIso8601String()
                                  .substring(0, 10);
                              final verifiedToday = lift.verifiedDay == todayIso;
                              return ListTile(
                                key: Key('lift_option_${lift.id}'),
                                dense: !verifiedToday,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 1,
                                ),
                                selected: isSelected,
                                selectedTileColor:
                                    AppTheme.sprucePrimary.withValues(alpha: 0.14),
                                leading: Icon(
                                  isSelected
                                      ? Icons.radio_button_checked_rounded
                                      : Icons.radio_button_off_rounded,
                                  color: isSelected
                                      ? AppTheme.sprucePrimary
                                      : theme.colorScheme.outline,
                                ),
                                title: Text(
                                  lift.name,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: isSelected
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                  ),
                                ),
                                subtitle: !verifiedToday
                                    ? Text(
                                        s.isRo
                                            ? 'Neverificat azi · apasă pe puncte pt confirmare'
                                            : 'Unverified today · tap points to confirm',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: AppTheme.amber.withValues(alpha: 0.9),
                                        ),
                                      )
                                    : null,
                                trailing: InkWell(
                                  key: Key('edit_lift_pts_${lift.id}'),
                                  borderRadius: BorderRadius.circular(10),
                                  onTap: () {
                                    state.selectLift(lift);
                                    _showEditPointsDialog(
                                      modalContext,
                                      ref,
                                      state,
                                      lift,
                                      s,
                                    );
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? AppTheme.sprucePrimary
                                          : AppTheme.sprucePrimary
                                              .withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          '$pts ${s.ptsUnit}',
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w800,
                                            color: isSelected
                                                ? Colors.white
                                                : AppTheme.sprucePrimary,
                                          ),
                                        ),
                                        if (isSelected) ...[
                                          const SizedBox(width: 5),
                                          const Icon(
                                            Icons.edit_rounded,
                                            size: 13,
                                            color: Colors.white,
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                                onTap: () => state.selectLift(lift),
                              );
                            },
                          ),
                        ),
                        // 2. Thumb-First 4 Lift Category Tabs AT THE BOTTOM (original spruce green!)
                        Container(
                          decoration: BoxDecoration(
                            color: AppTheme.spruceSeed.withValues(alpha: 0.14),
                            border: const Border(
                              top: BorderSide(color: AppTheme.sprucePrimary, width: 2),
                            ),
                          ),
                          child: Row(
                            children: _kLiftCategories.map((c) {
                              final active = c == cat;
                              final iconPath = kLiftIcons[c]!;
                              return Expanded(
                                child: Material(
                                  color: active
                                      ? AppTheme.sprucePrimary
                                      : Colors.transparent,
                                  child: InkWell(
                                    key: Key('lift_cat_tab_${c.name}'),
                                    onTap: () => state.selectCategory(c),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 10,
                                        horizontal: 4,
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Image.asset(
                                            iconPath,
                                            height: 28,
                                            color: active
                                                ? Colors.white
                                                : AppTheme.sprucePrimary,
                                            errorBuilder: (_, __, ___) => Icon(
                                              Icons.tram_rounded,
                                              size: 24,
                                              color: active
                                                  ? Colors.white
                                                  : AppTheme.sprucePrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            _catLabel(c, s),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                              color: active
                                                  ? Colors.white
                                                  : AppTheme.sprucePrimary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: state.locationCtrl,
                        decoration: InputDecoration(labelText: s.locationLabel),
                        onChanged: (_) => state.persist(),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: TextField(
                              controller: state.customLiftCtrl,
                              decoration: InputDecoration(labelText: s.liftNameLabel),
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
                              decoration: InputDecoration(labelText: s.costRonLabel),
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
                          s.paidDirectlyLabel,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        controlAffinity: ListTileControlAffinity.leading,
                      ),
                    ],
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// PAGE 1: Select Participants (dynamic WoltModalSheet height morph!)
  static WoltModalSheetPage _buildStep2ParticipantsPage(
    BuildContext modalContext,
    WidgetRef ref,
    _AddLiftState state,
    ValueNotifier<int> pageIndexNotifier,
    AppStrings s,
  ) {
    return WoltModalSheetPage(
      isTopBarLayerAlwaysVisible: true,
      hasSabGradient: true,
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
                s.selectParticipants,
                style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              Text(
                state.summaryLabel(s),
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
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: FilledButton.icon(
              key: const Key('save_lift_btn'),
              style: FilledButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 54),
              ),
              onPressed: (state.saving || count == 0)
                  ? null
                  : () => _saveLifts(modalContext, ref, state, s),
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
              label: Text('${s.saveLift} ($count)'),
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
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${s.isRo ? 'Grupa mea' : 'My group'} (${state.selectedPersonIds.length}/${state.groupMembers.length})',
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: state.toggleSelectAllGroup,
                      child: Text(
                        allGroupSelected
                            ? (s.isRo ? 'Debifează toți' : 'Clear all')
                            : (s.isRo ? 'Selectează toți' : 'Select all'),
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
                        ? s.addGuestTitle
                        : '${s.addGuestTitle} (${state.guestPersonIds.length})',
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
                        selectedColor: AppTheme.sprucePrimary.withValues(alpha: 0.16),
                        onDeleted: () => state.toggleGuest(g.id, false),
                      );
                    }).toList(),
                  ),
                ],
                if (state.mode == LiftPricingMode.points &&
                    state.bundle.cards.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String?>(
                    isExpanded: true,
                    initialValue: state.cardOverrideId,
                    decoration: InputDecoration(labelText: s.cardOverride),
                    items: [
                      DropdownMenuItem<String?>(
                        value: null,
                        child: Text(s.cardAuto, overflow: TextOverflow.ellipsis),
                      ),
                      ...state.bundle.cards.map((c) {
                        final t = c.cardType == PricingCategory.child ? 'C' : 'A';
                        final owner = c.assignedInstructorName != null
                            ? ' (${c.assignedInstructorName})'
                            : '';
                        return DropdownMenuItem<String?>(
                          value: c.id,
                          child: Text(
                            '[$t] ${c.serialNumber}$owner',
                            overflow: TextOverflow.ellipsis,
                          ),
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

  /// PAGE 2: Full-height Guest Search (`forceMaxHeight: true`) so mobile keyboard never covers results
  static WoltModalSheetPage _buildStep3GuestSearchPage(
    BuildContext modalContext,
    WidgetRef ref,
    _AddLiftState state,
    ValueNotifier<int> pageIndexNotifier,
    AppStrings s,
  ) {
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
              s.isRo ? 'Altă grupă' : 'Guest Student',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            Text(
              s.isRo
                  ? '${state.guestPersonIds.length} selectați (one-off)'
                  : '${state.guestPersonIds.length} selected (one-off)',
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
          child: Text(s.isRo ? 'Gata' : 'Done'),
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
                    hintText: s.searchParticipant,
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
                      s.isRo
                          ? 'Nu s-a găsit niciun participant din altă grupă.'
                          : 'No matching participants from other groups.',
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
                            ? '${s.isRo ? 'Grupa' : 'Group'}: ${p.currentGroupName}'
                            : (s.isRo ? 'Nealocat' : 'Unassigned'),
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
}
