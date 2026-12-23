import 'package:flutter/material.dart';

import 'web_modal_history.dart';

/// Abstraction over browser history modal guards so [ModalBackCoordinator]
/// can be verified cleanly in headless widget tests as well as Flutter Web PWA.
abstract class ModalHistoryBridge {
  void setBackHandler(void Function(int token)? handler);
  int pushModal();
  void popModal(int token);
}

class PlatformModalHistoryBridge implements ModalHistoryBridge {
  const PlatformModalHistoryBridge();

  @override
  void setBackHandler(void Function(int token)? handler) =>
      setWebModalBackHandler(handler);

  @override
  int pushModal() => pushWebModalHistory();

  @override
  void popModal(int token) => popWebModalHistory(token);
}

class _TrackedModal {
  final Route<dynamic> route;
  int token;

  _TrackedModal(this.route, this.token);
}

/// Coordinates imperative modal routes (`WoltModalSheet`, `showModalBottomSheet`,
/// `showDialog`, `showDatePicker`, `AlpineDropdownField`, etc.) across the root
/// [GoRouter] navigator and all nested shell branch navigators.
///
/// On Flutter Web PWA (Android Chrome / iOS Safari), swiping Back fires a browser
/// `popstate` event instead of `SystemNavigator.popRoute`. Without a matching
/// browser history guard entry per open modal, `GoRouter` receives `popstate` and
/// pops the underlying page while leaving the modal stuck on screen.
///
/// This coordinator pushes a token-tagged history guard whenever any imperative
/// modal route opens, intercepts browser Back before `GoRouter` sees it, and
/// closes only the topmost modal cleanly.
class ModalBackCoordinator {
  final ModalHistoryBridge _bridge;
  final List<_TrackedModal> _stack = [];
  final Set<Route<dynamic>> _poppingFromBrowserBack = {};
  bool _disposed = false;

  ModalBackCoordinator({ModalHistoryBridge? bridge})
      : _bridge = bridge ?? const PlatformModalHistoryBridge() {
    _bridge.setBackHandler(_handleBrowserBack);
  }

  /// Creates a dedicated [NavigatorObserver] instance for a single [Navigator]
  /// (root navigator or a [StatefulShellBranch] navigator).
  NavigatorObserver createObserver() => _ModalBackNavigatorObserver(this);

  /// Identifies imperative modals, bottom sheets, dialogs, date pickers, and
  /// custom popup routes (all of which have `route.settings is! Page`, whereas
  /// declarative `GoRoute` pages always have `route.settings is Page`).
  static bool isImperativeModal(Route<dynamic> route) {
    return route is ModalRoute<dynamic> && route.settings is! Page<dynamic>;
  }

  void _onPush(Route<dynamic> route) {
    if (_disposed || !isImperativeModal(route)) return;
    final token = _bridge.pushModal();
    _stack.add(_TrackedModal(route, token));
  }

  void _onClosed(Route<dynamic> route) {
    if (_disposed) return;
    final idx = _stack.lastIndexWhere((entry) => identical(entry.route, route));
    if (idx == -1) return;
    final entry = _stack.removeAt(idx);
    final closedByBrowserBack = _poppingFromBrowserBack.remove(route);
    if (!closedByBrowserBack && entry.token > 0) {
      _bridge.popModal(entry.token);
    }
  }

  void _handleBrowserBack(int token) {
    if (_disposed || _stack.isEmpty) return;

    // Match the exact token if present; otherwise fall back to the topmost open modal.
    var idx = _stack.lastIndexWhere((e) => e.token == token);
    if (idx == -1) {
      idx = _stack.length - 1;
    }
    final entry = _stack[idx];
    final route = entry.route;
    final nav = route.navigator;
    if (nav == null || !route.isActive) {
      _stack.removeAt(idx);
      return;
    }

    _poppingFromBrowserBack.add(route);
    nav.maybePop().then((didPop) {
      if (_disposed) return;
      if (!didPop) {
        _poppingFromBrowserBack.remove(route);
        // Route blocked dismissal (e.g. PopScope(canPop: false)); restore guard
        // if the route is still mounted and tracked.
        if (route.isActive && _stack.contains(entry)) {
          entry.token = _bridge.pushModal();
        }
      }
    });
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _bridge.setBackHandler(null);
    _stack.clear();
    _poppingFromBrowserBack.clear();
  }
}

class _ModalBackNavigatorObserver extends NavigatorObserver {
  final ModalBackCoordinator _coordinator;

  _ModalBackNavigatorObserver(this._coordinator);

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _coordinator._onPush(route);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _coordinator._onClosed(route);
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _coordinator._onClosed(route);
  }
}
