import 'package:flutter/material.dart';
import 'package:flutter_core_ui/flutter_core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/logic/camp_logic.dart';
import '../../../domain/logic/my_group_home_resolver.dart';
import '../../../domain/models/camp_models.dart';
import '../../../features/group/group_screen.dart';
import '../../../features/group/sheets/create_group_sheet.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../providers/app_providers.dart';
import '../../providers/my_group_home_provider.dart';
import '../../theme/app_theme.dart';
import 'my_group_live_picker.dart';

/// Renders [GroupScreen] when an active camp is selected; otherwise resolves
/// LIVE camps for the current instructor:
/// - 1 LIVE camp where they already have a group -> activates it automatically.
/// - 2+ LIVE camps where they have groups -> shows a LIVE group picker.
/// - LIVE camp(s) without a group -> prompts to create a group (2-step modal).
/// - No LIVE camp -> informs about the next upcoming camp & links to Camps tab.
class GroupTabRoot extends ConsumerStatefulWidget {
  const GroupTabRoot({super.key});

  @override
  ConsumerState<GroupTabRoot> createState() => _GroupTabRootState();
}

class _GroupTabRootState extends ConsumerState<GroupTabRoot> {
  String? _autoOpeningCampId;

  @override
  Widget build(BuildContext context) {
    final activeCampId = ref.watch(activeCampIdProvider);
    if (activeCampId != null && activeCampId.isNotEmpty) {
      _autoOpeningCampId = null;
      return const GroupScreen();
    }

    final l10n = ref.watch(l10nProvider);
    final user = ref.watch(currentUserProvider).valueOrNull;
    final homeAsync = ref.watch(myGroupHomeProvider);
    final theme = Theme.of(context);

    final home = homeAsync.valueOrNull;
    if (home != null &&
        home.kind == MyGroupHomeKind.openGroup &&
        home.myLiveGroups.isNotEmpty) {
      final targetCamp = home.myLiveGroups.first.camp;
      if (_autoOpeningCampId != targetCamp.id) {
        _autoOpeningCampId = targetCamp.id;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && (ref.read(activeCampIdProvider)?.isEmpty ?? true)) {
            selectActiveCamp(ref, targetCamp);
          }
        });
      }
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ResponsiveContentContainer(
          maxWidth: ScreenBreakpoints.feedMaxWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Text(
                  l10n.tabGroup,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
              ),
              Expanded(
                child: homeAsync.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, __) => CenteredInfoMessage(
                    icon: Icons.terrain_rounded,
                    message: l10n.myGroupNoLiveCampTitle,
                    subtitle: l10n.myGroupNoUpcomingSubtitle,
                    maxWidth: 380,
                    padding: EdgeInsets.fromLTRB(
                      24,
                      12,
                      24,
                      AppTheme.dockClearance(context, extra: 16),
                    ),
                    buttonText: l10n.browseCamps,
                    buttonIcon: Icons.terrain_rounded,
                    onButtonPressed: () => context.go('/camps'),
                  ),
                  data: (state) => _buildBody(
                    context: context,
                    state: state,
                    user: user,
                    l10n: l10n,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody({
    required BuildContext context,
    required MyGroupHomeState state,
    required AppUser? user,
    required AppLocalizations l10n,
  }) {
    final dockPadding = EdgeInsets.fromLTRB(
      24,
      12,
      24,
      AppTheme.dockClearance(context, extra: 16),
    );

    switch (state.kind) {
      case MyGroupHomeKind.openGroup:
        return const Center(child: CircularProgressIndicator());

      case MyGroupHomeKind.pickGroup:
        return MyGroupLivePicker(
          entries: state.myLiveGroups,
          l10n: l10n,
          onSelectCamp: (camp) => selectActiveCamp(ref, camp),
          onBrowseCamps: () => context.go('/camps'),
        );

      case MyGroupHomeKind.createGroup:
        final subtitle = state.defaultCamp != null
            ? l10n.myGroupCreateForCampSubtitle(state.defaultCamp!.name)
            : l10n.myGroupCreateMultiLiveSubtitle;
        return CenteredInfoMessage(
          key: const Key('my_group_create_prompt'),
          icon: Icons.group_add_rounded,
          message: l10n.myGroupNoGroupLiveTitle,
          subtitle: subtitle,
          maxWidth: 380,
          padding: dockPadding,
          buttonText: l10n.createMyGroup,
          buttonIcon: Icons.group_add_rounded,
          onButtonPressed: user == null
              ? null
              : () => CreateGroupSheet.showWithCampPicker(
                    context: context,
                    ref: ref,
                    camps: state.creatableLiveCamps,
                    user: user,
                    defaultCamp: state.defaultCamp,
                  ),
          secondaryButtonText: l10n.browseCamps,
          secondaryButtonIcon: Icons.terrain_rounded,
          onSecondaryButtonPressed: () => context.go('/camps'),
        );

      case MyGroupHomeKind.noLiveCamp:
        final upcoming = state.nextUpcomingCamp;
        final subtitle = upcoming != null
            ? l10n.myGroupNextCampSubtitle(
                upcoming.name,
                CampLogic.formatCampPeriod(upcoming.skiDays),
              )
            : l10n.myGroupNoUpcomingSubtitle;
        return CenteredInfoMessage(
          key: const Key('my_group_no_live_camp'),
          icon: Icons.event_available_rounded,
          message: l10n.myGroupNoLiveCampTitle,
          subtitle: subtitle,
          maxWidth: 380,
          padding: dockPadding,
          buttonText: l10n.browseCamps,
          buttonIcon: Icons.terrain_rounded,
          onButtonPressed: () => context.go('/camps'),
        );
    }
  }
}
