import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/poiana_constants.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/lift_preferences_service.dart';
import '../../core/theme/app_theme.dart';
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

/// Two-step Add Lift modal preserving the v1 instructor workflow:
/// Step 1: Select Lift grouped by lift type tabs (Cable Car / Gondola / Chairlift / Ski Lift)
///         + Ski Touring RON option when applicable.
/// Step 2: Select Participants (Instructor + group students as CheckboxListTile)
///         + optional one-off Guest Lift & card override.
/// Automatically remembers the instructor's last selected lift & participant checkboxes per camp.
class AddLiftSheet extends ConsumerStatefulWidget {
  final CampBundle bundle;
  final String day;
  final Participant instructor;
  final List<Participant> groupStudents;
  final List<CardBalanceInfo> instructorCardBalances;

  const AddLiftSheet({
    super.key,
    required this.bundle,
    required this.day,
    required this.instructor,
    required this.groupStudents,
    required this.instructorCardBalances,
  });

  @override
  ConsumerState<AddLiftSheet> createState() => _AddLiftSheetState();
}

class _AddLiftSheetState extends ConsumerState<AddLiftSheet>
    with SingleTickerProviderStateMixin {
  static const _uuid = Uuid();

  late TabController _tabController;
  int _step = 0; // 0 = Select Lift, 1 = Select Participants

  LiftPricingMode _mode = LiftPricingMode.points;
  LiftDefinition? _selectedLift;
  late List<Participant> _groupMembers; // [instructor, ...students]
  late Set<String> _selectedPersonIds;
  final Set<String> _guestPersonIds = {};
  bool _showGuestPicker = false;
  String _guestSearch = '';
  String? _cardOverrideId;
  bool _saving = false;
  bool _prefsLoaded = false;

  // Ski Touring (Direct RON) fields
  final _locationCtrl = TextEditingController(text: 'Sinaia');
  final _customLiftCtrl = TextEditingController(text: 'Telegondola');
  final _costRonCtrl = TextEditingController(text: '85');
  bool _paidDirectly = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _kLiftCategories.length, vsync: this);
    _tabController.addListener(_onTabChanged);

    _groupMembers = [widget.instructor, ...widget.groupStudents];
    _selectedPersonIds = _groupMembers.map((p) => p.id).toSet();

    _selectDefaultLift();
    _loadSavedPrefs();
  }

  void _selectDefaultLift() {
    final lifts = widget.bundle.camp.lifts;
    if (lifts.isEmpty) return;
    final initial = lifts.firstWhere(
      (l) => l.id == 'postavaru-express-c',
      orElse: () => lifts.first,
    );
    _applyLiftSelection(initial, savePrefs: false);
  }

  List<LiftDefinition> _liftsForCategory(LiftType type) {
    return widget.bundle.camp.lifts.where((l) => l.type == type && l.active).toList();
  }

  void _onTabChanged() {
    if (_tabController.indexIsChanging) return;
    final cat = _kLiftCategories[_tabController.index];
    final liftsInTab = _liftsForCategory(cat);
    if (liftsInTab.isNotEmpty &&
        (_selectedLift == null || _selectedLift!.type != cat)) {
      setState(() {
        _selectedLift = liftsInTab.first;
      });
      if (_prefsLoaded) _persistPrefs();
    }
  }

  void _applyLiftSelection(LiftDefinition lift, {bool savePrefs = true}) {
    final tabIdx = _kLiftCategories.indexOf(lift.type);
    _selectedLift = lift;
    if (tabIdx >= 0 && _tabController.index != tabIdx) {
      _tabController.index = tabIdx;
    }
    if (savePrefs) _persistPrefs();
  }

  Future<void> _loadSavedPrefs() async {
    final saved = await LiftPreferencesService.load(widget.bundle.camp.id);
    if (!mounted) return;

    setState(() {
      if (widget.bundle.camp.isSkiTouring) {
        _mode = saved.pricingMode;
      }
      if (saved.tourLocation != null && saved.tourLocation!.isNotEmpty) {
        _locationCtrl.text = saved.tourLocation!;
      }
      if (saved.tourLiftName != null && saved.tourLiftName!.isNotEmpty) {
        _customLiftCtrl.text = saved.tourLiftName!;
      }
      if (saved.tourCostRon != null && saved.tourCostRon!.isNotEmpty) {
        _costRonCtrl.text = saved.tourCostRon!;
      }
      _paidDirectly = saved.tourPaidDirectly;

      if (saved.lastLiftId != null) {
        for (final lift in widget.bundle.camp.lifts) {
          if (lift.id == saved.lastLiftId) {
            _applyLiftSelection(lift, savePrefs: false);
            break;
          }
        }
      }

      // Restore exact checked/unchecked state for current group members
      // (new students added to the group default to checked)
      if (saved.unselectedPersonIds.isNotEmpty) {
        _selectedPersonIds = _groupMembers
            .map((p) => p.id)
            .where((id) => !saved.unselectedPersonIds.contains(id))
            .toSet();
      }
      _prefsLoaded = true;
    });
  }

  Future<void> _persistPrefs() async {
    final allMemberIds = _groupMembers.map((p) => p.id).toSet();
    final unselected = allMemberIds.difference(_selectedPersonIds);

    await LiftPreferencesService.save(
      widget.bundle.camp.id,
      SavedLiftPrefs(
        lastLiftId: _selectedLift?.id,
        pricingMode: _mode,
        tourLocation: _locationCtrl.text.trim(),
        tourLiftName: _customLiftCtrl.text.trim(),
        tourCostRon: _costRonCtrl.text.trim(),
        tourPaidDirectly: _paidDirectly,
        unselectedPersonIds: unselected,
      ),
    );
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    _locationCtrl.dispose();
    _customLiftCtrl.dispose();
    _costRonCtrl.dispose();
    super.dispose();
  }

  String _categoryLabel(LiftType type, AppStrings s) {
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

  void _goToStep2() {
    final s = ref.read(stringsProvider);
    if (_mode == LiftPricingMode.directRon) {
      final lname = _customLiftCtrl.text.trim();
      final cost = double.tryParse(_costRonCtrl.text.trim().replaceAll(',', '.')) ?? 0;
      if (lname.isEmpty || cost <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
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
    } else if (_selectedLift == null) {
      return;
    }

    _persistPrefs();
    setState(() => _step = 1);
  }

  Future<void> _save() async {
    final s = ref.read(stringsProvider);
    final user = ref.read(currentUserProvider).valueOrNull;
    if (user == null) return;

    final allSelectedIds = {..._selectedPersonIds, ..._guestPersonIds}.toList();
    if (allSelectedIds.isEmpty) return;

    String liftId;
    String liftName;
    LiftType liftType;
    String locationName;
    int points = 0;
    double directCostRon = 0;

    if (_mode == LiftPricingMode.points) {
      final lift = _selectedLift;
      if (lift == null) return;
      liftId = lift.id;
      liftName = lift.name;
      liftType = lift.type;
      locationName = lift.locationName;
      points = lift.defaultPoints;
    } else {
      final loc = _locationCtrl.text.trim();
      final lname = _customLiftCtrl.text.trim();
      final cost = double.tryParse(_costRonCtrl.text.trim().replaceAll(',', '.')) ?? 0;
      liftId = 'custom-${lname.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-')}';
      liftName = lname;
      liftType = LiftType.other;
      locationName = loc.isEmpty ? 'Ski de Tură' : loc;
      directCostRon = cost;
    }

    await _persistPrefs();
    final now = DateTime.now().toUtc();

    // Check for < 3 min duplicate lifts
    final dupNames = CampLogic.findRecentDuplicateNames(
      existingEvents: widget.bundle.liftEvents,
      allParticipants: widget.bundle.participants,
      candidatePersonIds: allSelectedIds,
      liftName: liftName,
      now: now,
    );

    if (dupNames.isNotEmpty) {
      if (!mounted) return;
      final proceed = await showDialog<bool>(
        context: context,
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

    setState(() => _saving = true);

    try {
      final peopleById = {for (final p in widget.bundle.participants) p.id: p};
      final nowIso = now.toIso8601String();
      final events = <LiftEvent>[];

      for (final pid in allSelectedIds) {
        final person = peopleById[pid] ??
            (pid == widget.instructor.id ? widget.instructor : null);
        if (person == null) continue;
        final isGuest = _guestPersonIds.contains(pid);

        String? cardId;
        PricingCategory? cardType;
        if (_mode == LiftPricingMode.points) {
          final resolved = CampLogic.resolveCardForPerson(
            person: person,
            camp: widget.bundle.camp,
            instructorCards: widget.instructorCardBalances,
            allCampCards: widget.bundle.cards,
            explicitCardOverrideId: _cardOverrideId,
          );
          cardId = resolved.cardId;
          cardType = resolved.cardType;
        }

        events.add(LiftEvent(
          id: 'ev-${_uuid.v4().substring(0, 10)}',
          day: widget.day,
          timestamp: nowIso,
          personId: person.id,
          personIsInstructor: person.isInstructor,
          personGroupIdAtTime: person.currentGroupId,
          recordedByUid: user.uid,
          isGuestLift: isGuest,
          pricingMode: _mode,
          liftId: liftId,
          liftName: liftName,
          liftType: liftType,
          locationName: locationName,
          points: points,
          directCostRon: directCostRon,
          paidDirectlyByParticipant: _mode == LiftPricingMode.directRon && _paidDirectly,
          cardId: cardId,
          cardType: cardType,
          source: LiftEventSource.mobileInstructor,
          createdAt: nowIso,
        ));
      }

      await ref.read(campRepositoryProvider).addLiftEvents(
            campId: widget.bundle.camp.id,
            events: events,
            actorName: user.fullName,
          );

      if (mounted) {
        Navigator.of(context).pop(events.length);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _selectedLiftSummary(AppStrings s) {
    if (_mode == LiftPricingMode.directRon) {
      final loc = _locationCtrl.text.trim();
      final name = _customLiftCtrl.text.trim();
      final cost = _costRonCtrl.text.trim();
      return '${loc.isNotEmpty ? '$loc · ' : ''}$name · $cost RON';
    }
    final lift = _selectedLift;
    if (lift == null) return '';
    return '${lift.name} · ${lift.defaultPoints} ${s.ptsUnit}';
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final theme = Theme.of(context);
    final camp = widget.bundle.camp;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.82;
    final selectedCount = _selectedPersonIds.length + _guestPersonIds.length;

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              // Wizard Top Bar (mirrors v1 WoltModalSheetPage header)
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
                child: Row(
                  children: [
                    if (_step == 1)
                      IconButton(
                        key: const Key('add_lift_back_btn'),
                        tooltip: s.back,
                        onPressed: () => setState(() => _step = 0),
                        icon: const Icon(Icons.arrow_back_rounded),
                      )
                    else
                      const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _step == 0 ? s.selectLift : s.selectParticipants,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            _step == 0
                                ? '${s.isRo ? 'Pasul 1 din 2' : 'Step 1 of 2'} · ${widget.day}'
                                : _selectedLiftSummary(s),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppTheme.sprucePrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              // Step Body
              Flexible(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: _step == 0
                      ? _buildStep1SelectLift(context, s, camp, theme)
                      : _buildStep2SelectParticipants(context, s, theme),
                ),
              ),
              // Sticky Bottom Action Bar
              Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  border: Border(
                    top: BorderSide(color: theme.colorScheme.outlineVariant),
                  ),
                ),
                child: _step == 0
                    ? FilledButton.icon(
                        key: const Key('add_lift_next_btn'),
                        onPressed: _goToStep2,
                        icon: const Icon(Icons.arrow_forward_rounded),
                        iconAlignment: IconAlignment.end,
                        label: Text(s.next),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(double.infinity, 54),
                        ),
                      )
                    : FilledButton.icon(
                        key: const Key('save_lift_btn'),
                        onPressed: (_saving || selectedCount == 0) ? null : _save,
                        icon: _saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.check_rounded),
                        label: Text('${s.saveLift} ($selectedCount)'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(double.infinity, 54),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStep1SelectLift(
    BuildContext context,
    AppStrings s,
    Camp camp,
    ThemeData theme,
  ) {
    return Padding(
      key: const ValueKey('step_1_lift'),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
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
              selected: {_mode},
              onSelectionChanged: (set) {
                setState(() => _mode = set.first);
                _persistPrefs();
              },
              showSelectedIcon: false,
            ),
            const SizedBox(height: 12),
          ],
          if (_mode == LiftPricingMode.points)
            SizedBox(
              height: 340,
              child: Material(
                color: AppTheme.spruceSeed.withValues(alpha: 0.05),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: AppTheme.spruceSeed.withValues(alpha: 0.25),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    // Grouped Lift Type Tabs (exact v1 LiftsSelectorWidget style)
                    Material(
                      color: AppTheme.spruceSeed.withValues(alpha: 0.16),
                      child: TabBar(
                      controller: _tabController,
                      indicatorSize: TabBarIndicatorSize.tab,
                      dividerHeight: 2,
                      dividerColor: AppTheme.sprucePrimary,
                      indicator: const BoxDecoration(
                        color: AppTheme.sprucePrimary,
                      ),
                      labelColor: Colors.white,
                      unselectedLabelColor: AppTheme.sprucePrimary,
                      tabs: _kLiftCategories.map((cat) {
                        final isActive =
                            _kLiftCategories[_tabController.index] == cat;
                        final iconPath = kLiftIcons[cat]!;
                        return Tab(
                          key: Key('lift_cat_tab_${cat.name}'),
                          height: 62,
                          child: AnimatedBuilder(
                            animation: _tabController,
                            builder: (_, __) {
                              final selected =
                                  _kLiftCategories[_tabController.index] == cat;
                              return Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Image.asset(
                                    iconPath,
                                    height: 32,
                                    color: selected
                                        ? Colors.white
                                        : AppTheme.sprucePrimary,
                                    errorBuilder: (_, __, ___) => Icon(
                                      Icons.tram_rounded,
                                      size: 26,
                                      color: selected || isActive
                                          ? Colors.white
                                          : AppTheme.sprucePrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _categoryLabel(cat, s),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: selected
                                          ? Colors.white
                                          : AppTheme.sprucePrimary,
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: _kLiftCategories.map((cat) {
                        final lifts = _liftsForCategory(cat);
                        return ListView.separated(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          itemCount: lifts.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (_, idx) {
                            final lift = lifts[idx];
                            final isSelected = _selectedLift?.id == lift.id;
                            return ListTile(
                              key: Key('lift_option_${lift.id}'),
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
                                  fontSize: 15.5,
                                  fontWeight: isSelected
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                ),
                              ),
                              trailing: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AppTheme.sprucePrimary
                                      : AppTheme.sprucePrimary
                                          .withValues(alpha: 0.10),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '${lift.defaultPoints} ${s.ptsUnit}',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: isSelected
                                        ? Colors.white
                                        : AppTheme.sprucePrimary,
                                  ),
                                ),
                              ),
                              onTap: () {
                                setState(() {
                                  _applyLiftSelection(lift, savePrefs: true);
                                });
                              },
                            );
                          },
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
              ),
            )
          else
            SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _locationCtrl,
                    decoration: InputDecoration(labelText: s.locationLabel),
                    onChanged: (_) => _persistPrefs(),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: _customLiftCtrl,
                          decoration: InputDecoration(labelText: s.liftNameLabel),
                          onChanged: (_) => _persistPrefs(),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _costRonCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(labelText: s.costRonLabel),
                          onChanged: (_) => _persistPrefs(),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _paidDirectly,
                    onChanged: (v) {
                      setState(() => _paidDirectly = v ?? false);
                      _persistPrefs();
                    },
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
            ),
        ],
      ),
    );
  }

  Widget _buildStep2SelectParticipants(
    BuildContext context,
    AppStrings s,
    ThemeData theme,
  ) {
    final groupStudentIds = widget.groupStudents.map((e) => e.id).toSet();
    final guestCandidates = widget.bundle.participants.where((p) {
      if (p.isInstructor || groupStudentIds.contains(p.id)) return false;
      if (_guestSearch.trim().isEmpty) return true;
      return p.fullName.toLowerCase().contains(_guestSearch.trim().toLowerCase());
    }).toList();

    final allGroupSelected = _selectedPersonIds.length == _groupMembers.length;

    return ListView(
      key: const ValueKey('step_2_participants'),
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      children: [
        // Quick Select All / Clear row
        Row(
          children: [
            Expanded(
              child: Text(
                '${s.isRo ? 'Grupa mea' : 'My group'} (${_selectedPersonIds.length}/${_groupMembers.length})',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            TextButton(
              onPressed: () {
                setState(() {
                  if (allGroupSelected) {
                    _selectedPersonIds.clear();
                  } else {
                    _selectedPersonIds = _groupMembers.map((p) => p.id).toSet();
                  }
                });
                _persistPrefs();
              },
              child: Text(
                allGroupSelected
                    ? (s.isRo ? 'Debifează toți' : 'Clear all')
                    : (s.isRo ? 'Selectează toți' : 'Select all'),
              ),
            ),
          ],
        ),
        // Checkbox list (exact v1 LiftUsersSelectorWidget style)
        Material(
          color: AppTheme.spruceSeed.withValues(alpha: 0.05),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: AppTheme.spruceSeed.withValues(alpha: 0.20),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: List.generate(_groupMembers.length, (idx) {
              final person = _groupMembers[idx];
              final isSelected = _selectedPersonIds.contains(person.id);
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (idx > 0) const Divider(height: 1),
                  CheckboxListTile(
                    key: Key('person_checkbox_${person.id}'),
                    value: isSelected,
                    activeColor: AppTheme.sprucePrimary,
                    title: Text(
                      person.isInstructor
                          ? '${person.fullName} (Instructor)'
                          : person.fullName,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                    secondary: person.isInstructor
                        ? const Icon(
                            Icons.school_outlined,
                            color: AppTheme.sprucePrimary,
                          )
                        : null,
                    onChanged: (v) {
                      setState(() {
                        if (v == true) {
                          _selectedPersonIds.add(person.id);
                        } else {
                          _selectedPersonIds.remove(person.id);
                        }
                      });
                      _persistPrefs();
                    },
                  ),
                ],
              );
            }),
          ),
        ),
        const SizedBox(height: 12),
        // Guest from another group (one-off)
        OutlinedButton.icon(
          onPressed: () => setState(() => _showGuestPicker = !_showGuestPicker),
          icon: Icon(
            _showGuestPicker
                ? Icons.expand_less_rounded
                : Icons.person_add_alt_1_outlined,
          ),
          label: Text(
            _guestPersonIds.isEmpty
                ? s.addGuestTitle
                : '${s.addGuestTitle} (${_guestPersonIds.length})',
          ),
        ),
        if (_showGuestPicker) ...[
          const SizedBox(height: 8),
          TextField(
            onChanged: (v) => setState(() => _guestSearch = v),
            decoration: InputDecoration(
              hintText: s.searchParticipant,
              prefixIcon: const Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 8),
          if (guestCandidates.isEmpty)
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                s.isRo
                    ? 'Nu există alți participanți disponibili.'
                    : 'No other participants found.',
                style: theme.textTheme.bodySmall,
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: guestCandidates.take(12).map((p) {
                final sel = _guestPersonIds.contains(p.id);
                final grp = p.currentGroupName != null
                    ? ' · ${p.currentGroupName}'
                    : '';
                return FilterChip(
                  label: Text('${p.fullName}$grp'),
                  selected: sel,
                  onSelected: (v) {
                    setState(() {
                      if (v) {
                        _guestPersonIds.add(p.id);
                      } else {
                        _guestPersonIds.remove(p.id);
                      }
                    });
                  },
                );
              }).toList(),
            ),
        ],
        if (_mode == LiftPricingMode.points && widget.bundle.cards.isNotEmpty) ...[
          const SizedBox(height: 14),
          DropdownButtonFormField<String?>(
            isExpanded: true,
            initialValue: _cardOverrideId,
            decoration: InputDecoration(labelText: s.cardOverride),
            items: [
              DropdownMenuItem<String?>(
                value: null,
                child: Text(s.cardAuto, overflow: TextOverflow.ellipsis),
              ),
              ...widget.bundle.cards.map((c) {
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
            onChanged: (v) => setState(() => _cardOverrideId = v),
          ),
        ],
      ],
    );
  }
}
