import 'package:flutter/material.dart';
import 'package:flutter_core_ui/flutter_core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_skeletons.dart';
import '../../domain/logic/camp_logic.dart';
import '../../domain/models/camp_models.dart';
import '../camps/camp_creation_sheets.dart';
import 'sheets/join_camp_code_sheet.dart';
import 'widgets/camp_card.dart';
import 'widgets/camps_fab_menu.dart';
import 'widgets/camps_state_widgets.dart';

class SelectCampScreen extends ConsumerStatefulWidget {
  const SelectCampScreen({super.key});

  @override
  ConsumerState<SelectCampScreen> createState() => _SelectCampScreenState();
}

class _SelectCampScreenState extends ConsumerState<SelectCampScreen> {
  bool _showPastCamps = false;
  bool _fabExpanded = false;

  @override
  Widget build(BuildContext context) {
    final l10n = ref.watch(l10nProvider);
    final user = ref.watch(currentUserProvider).valueOrNull;
    final campsAsync = ref.watch(enrolledCampsProvider);
    final pendingRequests =
        ref.watch(visiblePendingRequestsProvider).valueOrNull ??
            const <AppUser>[];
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
    final muted = AppTheme.mutedText(context);
    final border = AppTheme.subtleBorder(context);

    return Scaffold(
      floatingActionButton: CampsFabMenu(
        canCreate: canCreate && user != null,
        expanded: _fabExpanded,
        bottomPadding: AppTheme.fabBottomPadding(context),
        l10n: l10n,
        onToggleExpanded: () => setState(() => _fabExpanded = !_fabExpanded),
        onImportExcel: () {
          setState(() => _fabExpanded = false);
          showImportExcelCampsDialog(context, ref, creator: user!);
        },
        onCreateManual: () {
          setState(() => _fabExpanded = false);
          showCreateCampManuallySheet(context, ref, creator: user!);
        },
        onJoinWithCode: () {
          if (_fabExpanded) setState(() => _fabExpanded = false);
          showJoinCampCodeDialog(context, ref);
        },
      ),
      body: Stack(
        children: [
          SafeArea(
            bottom: false,
            child: campsAsync.when(
              loading: () => const CampsListSkeleton(),
              error: (err, _) => CenteredInfoMessage(
                icon: Icons.error_outline_rounded,
                iconColor: AppTheme.crimson,
                message: '$err',
              ),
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
                  return CampsEmptyView(
                    pageTitle: pageTitle,
                    canCreate: canCreate,
                    l10n: l10n,
                    onJoinWithCode: () => showJoinCampCodeDialog(context, ref),
                  );
                }

                return ResponsiveContentContainer(
                  maxWidth: ScreenBreakpoints.feedMaxWidth,
                  child: Column(
                    children: [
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
                      CampsPendingBanner(
                        pendingCount: pendingRequests.length,
                        l10n: l10n,
                        onTap: () {
                          if (pendingCountByCampId.length == 1) {
                            context.push(
                              '/camps/${pendingCountByCampId.keys.first}',
                            );
                          } else {
                            context.go('/settings');
                          }
                        },
                      ),
                    Expanded(
                      child: visibleCamps.isEmpty
                          ? CampsPastOnlyView(
                              pastCount: pastCount,
                              l10n: l10n,
                              onShowPastCamps: () =>
                                  setState(() => _showPastCamps = true),
                            )
                          : ListView.separated(
                              padding: EdgeInsets.fromLTRB(
                                14,
                                8,
                                14,
                                AppTheme.dockClearance(context, extra: 82),
                              ),
                              itemCount: visibleCamps.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, idx) {
                                final camp = visibleCamps[idx];
                                return CampCard(
                                  camp: camp,
                                  isAdmin: isAdmin,
                                  canManageCamp: camp.isManagedBy(user),
                                  pendingForCamp:
                                      pendingCountByCampId[camp.id] ?? 0,
                                  l10n: l10n,
                                  onTap: () =>
                                      context.push('/camps/${camp.id}'),
                                );
                              },
                            ),
                    ),
                  ],
                ),
                );
              },
            ),
          ),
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
