import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/models/camp_models.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/pending_activation_screen.dart';
import '../../features/auth/select_camp_screen.dart';
import '../../features/group/group_screen.dart';
import '../../features/map/map_alerts_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../providers/app_providers.dart';
import '../providers/tracking_controller.dart';

class _RouterRefreshNotifier extends ChangeNotifier {
  _RouterRefreshNotifier(Ref ref) {
    ref.listen(currentUserProvider, (_, __) => notifyListeners());
    ref.listen(isDemoModeProvider, (_, __) => notifyListeners());
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier(ref);
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    initialLocation: '/login',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final isDemo = ref.read(isDemoModeProvider);
      final user = ref.read(currentUserProvider).valueOrNull;
      final loggedIn = isDemo || user != null;
      final loc = state.matchedLocation;

      if (!loggedIn) {
        return loc == '/login' ? null : '/login';
      }

      final isPending = !isDemo &&
          user != null &&
          !user.active &&
          user.role != UserRole.admin;
      if (isPending) {
        return loc == '/pending' ? null : '/pending';
      }

      if (loc == '/login' || loc == '/pending' || loc == '/camps' || loc == '/group') {
        return '/home';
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
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const _HomeOrGroupTab(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/map',
                builder: (context, state) => const MapAlertsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

/// Renders the Camps Home screen when no camp is selected, or My Group when inside a camp,
/// keeping the 3-tab Bottom Navigation Bar permanently visible on both.
class _HomeOrGroupTab extends ConsumerWidget {
  const _HomeOrGroupTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeCampId = ref.watch(activeCampIdProvider);
    if (activeCampId == null || activeCampId.isEmpty) {
      return const SelectCampScreen();
    }
    return const GroupScreen();
  }
}

class _InstructorShellScaffold extends ConsumerWidget {
  final StatefulNavigationShell navigationShell;

  const _InstructorShellScaffold({required this.navigationShell});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final activeCampId = ref.watch(activeCampIdProvider);
    final hasCamp = activeCampId != null && activeCampId.isNotEmpty;
    final bundle = ref.watch(activeCampBundleProvider).valueOrNull;
    final tracking = ref.watch(trackingControllerProvider);
    final openAlertsCount =
        bundle?.alerts.where((a) => a.status == 'open').length ?? 0;

    Widget mapIcon(IconData icon) {
      if (hasCamp && openAlertsCount > 0) {
        return Badge(
          label: Text('$openAlertsCount'),
          child: Icon(icon),
        );
      }
      if (tracking.isRecordingGpx) {
        return Badge(
          backgroundColor: const Color(0xFFC23B22),
          smallSize: 9,
          child: Icon(icon),
        );
      }
      return Icon(icon);
    }

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (idx) {
          navigationShell.goBranch(
            idx,
            initialLocation: idx == navigationShell.currentIndex,
          );
        },
        destinations: [
          NavigationDestination(
            icon: Icon(hasCamp ? Icons.groups_outlined : Icons.terrain_outlined),
            selectedIcon: Icon(hasCamp ? Icons.groups : Icons.terrain),
            label: hasCamp ? s.tabGroup : (s.isRo ? 'Tabere' : 'Camps'),
          ),
          NavigationDestination(
            icon: mapIcon(Icons.map_outlined),
            selectedIcon: mapIcon(Icons.map),
            label: s.tabMap,
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            selectedIcon: const Icon(Icons.settings),
            label: s.tabSettings,
          ),
        ],
      ),
    );
  }
}
