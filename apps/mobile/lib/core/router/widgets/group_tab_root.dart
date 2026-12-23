import 'package:flutter/material.dart';
import 'package:flutter_core_ui/flutter_core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/logic/camp_logic.dart';
import '../../../features/group/group_screen.dart';
import '../../providers/app_providers.dart';
import '../../theme/app_theme.dart';

/// Renders [GroupScreen] when an active camp is selected, or a clean prompt to pick a camp.
class GroupTabRoot extends ConsumerWidget {
  const GroupTabRoot({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeCampId = ref.watch(activeCampIdProvider);
    if (activeCampId != null && activeCampId.isNotEmpty) {
      return const GroupScreen();
    }

    final l10n = ref.watch(l10nProvider);
    final camps = ref.watch(enrolledCampsProvider).valueOrNull ?? const [];
    final nonPast = camps
        .where((c) => CampLogic.classifyCampTime(c) != CampTimeState.past)
        .toList();
    final nextCamp = nonPast.isNotEmpty ? nonPast.first : null;
    final theme = Theme.of(context);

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
                child: CenteredInfoMessage(
                  icon: Icons.groups_rounded,
                  message: l10n.noActiveCampTitle,
                  subtitle: l10n.noActiveCampSubtitle,
                  maxWidth: 380,
                  padding: EdgeInsets.fromLTRB(
                    24,
                    12,
                    24,
                    AppTheme.dockClearance(context, extra: 16),
                  ),
                  buttonText: nextCamp != null
                      ? l10n.openCampNamed(nextCamp.name)
                      : l10n.browseCamps,
                  buttonIcon: nextCamp != null
                      ? Icons.play_arrow_rounded
                      : Icons.terrain_rounded,
                  onButtonPressed: nextCamp != null
                      ? () => selectActiveCamp(ref, nextCamp)
                      : () => context.go('/camps'),
                  secondaryButtonText:
                      nextCamp != null ? l10n.browseCamps : null,
                  secondaryButtonIcon:
                      nextCamp != null ? Icons.terrain_rounded : null,
                  onSecondaryButtonPressed:
                      nextCamp != null ? () => context.go('/camps') : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
