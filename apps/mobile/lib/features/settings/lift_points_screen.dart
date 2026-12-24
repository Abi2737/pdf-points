import 'package:flutter/material.dart';
import 'package:flutter_core_ui/flutter_core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/poiana_constants.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/retroactive_lift_points_dialog.dart';
import '../../domain/models/camp_models.dart';
import '../../domain/repositories/camp_repository.dart';
import '../../l10n/generated/app_localizations.dart';
import 'widgets/lift_points_header_and_dialogs.dart';

const _kLiftPointCategories = [
  LiftType.cableCar,
  LiftType.gondola,
  LiftType.chairlift,
  LiftType.skilift,
];

/// Full-screen Poiana Brașov daily lift points verification & update page.
/// Accessible from Settings for all staff (instructors, camp managers, admins).
class LiftPointsScreen extends ConsumerStatefulWidget {
  const LiftPointsScreen({super.key});

  @override
  ConsumerState<LiftPointsScreen> createState() => _LiftPointsScreenState();
}

class _LiftPointsScreenState extends ConsumerState<LiftPointsScreen> {
  final Map<String, int> _draftPoints = {};
  final Set<String> _busyLiftIds = {};
  bool _batchBusy = false;

  String _categoryLabel(LiftType type, AppLocalizations l10n) {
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

  void _adjustDraft(LiftDefinition lift, int delta) {
    final current = _draftPoints[lift.id] ?? lift.defaultPoints;
    final next = (current + delta).clamp(1, 30);
    setState(() {
      if (next == lift.defaultPoints) {
        _draftPoints.remove(lift.id);
      } else {
        _draftPoints[lift.id] = next;
      }
    });
  }

  Future<void> _confirmOrSaveLift({
    required LiftDefinition lift,
    required AppUser actor,
    required CampBundle? activeBundle,
    required String activeDay,
    required AppLocalizations l10n,
  }) async {
    final newPoints = _draftPoints[lift.id] ?? lift.defaultPoints;
    final pointsChanged = newPoints != lift.defaultPoints;
    final activeCamp = activeBundle?.camp;
    final canRetroSync = pointsChanged &&
        activeBundle != null &&
        activeCamp != null &&
        !activeCamp.isLocked;

    bool updateTodaysEvents = false;
    if (canRetroSync) {
      final affectedCount = countTodaysCampLiftEventsToUpdate(
        events: activeBundle.liftEvents,
        dayIso: activeDay,
        liftId: lift.id,
        newPoints: newPoints,
      );
      if (affectedCount > 0) {
        final choice = await showRetroactiveLiftPointsDialog(
          context: context,
          l10n: l10n,
          liftName: lift.name,
          campName: activeCamp.name,
          affectedCount: affectedCount,
          oldPoints: lift.defaultPoints,
          newPoints: newPoints,
        );
        if (choice == RetroactivePointsChoice.cancel || !mounted) return;
        updateTodaysEvents = choice == RetroactivePointsChoice.updateToday;
      }
    }

    setState(() => _busyLiftIds.add(lift.id));
    try {
      final updatedCount =
          await ref.read(groupLiftRepositoryProvider).updateLiftDefaultPoints(
                campId: activeCamp?.id ?? '',
                liftId: lift.id,
                newPoints: newPoints,
                actorUid: actor.uid,
                actorName: actor.fullName,
                updateTodaysCampEvents: updateTodaysEvents,
                dayIso: activeDay,
              );
      if (!mounted) return;
      setState(() => _draftPoints.remove(lift.id));
      AppSnackBar.instance.showSuccess(
        updatedCount > 0
            ? l10n.liftPointUpdatedWithEventsSnack(
                lift.name,
                newPoints,
                l10n.ptsUnit,
                updatedCount,
              )
            : l10n.liftPointConfirmedSnack(lift.name, newPoints, l10n.ptsUnit),
      );
    } catch (e) {
      AppSnackBar.instance.showError('$e');
    } finally {
      if (mounted) setState(() => _busyLiftIds.remove(lift.id));
    }
  }

  Future<void> _confirmAllUnverified({
    required List<LiftDefinition> unverified,
    required AppUser actor,
    required CampBundle? activeBundle,
    required String activeDay,
    required AppLocalizations l10n,
  }) async {
    if (unverified.isEmpty) return;
    final payload = <String, int>{
      for (final l in unverified) l.id: _draftPoints[l.id] ?? l.defaultPoints,
    };
    final activeCamp = activeBundle?.camp;

    bool updateTodaysEvents = false;
    if (activeBundle != null && activeCamp != null && !activeCamp.isLocked) {
      final affectedCount = countTodaysCampLiftEventsBatch(
        events: activeBundle.liftEvents,
        dayIso: activeDay,
        targetPointsByLiftId: payload,
      );
      if (affectedCount > 0) {
        final choice = await showRetroactiveLiftPointsDialog(
          context: context,
          l10n: l10n,
          liftName: l10n.liftPointsScreenTitle,
          campName: activeCamp.name,
          affectedCount: affectedCount,
          oldPoints: unverified.first.defaultPoints,
          newPoints: payload[unverified.first.id]!,
        );
        if (choice == RetroactivePointsChoice.cancel || !mounted) return;
        updateTodaysEvents = choice == RetroactivePointsChoice.updateToday;
      }
    }

    setState(() => _batchBusy = true);
    try {
      await ref.read(groupLiftRepositoryProvider).confirmAllLiftPoints(
            campId: activeCamp?.id ?? '',
            liftPointsById: payload,
            actorUid: actor.uid,
            actorName: actor.fullName,
            updateTodaysCampEvents: updateTodaysEvents,
            dayIso: activeDay,
          );
      if (!mounted) return;
      setState(() {
        for (final id in payload.keys) {
          _draftPoints.remove(id);
        }
      });
      AppSnackBar.instance.showSuccess(
        l10n.allLiftsConfirmedSnack(payload.length),
      );
    } catch (e) {
      AppSnackBar.instance.showError('$e');
    } finally {
      if (mounted) setState(() => _batchBusy = false);
    }
  }

  Future<void> _resetToDefaults({
    required AppUser actor,
    required CampBundle? activeBundle,
    required String activeDay,
    required AppLocalizations l10n,
  }) async {
    final defaultsMap = {
      for (final l in kPoianaDefaultLifts) l.id: l.defaultPoints,
    };
    final activeCamp = activeBundle?.camp;
    final affectedToday =
        (activeBundle != null && activeCamp != null && !activeCamp.isLocked)
            ? countTodaysCampLiftEventsBatch(
                events: activeBundle.liftEvents,
                dayIso: activeDay,
                targetPointsByLiftId: defaultsMap,
              )
            : 0;

    final choice = await showResetLiftPointsDialog(
      context: context,
      l10n: l10n,
      affectedTodayCount: affectedToday,
      activeCampName: activeCamp?.name,
    );
    if (choice == RetroactivePointsChoice.cancel || !mounted) return;

    setState(() => _batchBusy = true);
    try {
      final updatedCount =
          await ref.read(groupLiftRepositoryProvider).confirmAllLiftPoints(
                campId: activeCamp?.id ?? '',
                liftPointsById: defaultsMap,
                actorUid: actor.uid,
                actorName: actor.fullName,
                updateTodaysCampEvents:
                    choice == RetroactivePointsChoice.updateToday,
                dayIso: activeDay,
              );
      if (!mounted) return;
      setState(() => _draftPoints.clear());
      AppSnackBar.instance.showSuccess(
        updatedCount > 0
            ? l10n.liftPointsResetWithEventsSnack(updatedCount)
            : l10n.liftPointsResetSnack,
      );
    } catch (e) {
      AppSnackBar.instance.showError('$e');
    } finally {
      if (mounted) setState(() => _batchBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = ref.watch(l10nProvider);
    final user = ref.watch(currentUserProvider).valueOrNull;
    final lifts = ref.watch(poianaLiftsStatusProvider);
    final activeBundle = ref.watch(activeCampCoreBundleProvider).valueOrNull;
    final activeDay = ref.watch(effectiveSkiDayProvider);
    final todayIso = todayLiftVerificationIso();

    final unverified =
        lifts.where((l) => l.verifiedDay != todayIso).toList(growable: false);
    final confirmedCount = lifts.length - unverified.length;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.liftPointsScreenTitle),
        actions: [
          if (user != null)
            PopupMenuButton<String>(
              key: const Key('lift_points_menu_btn'),
              enabled: !_batchBusy,
              onSelected: (value) {
                if (value == 'reset') {
                  _resetToDefaults(
                    actor: user,
                    activeBundle: activeBundle,
                    activeDay: activeDay,
                    l10n: l10n,
                  );
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem<String>(
                  key: const Key('reset_lift_points_menu_item'),
                  value: 'reset',
                  child: Row(
                    children: [
                      const Icon(Icons.restart_alt_rounded, size: 19),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          l10n.resetLiftPointsDefaultsMenu,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: ResponsiveContentContainer(
          maxWidth: ScreenBreakpoints.feedMaxWidth,
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              14,
              8,
              14,
              AppTheme.dockClearance(context, extra: 20),
            ),
            children: [
              LiftPointsSummaryCard(
                confirmedCount: confirmedCount,
                totalCount: lifts.length,
                todayIso: todayIso,
                l10n: l10n,
                batchBusy: _batchBusy,
                onConfirmAll: user != null && unverified.isNotEmpty
                    ? () => _confirmAllUnverified(
                          unverified: unverified,
                          actor: user,
                          activeBundle: activeBundle,
                          activeDay: activeDay,
                          l10n: l10n,
                        )
                    : null,
              ),
              const SizedBox(height: 12),
              ..._kLiftPointCategories.map(
                (cat) => LiftPointsCategorySection(
                  title: _categoryLabel(cat, l10n),
                  lifts: lifts.where((l) => l.type == cat).toList(),
                  draftPoints: _draftPoints,
                  todayIso: todayIso,
                  activeCampEvents: activeBundle?.liftEvents ?? const [],
                  activeDay: activeDay,
                  batchBusy: _batchBusy,
                  busyLiftIds: _busyLiftIds,
                  l10n: l10n,
                  onAdjustDraft: _adjustDraft,
                  onConfirmOrSave: (lift) {
                    if (user == null) return;
                    _confirmOrSaveLift(
                      lift: lift,
                      actor: user,
                      activeBundle: activeBundle,
                      activeDay: activeDay,
                      l10n: l10n,
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
