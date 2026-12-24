import 'package:flutter/material.dart';

import '../../../core/services/lift_preferences_service.dart';
import '../../../domain/models/camp_models.dart';
import '../../../domain/models/lift_models.dart';
import '../../../domain/repositories/camp_repository.dart';
import '../../../l10n/generated/app_localizations.dart';

const kAddLiftCategories = [
  LiftType.cableCar,
  LiftType.gondola,
  LiftType.chairlift,
  LiftType.skilift,
];

String addLiftCategoryLabel(LiftType type, AppLocalizations l10n) {
  switch (type) {
    case LiftType.cableCar:
      return l10n.liftCatCableCar;
    case LiftType.gondola:
      return l10n.liftCatGondola;
    case LiftType.chairlift:
      return l10n.liftCatChairlift;
    case LiftType.skilift:
      return l10n.liftCatSkilift;
    case LiftType.other:
      return l10n.liftCatGondola;
  }
}

class AddLiftState extends ChangeNotifier {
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

  final TextEditingController locationCtrl =
      TextEditingController(text: 'Sinaia');
  final TextEditingController customLiftCtrl =
      TextEditingController(text: 'Telegondola');
  final TextEditingController costRonCtrl = TextEditingController(text: '85');
  final TextEditingController guestSearchCtrl = TextEditingController();
  bool paidDirectly = false;

  AddLiftState({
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
    selectedCategory = kAddLiftCategories.contains(initialLift.type)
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
    for (final cat in kAddLiftCategories) {
      final c = liftsForCategory(cat).length;
      if (c > maxCount) maxCount = c;
    }
    return maxCount;
  }

  int effectivePoints(LiftDefinition lift) {
    return sessionPointOverrides[lift.id] ?? lift.defaultPoints;
  }

  int get totalSelectedCount =>
      selectedPersonIds.length + guestPersonIds.length;

  void selectCategory(LiftType cat) {
    selectedCategory = cat;
    final inCat = liftsForCategory(cat);
    if (inCat.isNotEmpty &&
        (selectedLift == null || selectedLift!.type != cat)) {
      selectedLift = inCat.first;
    }
    notifyListeners();
    persist();
  }

  void selectLift(LiftDefinition lift) {
    selectedLift = lift;
    if (kAddLiftCategories.contains(lift.type)) {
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

  void setLiftPointsOverride(
    String liftId,
    int newPoints, {
    bool updateDefault = false,
    String? verifiedByName,
  }) {
    sessionPointOverrides[liftId] = newPoints;
    if (updateDefault) {
      final todayIso =
          DateTime.now().toUtc().toIso8601String().substring(0, 10);
      final cleanBy =
          verifiedByName?.trim().isNotEmpty == true ? verifiedByName!.trim() : null;
      lifts = lifts
          .map((l) => l.id == liftId
              ? l.copyWith(
                  defaultPoints: newPoints,
                  verifiedDay: todayIso,
                  verifiedByName: cleanBy ?? l.verifiedByName,
                )
              : l)
          .toList();
      if (selectedLift?.id == liftId) {
        selectedLift = selectedLift!.copyWith(
          defaultPoints: newPoints,
          verifiedDay: todayIso,
          verifiedByName: cleanBy ?? selectedLift!.verifiedByName,
        );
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

  String summaryLabel(AppLocalizations l10n) {
    if (mode == LiftPricingMode.directRon) {
      final loc = locationCtrl.text.trim();
      final name = customLiftCtrl.text.trim();
      final cost = costRonCtrl.text.trim();
      return '${loc.isNotEmpty ? '$loc · ' : ''}$name · $cost RON';
    }
    final lift = selectedLift;
    if (lift == null) return '';
    return '${lift.name} · ${effectivePoints(lift)} ${l10n.ptsUnit}';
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
