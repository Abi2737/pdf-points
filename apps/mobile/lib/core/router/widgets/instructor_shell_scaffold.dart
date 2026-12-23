import 'package:floating_app_snackbar/floating_app_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/logic/camp_logic.dart';
import '../../../domain/models/camp_models.dart';
import '../../providers/app_providers.dart';
import '../../providers/tracking_controller.dart';
import '../../theme/app_theme.dart';
import 'floating_glass_dock.dart';

class InstructorShellScaffold extends ConsumerStatefulWidget {
  final StatefulNavigationShell navigationShell;

  const InstructorShellScaffold({super.key, required this.navigationShell});

  @override
  ConsumerState<InstructorShellScaffold> createState() =>
      _InstructorShellScaffoldState();
}

class _InstructorShellScaffoldState
    extends ConsumerState<InstructorShellScaffold> {
  final GlobalKey _dockMeasureKey = GlobalKey();
  final ValueNotifier<double> _snackExtraBottomOffset =
      ValueNotifier<double>(0.0);
  String? _autoResolvedUid;
  bool _resolving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      AppSnackBar.instance.attachExtraBottomOffset(_snackExtraBottomOffset);
      _syncSnackBarInsets();
    });
  }

  void _syncSnackBarInsets() {
    if (!mounted) return;
    final renderObj = _dockMeasureKey.currentContext?.findRenderObject();
    if (renderObj is RenderBox && renderObj.hasSize) {
      AppSnackBar.instance.updateBottomBarHeight(renderObj.size.height);
    }
    // Tabs 0 (Group), 1 (Camps), and 2 (Map) display floating FABs/controls
    // directly above the dock; lift AppSnackBar cleanly above them.
    final idx = widget.navigationShell.currentIndex;
    final targetExtra = idx == 3 ? 0.0 : 68.0;
    if (_snackExtraBottomOffset.value != targetExtra) {
      _snackExtraBottomOffset.value = targetExtra;
    }
  }

  @override
  void dispose() {
    final notifier = _snackExtraBottomOffset;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (AppSnackBar.instance.extraBottomOffsetListenable == notifier) {
        AppSnackBar.instance.attachExtraBottomOffset(null);
      }
      AppSnackBar.instance.updateBottomBarHeight(0.0);
      notifier.dispose();
    });
    super.dispose();
  }

  Future<void> _tryAutoSelectCamp(String uid, List<Camp> camps) async {
    if (_autoResolvedUid == uid || _resolving) return;
    _resolving = true;
    try {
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
    final isRecordingGpx = ref.watch(
      trackingControllerProvider.select((s) => s.isRecordingGpx),
    );
    final openAlertsCount = ref.watch(activeCampOpenAlertsCountProvider);
    final pendingRequestsCount =
        ref.watch(visiblePendingRequestsProvider).valueOrNull?.length ?? 0;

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
      if (isRecordingGpx) {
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
      DockNavItem(
        label: l10n.tabGroup,
        iconBuilder: (active, color) => Icon(
          active ? Icons.groups_rounded : Icons.groups_outlined,
          size: 21,
          color: color,
        ),
      ),
      DockNavItem(
        label: l10n.tabCamps,
        iconBuilder: (active, color) => Icon(
          active ? Icons.terrain_rounded : Icons.terrain_outlined,
          size: 21,
          color: color,
        ),
      ),
      DockNavItem(
        label: l10n.tabMap,
        iconBuilder: (active, color) => mapIcon(
          active ? Icons.map_rounded : Icons.map_outlined,
          color,
        ),
      ),
      DockNavItem(
        label: l10n.tabSettings,
        iconBuilder: (active, color) => settingsIcon(
          active ? Icons.settings_rounded : Icons.settings_outlined,
          color,
        ),
      ),
    ];

    WidgetsBinding.instance.addPostFrameCallback((_) => _syncSnackBarInsets());

    return Scaffold(
      extendBody: true,
      body: widget.navigationShell,
      bottomNavigationBar: KeyedSubtree(
        key: _dockMeasureKey,
        child: FloatingGlassDock(
          selectedIndex: widget.navigationShell.currentIndex,
          items: items,
          onSelected: (idx) {
            widget.navigationShell.goBranch(
              idx,
              initialLocation: idx == widget.navigationShell.currentIndex,
            );
          },
        ),
      ),
    );
  }
}
