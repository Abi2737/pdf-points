import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/poiana_constants.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/logic/camp_logic.dart';
import '../../domain/models/camp_models.dart';
import '../camps/camp_creation_sheets.dart';

class SelectCampScreen extends ConsumerStatefulWidget {
  const SelectCampScreen({super.key});

  @override
  ConsumerState<SelectCampScreen> createState() => _SelectCampScreenState();
}

class _SelectCampScreenState extends ConsumerState<SelectCampScreen> {
  bool _showPastCamps = false;
  bool _fabExpanded = false;
  final Set<String> _revealedCodeCampIds = {};

  Future<void> _showJoinDialog(BuildContext context) async {
    final s = ref.read(stringsProvider);
    final l10n = s.l10n;
    final user = ref.read(currentUserProvider).valueOrNull;
    if (user == null) return;

    final ctrl = TextEditingController();
    String? error;
    bool busy = false;
    bool obscureCode = true;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: Text(s.joinWithCode),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    key: const Key('join_camp_code_input'),
                    controller: ctrl,
                    autofocus: true,
                    obscureText: obscureCode,
                    enableSuggestions: false,
                    autocorrect: false,
                    decoration: InputDecoration(
                      hintText: s.campCodeHint,
                      prefixIcon: const Icon(Icons.key_rounded),
                      suffixIcon: IconButton(
                        key: const Key('toggle_join_camp_code_visibility'),
                        tooltip: obscureCode
                            ? l10n.showCodeTooltip
                            : l10n.hideCodeTooltip,
                        icon: Icon(
                          obscureCode
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          size: 20,
                        ),
                        onPressed: () {
                          setDialogState(() => obscureCode = !obscureCode);
                        },
                      ),
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      error!,
                      style: const TextStyle(color: AppTheme.crimson, fontSize: 13),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: busy ? null : () => Navigator.of(ctx).pop(),
                  child: Text(s.cancel),
                ),
                FilledButton(
                  onPressed: busy
                      ? null
                      : () async {
                          setDialogState(() {
                            busy = true;
                            error = null;
                          });
                          try {
                            final camp = await ref
                                .read(campRepositoryProvider)
                                .joinCampByCode(joinCode: ctrl.text, user: user);
                            if (camp == null) {
                              setDialogState(() {
                                error = s.invalidCampCode;
                                busy = false;
                              });
                              return;
                            }
                            if (ctx.mounted) Navigator.of(ctx).pop();
                            await selectActiveCamp(ref, camp);
                            if (context.mounted) {
                              context.go('/group');
                            }
                          } on FormatException catch (e) {
                            setDialogState(() {
                              error = e.message == 'EXPIRED_CODE'
                                  ? s.l10n.campCodeExpiredShort
                                  : s.invalidCampCode;
                              busy = false;
                            });
                          } catch (_) {
                            setDialogState(() {
                              error = s.invalidCampCode;
                              busy = false;
                            });
                          }
                        },
                  child: busy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(s.join),
                ),
              ],
            );
          },
        );
      },
    );
    ctrl.dispose();
  }

  (String label, Color color) _statusBadge(
    Camp camp,
    CampTimeState timeState,
    AppStrings s,
  ) {
    final l10n = s.l10n;
    if (camp.status == CampStatus.locked) {
      return (l10n.campStatusBadgeLocked, AppTheme.crimson);
    }
    if (camp.status == CampStatus.archived) {
      return (l10n.campStatusBadgeArchived, const Color(0xFF607D8B));
    }
    switch (timeState) {
      case CampTimeState.live:
        return (l10n.campStatusBadgeLive, AppTheme.emerald);
      case CampTimeState.upcoming:
        return (l10n.campStatusBadgeUpcoming, AppTheme.sprucePrimary);
      case CampTimeState.past:
        return (l10n.campStatusBadgePast, const Color(0xFF607D8B));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final l10n = s.l10n;
    final user = ref.watch(currentUserProvider).valueOrNull;
    final activeCampId = ref.watch(activeCampIdProvider);
    final campsAsync = ref.watch(enrolledCampsProvider);
    final pendingRequests =
        ref.watch(visiblePendingRequestsProvider).valueOrNull ?? const <AppUser>[];
    final pendingCountByCampId = <String, int>{};
    for (final req in pendingRequests) {
      final cid = req.requestedCampId;
      if (cid != null && cid.isNotEmpty) {
        pendingCountByCampId[cid] = (pendingCountByCampId[cid] ?? 0) + 1;
      }
    }
    final theme = Theme.of(context);
    final isAdmin = user?.isAdmin ?? false;
    final canCreate = user?.canCreateCamps ?? false;

    final primary = AppTheme.accentPrimary(context);
    final onPrimary = AppTheme.onAccentPrimary(context);
    final muted = AppTheme.mutedText(context);
    final surfaceAlt = AppTheme.surfaceAltColor(context);
    final border = AppTheme.subtleBorder(context);

    final fabShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppTheme.radiusFab),
    );

    return Scaffold(
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(
          bottom: AppTheme.floatingDockClearance - 8,
        ),
        child: canCreate && user != null
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (_fabExpanded) ...[
                    FloatingActionButton.extended(
                      key: const Key('fab_import_excel'),
                      heroTag: 'fab_import_excel',
                      backgroundColor: primary,
                      foregroundColor: onPrimary,
                      shape: fabShape,
                      onPressed: () {
                        setState(() => _fabExpanded = false);
                        showImportExcelCampsDialog(context, ref, creator: user);
                      },
                      icon: const Icon(Icons.table_view_rounded),
                      label: Text(l10n.fabFromExcel),
                    ),
                    const SizedBox(height: 10),
                    FloatingActionButton.extended(
                      key: const Key('fab_create_manual'),
                      heroTag: 'fab_create_manual',
                      backgroundColor: primary,
                      foregroundColor: onPrimary,
                      shape: fabShape,
                      onPressed: () {
                        setState(() => _fabExpanded = false);
                        showCreateCampManuallySheet(context, ref, creator: user);
                      },
                      icon: const Icon(Icons.edit_calendar_rounded),
                      label: Text(l10n.fabCreateManual),
                    ),
                    const SizedBox(height: 10),
                    FloatingActionButton.extended(
                      key: const Key('fab_join_with_code'),
                      heroTag: 'fab_join_with_code',
                      backgroundColor: AppTheme.surfaceColor(context),
                      foregroundColor: theme.colorScheme.onSurface,
                      shape: fabShape,
                      onPressed: () {
                        setState(() => _fabExpanded = false);
                        _showJoinDialog(context);
                      },
                      icon: const Icon(Icons.qr_code_2_rounded),
                      label: Text(s.joinWithCode),
                    ),
                    const SizedBox(height: 12),
                  ],
                  FloatingActionButton(
                    key: const Key('add_camp_expand_fab'),
                    heroTag: 'add_camp_expand_fab',
                    backgroundColor: primary,
                    foregroundColor: onPrimary,
                    shape: fabShape,
                    onPressed: () =>
                        setState(() => _fabExpanded = !_fabExpanded),
                    child: AnimatedRotation(
                      turns: _fabExpanded ? 0.125 : 0,
                      duration: const Duration(milliseconds: 180),
                      child: const Icon(Icons.add_rounded, size: 28),
                    ),
                  ),
                ],
              )
            : FloatingActionButton.extended(
                key: const Key('fab_join_with_code'),
                backgroundColor: primary,
                foregroundColor: onPrimary,
                shape: fabShape,
                onPressed: () => _showJoinDialog(context),
                icon: const Icon(Icons.qr_code_2_rounded),
                label: Text(s.joinWithCode),
              ),
      ),
      body: Stack(
        children: [
          SafeArea(
            bottom: false,
            child: campsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text('$err')),
              data: (allCamps) {
                final pastCount = allCamps
                    .where((c) =>
                        CampLogic.classifyCampTime(c) == CampTimeState.past)
                    .length;
                final visibleCamps = _showPastCamps
                    ? allCamps
                    : allCamps
                        .where((c) =>
                            CampLogic.classifyCampTime(c) != CampTimeState.past)
                        .toList();

                final pageTitle = isAdmin ? l10n.allCamps : l10n.myCamps;

                if (allCamps.isEmpty) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                        child: Text(
                          pageTitle,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(
                              24,
                              12,
                              24,
                              AppTheme.floatingDockClearance + 24,
                            ),
                            child: Container(
                              padding: const EdgeInsets.all(22),
                              decoration: AppTheme.cardDecoration(context),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.terrain_outlined,
                                    size: 56,
                                    color: muted,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    s.noCampsYet,
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w800),
                                    textAlign: TextAlign.center,
                                  ),
                                  if (canCreate) ...[
                                    const SizedBox(height: 8),
                                    Text(
                                      l10n.emptyCampsAdminHint,
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: muted,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                  const SizedBox(height: 16),
                                  FilledButton.icon(
                                    onPressed: () => _showJoinDialog(context),
                                    icon: const Icon(Icons.qr_code_2_rounded),
                                    label: Text(s.joinWithCode),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                }

                return Column(
                  children: [
                    // Compact Inline Header (No fixed AppBar!)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.campsShownCount(visibleCamps.length),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: muted,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  pageTitle,
                                  style:
                                      theme.textTheme.headlineSmall?.copyWith(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.4,
                                    height: 1.15,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (pastCount > 0)
                            Material(
                              color: Colors.transparent,
                              child: InkWell(
                                key: const Key('toggle_past_camps_btn'),
                                borderRadius:
                                    BorderRadius.circular(AppTheme.radiusSmall),
                                onTap: () => setState(
                                    () => _showPastCamps = !_showPastCamps),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _showPastCamps
                                        ? primary.withValues(alpha: 0.14)
                                        : AppTheme.surfaceColor(context),
                                    borderRadius: BorderRadius.circular(
                                      AppTheme.radiusSmall,
                                    ),
                                    border: Border.all(
                                      color: _showPastCamps ? primary : border,
                                    ),
                                  ),
                                  child: Text(
                                    l10n.pastCampsChip(
                                      _showPastCamps ? '✓ ' : '+ ',
                                      pastCount,
                                    ),
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: _showPastCamps ? primary : muted,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (pendingRequests.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 2, 14, 6),
                        child: Container(
                          key: const Key('camps_pending_banner'),
                          decoration: AppTheme.cardDecoration(
                            context,
                            radius: AppTheme.radiusControl,
                            color: AppTheme.amber.withValues(alpha: 0.11),
                            borderColor: AppTheme.amber.withValues(alpha: 0.45),
                            elevated: false,
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () {
                                if (pendingCountByCampId.length == 1) {
                                  context.push(
                                    '/camps/${pendingCountByCampId.keys.first}',
                                  );
                                } else {
                                  context.go('/settings');
                                }
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 9,
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 28,
                                      height: 28,
                                      decoration: BoxDecoration(
                                        color: AppTheme.amber
                                            .withValues(alpha: 0.20),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Icon(
                                        Icons.how_to_reg_rounded,
                                        color: AppTheme.amber,
                                        size: 16,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        l10n.pendingInstructorsBanner(
                                          pendingRequests.length,
                                        ),
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    const Icon(
                                      Icons.chevron_right_rounded,
                                      color: AppTheme.amber,
                                      size: 19,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    Expanded(
                      child: visibleCamps.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  24,
                                  12,
                                  24,
                                  AppTheme.floatingDockClearance + 24,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.all(22),
                                  decoration: AppTheme.cardDecoration(context),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.history_rounded,
                                        size: 48,
                                        color: muted,
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        l10n.noActiveOrUpcomingCamps,
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                                fontWeight: FontWeight.w700),
                                        textAlign: TextAlign.center,
                                      ),
                                      const SizedBox(height: 12),
                                      OutlinedButton.icon(
                                        onPressed: () => setState(
                                            () => _showPastCamps = true),
                                        icon: const Icon(
                                            Icons.visibility_outlined),
                                        label: Text(
                                          l10n.showPastCampsBtn(pastCount),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(
                                14,
                                8,
                                14,
                                AppTheme.floatingDockClearance + 82,
                              ),
                              itemCount: visibleCamps.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, idx) {
                                final camp = visibleCamps[idx];
                                final timeState =
                                    CampLogic.classifyCampTime(camp);
                                final (badgeLabel, badgeColor) =
                                    _statusBadge(camp, timeState, s);
                                final isSelectedActive =
                                    activeCampId == camp.id;
                                final canManageCamp = camp.isManagedBy(user);
                                final pendingForCamp =
                                    pendingCountByCampId[camp.id] ?? 0;
                                final cover = kCampCoverImages[camp.campType];
                                final typeColor =
                                    AppTheme.colorForCampType(camp.campType);

                                return Container(
                                  decoration: AppTheme.cardDecoration(
                                    context,
                                    borderColor: isSelectedActive
                                        ? primary
                                        : (pendingForCamp > 0
                                            ? AppTheme.amber
                                                .withValues(alpha: 0.55)
                                            : border),
                                    borderWidth:
                                        (isSelectedActive || pendingForCamp > 0)
                                            ? 1.6
                                            : 1.0,
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      key: Key('camp_card_${camp.id}'),
                                      onTap: () =>
                                          context.push('/camps/${camp.id}'),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          SizedBox(
                                            height: 118,
                                            child: Stack(
                                              fit: StackFit.expand,
                                              children: [
                                                if (cover != null)
                                                  Image.asset(
                                                    cover,
                                                    fit: BoxFit.cover,
                                                    errorBuilder:
                                                        (_, __, ___) =>
                                                            Container(
                                                                color:
                                                                    typeColor),
                                                  )
                                                else
                                                  Container(color: typeColor),
                                                Container(
                                                  decoration: BoxDecoration(
                                                    gradient: LinearGradient(
                                                      begin:
                                                          Alignment.topCenter,
                                                      end: Alignment
                                                          .bottomCenter,
                                                      colors: [
                                                        Colors.black.withValues(
                                                            alpha: 0.14),
                                                        Colors.black.withValues(
                                                            alpha: 0.78),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                                Positioned(
                                                  top: 10,
                                                  left: 12,
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Container(
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                          horizontal: 8,
                                                          vertical: 4,
                                                        ),
                                                        decoration:
                                                            BoxDecoration(
                                                          color: Colors.black
                                                              .withValues(
                                                                  alpha: 0.45),
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(7),
                                                        ),
                                                        child: Text(
                                                          campTypeDisplayLabel(
                                                            camp.campType,
                                                            l10n,
                                                          ),
                                                          style:
                                                              const TextStyle(
                                                            fontSize: 11,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                            color: Colors.white,
                                                          ),
                                                        ),
                                                      ),
                                                      if (!isAdmin &&
                                                          canManageCamp) ...[
                                                        const SizedBox(
                                                            width: 6),
                                                        Container(
                                                          padding:
                                                              const EdgeInsets
                                                                  .symmetric(
                                                            horizontal: 7,
                                                            vertical: 4,
                                                          ),
                                                          decoration:
                                                              BoxDecoration(
                                                            color: Colors.black
                                                                .withValues(
                                                                    alpha:
                                                                        0.58),
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                                        7),
                                                          ),
                                                          child: Text(
                                                            l10n.roleManagerBadge,
                                                            style:
                                                                const TextStyle(
                                                              fontSize: 10,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w800,
                                                              color:
                                                                  Colors.white,
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ],
                                                  ),
                                                ),
                                                Positioned(
                                                  top: 10,
                                                  right: 12,
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      if (pendingForCamp > 0) ...[
                                                        Container(
                                                          key: Key(
                                                            'camp_pending_pill_${camp.id}',
                                                          ),
                                                          padding:
                                                              const EdgeInsets
                                                                  .symmetric(
                                                            horizontal: 7,
                                                            vertical: 4,
                                                          ),
                                                          decoration:
                                                              BoxDecoration(
                                                            color:
                                                                AppTheme.amber,
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                                        7),
                                                          ),
                                                          child: Row(
                                                            mainAxisSize:
                                                                MainAxisSize
                                                                    .min,
                                                            children: [
                                                              const Icon(
                                                                Icons
                                                                    .hourglass_top_rounded,
                                                                size: 11,
                                                                color: Colors
                                                                    .white,
                                                              ),
                                                              const SizedBox(
                                                                  width: 3),
                                                              Text(
                                                                l10n.campPendingCountBadge(
                                                                  pendingForCamp,
                                                                ),
                                                                style:
                                                                    const TextStyle(
                                                                  fontSize:
                                                                      10.5,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w800,
                                                                  color: Colors
                                                                      .white,
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                            width: 6),
                                                      ],
                                                      Container(
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                          horizontal: 8,
                                                          vertical: 4,
                                                        ),
                                                        decoration:
                                                            BoxDecoration(
                                                          color: badgeColor,
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(7),
                                                        ),
                                                        child: Text(
                                                          badgeLabel,
                                                          style:
                                                              const TextStyle(
                                                            fontSize: 10.5,
                                                            fontWeight:
                                                                FontWeight.w800,
                                                            color: Colors.white,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                Positioned(
                                                  left: 12,
                                                  right: 12,
                                                  bottom: 10,
                                                  child: Text(
                                                    camp.name,
                                                    style: const TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 16.5,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      letterSpacing: -0.2,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Padding(
                                            padding: const EdgeInsets.fromLTRB(
                                                12, 9, 10, 9),
                                            child: Row(
                                              children: [
                                                Icon(
                                                  Icons.calendar_today_outlined,
                                                  size: 14,
                                                  color: muted,
                                                ),
                                                const SizedBox(width: 6),
                                                Expanded(
                                                  child: Text(
                                                    camp.skiDays.isEmpty
                                                        ? camp.campCode
                                                        : '${camp.skiDays.first} → ${camp.skiDays.last}',
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: muted,
                                                    ),
                                                  ),
                                                ),
                                                if (canManageCamp &&
                                                    camp.joinCode
                                                        .isNotEmpty) ...[
                                                  const SizedBox(width: 4),
                                                  Flexible(
                                                    child: Builder(
                                                      builder: (_) {
                                                        final isRevealed =
                                                            _revealedCodeCampIds
                                                                .contains(
                                                                    camp.id);
                                                        return Container(
                                                          constraints:
                                                              const BoxConstraints(
                                                            maxWidth: 124,
                                                          ),
                                                          decoration:
                                                              BoxDecoration(
                                                            color: primary
                                                                .withValues(
                                                                    alpha: 0.11),
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(8),
                                                          ),
                                                          child: Row(
                                                            mainAxisSize:
                                                                MainAxisSize.min,
                                                            children: [
                                                              Flexible(
                                                                child: InkWell(
                                                                  key: Key(
                                                                    'copy_camp_card_code_${camp.id}',
                                                                  ),
                                                                  borderRadius:
                                                                      const BorderRadius.horizontal(
                                                                    left: Radius
                                                                        .circular(
                                                                            8),
                                                                  ),
                                                                  onTap: () {
                                                                    Clipboard
                                                                        .setData(
                                                                      ClipboardData(
                                                                        text: camp
                                                                            .joinCode,
                                                                      ),
                                                                    );
                                                                    ScaffoldMessenger.of(
                                                                            context)
                                                                        .showSnackBar(
                                                                      SnackBar(
                                                                        behavior:
                                                                            SnackBarBehavior
                                                                                .floating,
                                                                        margin: const EdgeInsets
                                                                            .fromLTRB(
                                                                          16,
                                                                          0,
                                                                          16,
                                                                          AppTheme.floatingDockClearance +
                                                                              12,
                                                                        ),
                                                                        content:
                                                                            Text(
                                                                          l10n.codeCopiedHiddenSnack,
                                                                        ),
                                                                      ),
                                                                    );
                                                                  },
                                                                  child: Padding(
                                                                    padding:
                                                                        const EdgeInsets
                                                                            .fromLTRB(
                                                                      5,
                                                                      4,
                                                                      3,
                                                                      4,
                                                                    ),
                                                                    child: Row(
                                                                      mainAxisSize:
                                                                          MainAxisSize
                                                                              .min,
                                                                      children: [
                                                                        Icon(
                                                                          Icons
                                                                              .key_rounded,
                                                                          size:
                                                                              12,
                                                                          color:
                                                                              primary,
                                                                        ),
                                                                        const SizedBox(
                                                                          width:
                                                                              3,
                                                                        ),
                                                                        Flexible(
                                                                          child:
                                                                              Text(
                                                                            isRevealed
                                                                                ? camp.joinCode
                                                                                : '••••••',
                                                                            key: Key(
                                                                              'camp_card_code_text_${camp.id}',
                                                                            ),
                                                                            maxLines:
                                                                                1,
                                                                            overflow:
                                                                                TextOverflow.ellipsis,
                                                                            style:
                                                                                TextStyle(
                                                                              fontSize:
                                                                                  11,
                                                                              fontWeight:
                                                                                  FontWeight.w800,
                                                                              color:
                                                                                  primary,
                                                                            ),
                                                                          ),
                                                                        ),
                                                                      ],
                                                                    ),
                                                                  ),
                                                                ),
                                                              ),
                                                              InkWell(
                                                                key: Key(
                                                                  'toggle_camp_card_code_${camp.id}',
                                                                ),
                                                                borderRadius:
                                                                    const BorderRadius.horizontal(
                                                                  right: Radius
                                                                      .circular(
                                                                          8),
                                                                ),
                                                                onTap: () {
                                                                  setState(() {
                                                                    if (isRevealed) {
                                                                      _revealedCodeCampIds
                                                                          .remove(
                                                                              camp.id);
                                                                    } else {
                                                                      _revealedCodeCampIds
                                                                          .add(
                                                                              camp.id);
                                                                    }
                                                                  });
                                                                },
                                                                child: Tooltip(
                                                                  message: isRevealed
                                                                      ? l10n
                                                                          .hideCodeTooltip
                                                                      : l10n
                                                                          .showCodeTooltip,
                                                                  child: Padding(
                                                                    padding:
                                                                        const EdgeInsets
                                                                            .fromLTRB(
                                                                      3,
                                                                      4,
                                                                      5,
                                                                      4,
                                                                    ),
                                                                    child: Icon(
                                                                      isRevealed
                                                                          ? Icons
                                                                              .visibility_off_outlined
                                                                          : Icons
                                                                              .visibility_outlined,
                                                                      size: 13.5,
                                                                      color:
                                                                          primary,
                                                                    ),
                                                                  ),
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                        );
                                                      },
                                                    ),
                                                  ),
                                                  const SizedBox(width: 6),
                                                ],
                                                Material(
                                                  color: isSelectedActive
                                                      ? primary.withValues(
                                                          alpha: 0.12)
                                                      : surfaceAlt,
                                                  borderRadius:
                                                      BorderRadius.circular(9),
                                                  child: InkWell(
                                                    key: Key(
                                                        'open_group_quick_${camp.id}'),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            9),
                                                    onTap: () async {
                                                      await selectActiveCamp(
                                                          ref, camp);
                                                      if (context.mounted) {
                                                        context.go('/group');
                                                      }
                                                    },
                                                    child: Padding(
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                        horizontal: 10,
                                                        vertical: 7,
                                                      ),
                                                      child: Text(
                                                        isSelectedActive
                                                            ? l10n.campActiveCheckBadge
                                                            : l10n.tabGroup,
                                                        style: TextStyle(
                                                          fontSize: 11.5,
                                                          fontWeight:
                                                              FontWeight.w800,
                                                          color: isSelectedActive
                                                              ? primary
                                                              : theme
                                                                  .colorScheme
                                                                  .onSurface,
                                                        ),
                                                      ),
                                                    ),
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
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
          // Scrim behind the expanded FAB so tapping anywhere dismisses it cleanly
          if (_fabExpanded)
            Positioned.fill(
              child: GestureDetector(
                onTap: () => setState(() => _fabExpanded = false),
                child: Container(
                  color: Colors.black.withValues(alpha: 0.35),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
