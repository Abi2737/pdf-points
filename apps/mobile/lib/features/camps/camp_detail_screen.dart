import 'package:flutter/material.dart';
import 'package:flutter_core_ui/flutter_core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_skeletons.dart';
import '../../domain/logic/camp_logic.dart';
import '../../domain/models/camp_models.dart';
import '../group/controllers/group_manage_actions.dart';
import 'pending_requests_widgets.dart';
import 'sheets/edit_camp_sheet.dart';
import 'sheets/manage_instructors_sheet.dart';
import 'sheets/manage_managers_sheet.dart';
import 'widgets/camp_bento_stats.dart';
import 'widgets/camp_detail_header.dart';
import 'widgets/camp_groups_section.dart';
import 'widgets/camp_info_card.dart';
import 'widgets/camp_staff_section.dart';

class CampDetailScreen extends ConsumerStatefulWidget {
  final String campId;

  const CampDetailScreen({super.key, required this.campId});

  @override
  ConsumerState<CampDetailScreen> createState() => _CampDetailScreenState();
}

class _CampDetailScreenState extends ConsumerState<CampDetailScreen> {
  Future<void> _callPhone(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone.trim());
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = ref.watch(l10nProvider);
    final user = ref.watch(currentUserProvider).valueOrNull;
    final bundleAsync = ref.watch(campCoreBundleByIdProvider(widget.campId));
    final allPendingRequests =
        ref.watch(visiblePendingRequestsProvider).valueOrNull ??
            const <AppUser>[];
    final usersMap =
        ref.watch(allUsersMapProvider).valueOrNull ?? const <String, AppUser>{};

    return bundleAsync.when(
      loading: () => const Scaffold(
        body: SafeArea(bottom: false, child: CampDetailSkeleton()),
      ),
      error: (err, _) => Scaffold(
        body: SafeArea(
          child: CenteredInfoMessage(
            icon: Icons.error_outline_rounded,
            iconColor: AppTheme.crimson,
            message: '$err',
          ),
        ),
      ),
      data: (bundle) {
        if (bundle == null) {
          return Scaffold(
            body: SafeArea(
              child: CenteredInfoMessage(
                icon: Icons.terrain_outlined,
                message: l10n.campNotFound,
              ),
            ),
          );
        }

        final camp = bundle.camp;
        final canManage = camp.isManagedBy(user);
        final timeState = CampLogic.classifyCampTime(camp);
        final students =
            bundle.participants.where((p) => !p.isInstructor).toList();
        final campInstructors =
            bundle.participants.where((p) => p.isInstructor).toList();
        final unassigned = students
            .where((p) => p.currentGroupId == null || p.currentGroupId!.isEmpty)
            .toList();
        final campPending = canManage && user != null
            ? allPendingRequests
                .where((u) => u.requestedCampId == camp.id)
                .toList()
            : const <AppUser>[];

        return Scaffold(
          body: ResponsiveContentContainer(
            maxWidth: ScreenBreakpoints.feedMaxWidth,
            child: ListView(
              padding: EdgeInsets.only(
                bottom: AppTheme.dockClearance(context, extra: 28),
              ),
            children: [
              CampDetailHeader(
                camp: camp,
                timeState: timeState,
                canManage: canManage && user != null,
                l10n: l10n,
                onEdit: (canManage && user != null)
                    ? () => showEditCampSheet(
                          context,
                          ref,
                          camp: camp,
                          adminUser: user,
                        )
                    : null,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CampBentoStats(
                      studentCount: students.length,
                      groupCount: bundle.groups.length,
                      cardCount: bundle.cards.length,
                      l10n: l10n,
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      key: const Key('open_camp_in_group_btn'),
                      onPressed: () async {
                        await selectActiveCamp(ref, camp);
                        if (context.mounted) {
                          context.go('/group');
                        }
                      },
                      icon: const Icon(Icons.groups_rounded),
                      label: Text(l10n.openInMyGroupBtn),
                    ),
                    const SizedBox(height: 12),
                    if (campPending.isNotEmpty && user != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: PendingRequestsCard(
                          key: const Key('camp_pending_requests_section'),
                          requests: campPending,
                          actor: user,
                          showCampChip: false,
                          titleOverride: l10n.campPendingInstructorsTitle(
                            campPending.length,
                          ),
                          subtitleOverride: l10n.campPendingInstructorsSubtitle,
                        ),
                      ),
                    CampInfoCard(
                      camp: camp,
                      canManage: canManage,
                      l10n: l10n,
                    ),
                    const SizedBox(height: 14),
                    CampGroupsSection(
                      groups: bundle.groups,
                      students: students,
                      unassigned: unassigned,
                      usersMap: usersMap,
                      currentUser: user,
                      l10n: l10n,
                      onCallPhone: _callPhone,
                      canManageGroups:
                          canManage && !camp.isLocked && user != null,
                      onRenameGroup:
                          (canManage && !camp.isLocked && user != null)
                              ? (grp) => showRenameGroupDialog(
                                    context: context,
                                    ref: ref,
                                    campId: camp.id,
                                    group: grp,
                                    actor: user,
                                    l10n: l10n,
                                  )
                              : null,
                      onDeleteGroup:
                          (canManage && !camp.isLocked && user != null)
                              ? (grp, count) => confirmAndDeleteGroup(
                                    context: context,
                                    ref: ref,
                                    campId: camp.id,
                                    group: grp,
                                    studentCount: count,
                                    actor: user,
                                    l10n: l10n,
                                  )
                              : null,
                    ),
                    const SizedBox(height: 14),
                    CampStaffSection(
                      camp: camp,
                      campInstructors: campInstructors,
                      usersMap: usersMap,
                      currentUser: user,
                      canManage: canManage,
                      l10n: l10n,
                      onManageManagers: (canManage && user != null)
                          ? () => showManageCampManagersSheet(
                                context,
                                ref,
                                camp: camp,
                                actor: user,
                              )
                          : null,
                      onManageInstructors: (canManage && user != null)
                          ? () => showManageCampInstructorsSheet(
                                context,
                                ref,
                                camp: camp,
                                adminUser: user,
                              )
                          : null,
                      onCallPhone: _callPhone,
                    ),
                  ],
                ),
              ),
            ],
          ),
          ),
        );
      },
    );
  }
}
