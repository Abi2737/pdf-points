import 'package:flutter/material.dart';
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
    final primary = AppTheme.accentPrimary(context);

    return Scaffold(
      body: SafeArea(
        bottom: false,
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
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    24,
                    12,
                    24,
                    AppTheme.floatingDockClearance + 16,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 380),
                    child: Container(
                      padding: const EdgeInsets.all(22),
                      decoration: AppTheme.cardDecoration(context),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              Icons.groups_rounded,
                              size: 32,
                              color: primary,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            l10n.noActiveCampTitle,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            l10n.noActiveCampSubtitle,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 18),
                          if (nextCamp != null) ...[
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                onPressed: () => selectActiveCamp(ref, nextCamp),
                                icon: const Icon(Icons.play_arrow_rounded),
                                label: Text(l10n.openCampNamed(nextCamp.name)),
                              ),
                            ),
                            const SizedBox(height: 10),
                          ],
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: () => context.go('/camps'),
                              icon: const Icon(Icons.terrain_rounded),
                              label: Text(l10n.browseCamps),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
