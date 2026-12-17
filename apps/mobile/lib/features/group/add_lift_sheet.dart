import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/poiana_constants.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/logic/camp_logic.dart';
import '../../domain/models/camp_models.dart';
import '../../domain/models/lift_models.dart';
import '../../domain/repositories/camp_repository.dart';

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

class _AddLiftSheetState extends ConsumerState<AddLiftSheet> {
  static const _uuid = Uuid();

  LiftPricingMode _mode = LiftPricingMode.points;
  LiftDefinition? _selectedLift;
  late Set<String> _selectedPersonIds;
  final Set<String> _guestPersonIds = {};
  bool _showGuestPicker = false;
  String _guestSearch = '';
  String? _cardOverrideId;
  bool _saving = false;

  // Ski Touring (Direct RON) fields
  final _locationCtrl = TextEditingController(text: 'Sinaia');
  final _customLiftCtrl = TextEditingController(text: 'Telegondola');
  final _costRonCtrl = TextEditingController(text: '85');
  bool _paidDirectly = false;

  @override
  void initState() {
    super.initState();
    final lifts = widget.bundle.camp.lifts;
    if (lifts.isNotEmpty) {
      _selectedLift = lifts.firstWhere(
        (l) => l.id == 'postavaru-express-c',
        orElse: () => lifts.first,
      );
    }
    _selectedPersonIds = {
      ...widget.groupStudents.map((s) => s.id),
      widget.instructor.id,
    };
  }

  @override
  void dispose() {
    _locationCtrl.dispose();
    _customLiftCtrl.dispose();
    _costRonCtrl.dispose();
    super.dispose();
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
      if (lname.isEmpty || cost <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              s.isRo
                  ? 'Completează mijlocul de urcare și costul în RON.'
                  : 'Please enter lift name and RON cost.',
            ),
          ),
        );
        return;
      }
      liftId = 'custom-${lname.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-')}';
      liftName = lname;
      liftType = LiftType.other;
      locationName = loc.isEmpty ? 'Ski de Tură' : loc;
      directCostRon = cost;
    }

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

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final theme = Theme.of(context);
    final camp = widget.bundle.camp;

    final groupStudentIds = widget.groupStudents.map((e) => e.id).toSet();
    final guestCandidates = widget.bundle.participants.where((p) {
      if (p.isInstructor || groupStudentIds.contains(p.id)) return false;
      if (_guestSearch.trim().isEmpty) return true;
      return p.fullName.toLowerCase().contains(_guestSearch.trim().toLowerCase());
    }).toList();

    final selectedCount = _selectedPersonIds.length + _guestPersonIds.length;

    return DraggableScrollableSheet(
      initialChildSize: 0.90,
      minChildSize: 0.65,
      maxChildSize: 0.96,
      expand: false,
      builder: (context, scrollCtrl) {
        return SafeArea(
          child: Column(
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
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 10, 10, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${s.addLift} · ${widget.day}',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scrollCtrl,
                  padding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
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
                        onSelectionChanged: (set) => setState(() => _mode = set.first),
                        showSelectedIcon: false,
                      ),
                      const SizedBox(height: 14),
                    ],
                    Text(
                      s.selectLift,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (_mode == LiftPricingMode.points)
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: camp.lifts.length,
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          childAspectRatio: 2.35,
                        ),
                        itemBuilder: (ctx, idx) {
                          final lift = camp.lifts[idx];
                          final isSelected = _selectedLift?.id == lift.id;
                          final iconAsset = kLiftIcons[lift.type];

                          return Material(
                            color: isSelected
                                ? AppTheme.sprucePrimary
                                : theme.colorScheme.surface,
                            borderRadius: BorderRadius.circular(12),
                            child: InkWell(
                              key: Key('lift_tile_${lift.id}'),
                              onTap: () => setState(() => _selectedLift = lift),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isSelected
                                        ? AppTheme.sprucePrimary
                                        : theme.colorScheme.outlineVariant,
                                    width: isSelected ? 2 : 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    if (iconAsset != null)
                                      Image.asset(
                                        iconAsset,
                                        width: 24,
                                        height: 24,
                                        color: isSelected
                                            ? Colors.white
                                            : AppTheme.sprucePrimary,
                                        errorBuilder: (_, __, ___) => Icon(
                                          Icons.tram_rounded,
                                          size: 22,
                                          color: isSelected
                                              ? Colors.white
                                              : AppTheme.sprucePrimary,
                                        ),
                                      ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            lift.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700,
                                              color: isSelected ? Colors.white : null,
                                            ),
                                          ),
                                          Text(
                                            '${lift.defaultPoints} ${s.ptsUnit}',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w800,
                                              color: isSelected
                                                  ? Colors.white.withValues(alpha: 0.9)
                                                  : AppTheme.sprucePrimary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      )
                    else
                      Column(
                        children: [
                          TextField(
                            controller: _locationCtrl,
                            decoration: InputDecoration(labelText: s.locationLabel),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                flex: 2,
                                child: TextField(
                                  controller: _customLiftCtrl,
                                  decoration: InputDecoration(labelText: s.liftNameLabel),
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
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            value: _paidDirectly,
                            onChanged: (v) => setState(() => _paidDirectly = v ?? false),
                            title: Text(
                              s.paidDirectlyLabel,
                              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                            ),
                            controlAffinity: ListTileControlAffinity.leading,
                          ),
                        ],
                      ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            s.selectParticipants,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              final allIds = {
                                ...widget.groupStudents.map((e) => e.id),
                                widget.instructor.id,
                              };
                              if (_selectedPersonIds.length == allIds.length) {
                                _selectedPersonIds.clear();
                              } else {
                                _selectedPersonIds = allIds;
                              }
                            });
                          },
                          child: Text(
                            _selectedPersonIds.length ==
                                    widget.groupStudents.length + 1
                                ? (s.isRo ? 'Deselectează' : 'Clear')
                                : (s.isRo ? 'Toți' : 'All'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ...widget.groupStudents.map((st) {
                          final sel = _selectedPersonIds.contains(st.id);
                          return FilterChip(
                            label: Text(
                              st.fullName,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            selected: sel,
                            onSelected: (v) {
                              setState(() {
                                if (v) {
                                  _selectedPersonIds.add(st.id);
                                } else {
                                  _selectedPersonIds.remove(st.id);
                                }
                              });
                            },
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 8,
                            ),
                          );
                        }),
                        FilterChip(
                          avatar: const Icon(Icons.school_outlined, size: 18),
                          label: Text(
                            '${widget.instructor.fullName} (Instructor)',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          selected: _selectedPersonIds.contains(widget.instructor.id),
                          onSelected: (v) {
                            setState(() {
                              if (v) {
                                _selectedPersonIds.add(widget.instructor.id);
                              } else {
                                _selectedPersonIds.remove(widget.instructor.id);
                              }
                            });
                          },
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 8,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    // Guest participant picker (one-off without moving group)
                    OutlinedButton.icon(
                      onPressed: () =>
                          setState(() => _showGuestPicker = !_showGuestPicker),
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
                      const SizedBox(height: 10),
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
                    if (_mode == LiftPricingMode.points &&
                        widget.bundle.cards.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String?>(
                        initialValue: _cardOverrideId,
                        decoration: InputDecoration(labelText: s.cardOverride),
                        items: [
                          DropdownMenuItem<String?>(
                            value: null,
                            child: Text(s.cardAuto),
                          ),
                          ...widget.bundle.cards.map((c) {
                            final t = c.cardType == PricingCategory.child ? 'C' : 'A';
                            final owner = c.assignedInstructorName != null
                                ? ' (${c.assignedInstructorName})'
                                : '';
                            return DropdownMenuItem<String?>(
                              value: c.id,
                              child: Text('[$t] ${c.serialNumber}$owner'),
                            );
                          }),
                        ],
                        onChanged: (v) => setState(() => _cardOverrideId = v),
                      ),
                    ],
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  border: Border(
                    top: BorderSide(color: theme.colorScheme.outlineVariant),
                  ),
                ),
                child: FilledButton.icon(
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
        );
      },
    );
  }
}
