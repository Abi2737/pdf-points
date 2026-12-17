import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/login_screen.dart';
import '../../features/auth/select_camp_screen.dart';
import '../../features/gpx/gpx_screen.dart';
import '../../features/group/group_screen.dart';
import '../../features/map/map_alerts_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../providers/app_providers.dart';

class _RouterRefreshNotifier extends ChangeNotifier {
  _RouterRefreshNotifier(Ref ref) {
    ref.listen(currentUserProvider, (_, __) => notifyListeners());
    ref.listen(isDemoModeProvider, (_, __) => notifyListeners());
    ref.listen(activeCampIdProvider, (_, __) => notifyListeners());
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
      final activeCampId = ref.read(activeCampIdProvider);
      final loc = state.matchedLocation;

      if (!loggedIn) {
        return loc == '/login' ? null : '/login';
      }

      if (activeCampId == null || activeCampId.isEmpty) {
        return loc == '/camps' ? null : '/camps';
      }

      if (loc == '/login' || loc == '/camps') {
        return '/group';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/camps',
        builder: (context, state) => const SelectCampScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return _InstructorShellScaffold(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/group',
                builder: (context, state) => const GroupScreen(),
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
                path: '/gpx',
                builder: (context, state) => const GpxScreen(),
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

class _InstructorShellScaffold extends ConsumerWidget {
  final StatefulNavigationShell navigationShell;

  const _InstructorShellScaffold({required this.navigationShell});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final bundle = ref.watch(activeCampBundleProvider).valueOrNull;
    final openAlertsCount =
        bundle?.alerts.where((a) => a.status == 'open').length ?? 0;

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
            icon: const Icon(Icons.groups_outlined),
            selectedIcon: const Icon(Icons.groups),
            label: s.tabGroup,
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: openAlertsCount > 0,
              label: Text('$openAlertsCount'),
              child: const Icon(Icons.map_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: openAlertsCount > 0,
              label: Text('$openAlertsCount'),
              child: const Icon(Icons.map),
            ),
            label: s.tabMap,
          ),
          NavigationDestination(
            icon: const Icon(Icons.route_outlined),
            selectedIcon: const Icon(Icons.route),
            label: s.tabGpx,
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
