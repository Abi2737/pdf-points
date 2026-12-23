import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/logic/camp_logic.dart';
import '../../domain/models/camp_models.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/pending_activation_screen.dart';
import '../../features/auth/select_camp_screen.dart';
import '../../features/camps/camp_detail_screen.dart';
import '../../features/group/group_screen.dart';
import '../../features/map/map_alerts_screen.dart';
import '../../features/settings/manage_users_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../auth/biometric_controller.dart';
import '../providers/app_providers.dart';
import '../providers/tracking_controller.dart';
import '../theme/app_theme.dart';
import 'modal_back_observer.dart';

/// Injectable browser modal history bridge (overridable in widget tests).
final modalHistoryBridgeProvider = Provider<ModalHistoryBridge>(
  (ref) => const PlatformModalHistoryBridge(),
);

class _RouterRefreshNotifier extends ChangeNotifier {
  _RouterRefreshNotifier(Ref ref) {
    ref.listen(currentUserProvider, (_, __) => notifyListeners());
    ref.listen(isDemoModeProvider, (_, __) => notifyListeners());
    ref.listen(biometricControllerProvider, (_, __) => notifyListeners());
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier(ref);
  final modalCoordinator = ModalBackCoordinator(
    bridge: ref.watch(modalHistoryBridgeProvider),
  );
  ref.onDispose(() {
    refreshNotifier.dispose();
    modalCoordinator.dispose();
  });

  return GoRouter(
    initialLocation: '/login',
    refreshListenable: refreshNotifier,
    observers: [modalCoordinator.createObserver()],
    redirect: (context, state) {
      final isDemo = ref.read(isDemoModeProvider);
      final user = ref.read(currentUserProvider).valueOrNull;
      final biometric = ref.read(biometricControllerProvider);
      final loggedIn = isDemo || user != null;
      final loc = state.matchedLocation;

      if (!loggedIn) {
        return loc == '/login' ? null : '/login';
      }

      if (biometric.isLockedFor(user?.uid)) {
        return loc == '/login' ? null : '/login';
      }

      final isPendingOrBlocked = !isDemo &&
          user != null &&
          (user.blocked ||
              user.deactivated ||
              (!user.active && user.role != UserRole.admin));
      if (isPendingOrBlocked) {
        return loc == '/pending' ? null : '/pending';
      }

      if (loc == '/login' || loc == '/pending' || loc == '/home') {
        final activeId = ref.read(activeCampIdProvider);
        return (activeId != null && activeId.isNotEmpty) ? '/group' : '/camps';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/pending',
        builder: (context, state) => const PendingActivationScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return _InstructorShellScaffold(navigationShell: navigationShell);
        },
        branches: [
          // Tab 0: Grupa Mea (active camp point-logging screen)
          StatefulShellBranch(
            observers: [modalCoordinator.createObserver()],
            routes: [
              GoRoute(
                path: '/group',
                builder: (context, state) => const _GroupTabRoot(),
              ),
            ],
          ),
          // Tab 1: Tabere (enrolled camps or all camps for Admin + Camp Details)
          StatefulShellBranch(
            observers: [modalCoordinator.createObserver()],
            routes: [
              GoRoute(
                path: '/camps',
                builder: (context, state) => const SelectCampScreen(),
                routes: [
                  GoRoute(
                    path: ':campId',
                    builder: (context, state) => CampDetailScreen(
                      campId: state.pathParameters['campId']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          // Tab 2: Hartă & GPX (in-camp or Solo Mode)
          StatefulShellBranch(
            observers: [modalCoordinator.createObserver()],
            routes: [
              GoRoute(
                path: '/map',
                builder: (context, state) => const MapAlertsScreen(),
              ),
            ],
          ),
          // Tab 3: Setări
          StatefulShellBranch(
            observers: [modalCoordinator.createObserver()],
            routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsScreen(),
                routes: [
                  GoRoute(
                    path: 'users',
                    builder: (context, state) => const ManageUsersScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

/// Renders GroupScreen when an active camp is selected, or a clean prompt to pick a camp.
class _GroupTabRoot extends ConsumerWidget {
  const _GroupTabRoot();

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

class _InstructorShellScaffold extends ConsumerStatefulWidget {
  final StatefulNavigationShell navigationShell;

  const _InstructorShellScaffold({required this.navigationShell});

  @override
  ConsumerState<_InstructorShellScaffold> createState() =>
      _InstructorShellScaffoldState();
}

class _InstructorShellScaffoldState
    extends ConsumerState<_InstructorShellScaffold> {
  String? _autoResolvedUid;
  bool _resolving = false;

  Future<void> _tryAutoSelectCamp(String uid, List<Camp> camps) async {
    if (_autoResolvedUid == uid || _resolving) return;
    _resolving = true;
    try {
      // If a camp was already explicitly selected in this session, keep it.
      final currentActive = ref.read(activeCampIdProvider);
      if (currentActive != null && currentActive.isNotEmpty) {
        _autoResolvedUid = uid;
        return;
      }

      final savedId = await loadPersistedCampId();
      if (!mounted) return;

      final autoId = CampLogic.resolveAutoActiveCampId(
        camps,
        savedCampId: savedId,
      );
      _autoResolvedUid = uid;

      if (autoId != null) {
        final match = camps.firstWhere((c) => c.id == autoId);
        await selectActiveCamp(ref, match);
        if (mounted && widget.navigationShell.currentIndex != 0) {
          widget.navigationShell.goBranch(0);
        }
      }
    } finally {
      _resolving = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider).valueOrNull;
    final campsAsync = ref.watch(enrolledCampsProvider);
    final activeCampId = ref.watch(activeCampIdProvider);
    final hasCamp = activeCampId != null && activeCampId.isNotEmpty;
    final bundle = ref.watch(activeCampBundleProvider).valueOrNull;
    final tracking = ref.watch(trackingControllerProvider);
    final openAlertsCount =
        bundle?.alerts.where((a) => a.status == 'open').length ?? 0;
    final pendingRequestsCount =
        ref.watch(visiblePendingRequestsProvider).valueOrNull?.length ?? 0;

    // Trigger automatic active camp selection once per signed-in session
    if (user != null &&
        _autoResolvedUid != user.uid &&
        !_resolving &&
        campsAsync.hasValue) {
      final camps = campsAsync.value ?? const [];
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _tryAutoSelectCamp(user.uid, camps);
      });
    }

    Widget mapIcon(IconData icon, Color color) {
      final iconWidget = Icon(icon, size: 21, color: color);
      if (hasCamp && openAlertsCount > 0) {
        return Badge(
          backgroundColor: AppTheme.crimson,
          label: Text('$openAlertsCount'),
          child: iconWidget,
        );
      }
      if (tracking.isRecordingGpx) {
        return Badge(
          backgroundColor: AppTheme.crimson,
          smallSize: 8,
          child: iconWidget,
        );
      }
      return iconWidget;
    }

    Widget settingsIcon(IconData icon, Color color) {
      final iconWidget = Icon(icon, size: 21, color: color);
      if (pendingRequestsCount > 0) {
        return Badge(
          key: const Key('pending_requests_nav_badge'),
          backgroundColor: AppTheme.amber,
          textColor: Colors.white,
          label: Text(
            pendingRequestsCount > 99 ? '99+' : '$pendingRequestsCount',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          child: iconWidget,
        );
      }
      return iconWidget;
    }

    final l10n = ref.watch(l10nProvider);
    final items = [
      _DockNavItem(
        label: l10n.tabGroup,
        iconBuilder: (active, color) => Icon(
          active ? Icons.groups_rounded : Icons.groups_outlined,
          size: 21,
          color: color,
        ),
      ),
      _DockNavItem(
        label: l10n.tabCamps,
        iconBuilder: (active, color) => Icon(
          active ? Icons.terrain_rounded : Icons.terrain_outlined,
          size: 21,
          color: color,
        ),
      ),
      _DockNavItem(
        label: l10n.tabMap,
        iconBuilder: (active, color) => mapIcon(
          active ? Icons.map_rounded : Icons.map_outlined,
          color,
        ),
      ),
      _DockNavItem(
        label: l10n.tabSettings,
        iconBuilder: (active, color) => settingsIcon(
          active ? Icons.settings_rounded : Icons.settings_outlined,
          color,
        ),
      ),
    ];

    return Scaffold(
      extendBody: true,
      body: widget.navigationShell,
      bottomNavigationBar: _FloatingGlassDock(
        selectedIndex: widget.navigationShell.currentIndex,
        items: items,
        onSelected: (idx) {
          widget.navigationShell.goBranch(
            idx,
            initialLocation: idx == widget.navigationShell.currentIndex,
          );
        },
      ),
    );
  }
}

class _DockNavItem {
  final String label;
  final Widget Function(bool active, Color color) iconBuilder;

  const _DockNavItem({
    required this.label,
    required this.iconBuilder,
  });
}

class _FloatingGlassDock extends StatelessWidget {
  final int selectedIndex;
  final List<_DockNavItem> items;
  final ValueChanged<int> onSelected;

  const _FloatingGlassDock({
    required this.selectedIndex,
    required this.items,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeColor = AppTheme.accentPrimary(context);
    final inactiveColor = isDark
        ? const Color(0xFF7E9C9A)
        : const Color(0xFF6B8280);
    final dockBg = isDark
        ? const Color(0xEB152323)
        : const Color(0xEAFFFFFF);
    final dockBorder = isDark
        ? const Color(0x1EFFFFFF)
        : const Color(0x1F194D49);
    final activeFill = activeColor.withValues(alpha: isDark ? 0.16 : 0.11);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Container(
              key: const Key('floating_nav_dock'),
              height: AppTheme.floatingDockHeight,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppTheme.radiusDock),
                boxShadow: [
                  BoxShadow(
                    color: isDark
                        ? const Color(0x66000000)
                        : const Color(0x220F2D2A),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppTheme.radiusDock),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                    decoration: BoxDecoration(
                      color: dockBg,
                      borderRadius: BorderRadius.circular(AppTheme.radiusDock),
                      border: Border.all(color: dockBorder),
                    ),
                    child: Row(
                      children: List.generate(items.length, (idx) {
                        final item = items[idx];
                        final active = idx == selectedIndex;
                        final fg = active ? activeColor : inactiveColor;
                        return Expanded(
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              key: Key('nav_tab_$idx'),
                              onTap: () => onSelected(idx),
                              borderRadius: BorderRadius.circular(11),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                curve: Curves.easeOutCubic,
                                height: double.infinity,
                                decoration: BoxDecoration(
                                  color: active ? activeFill : Colors.transparent,
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    item.iconBuilder(active, fg),
                                    const SizedBox(height: 2),
                                    Text(
                                      item.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        height: 1.1,
                                        fontWeight: active
                                            ? FontWeight.w800
                                            : FontWeight.w600,
                                        color: fg,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
