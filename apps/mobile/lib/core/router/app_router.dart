import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/models/camp_models.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/pending_activation_screen.dart';
import '../../features/auth/select_camp_screen.dart';
import '../../features/camps/camp_detail_screen.dart';
import '../../features/map/map_alerts_screen.dart';
import '../../features/settings/gpx_history_screen.dart';
import '../../features/settings/lift_points_screen.dart';
import '../../features/settings/manage_users_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../auth/biometric_controller.dart';
import '../providers/app_providers.dart';
import 'modal_back_observer.dart';
import 'widgets/group_tab_root.dart';
import 'widgets/instructor_shell_scaffold.dart';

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
          return InstructorShellScaffold(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/group',
                builder: (context, state) => const GroupTabRoot(),
              ),
            ],
          ),
          StatefulShellBranch(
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
                routes: [
                  GoRoute(
                    path: 'users',
                    builder: (context, state) => const ManageUsersScreen(),
                  ),
                  GoRoute(
                    path: 'lift-points',
                    builder: (context, state) => const LiftPointsScreen(),
                  ),
                  GoRoute(
                    path: 'gpx-history',
                    builder: (context, state) => const GpxHistoryScreen(),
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
