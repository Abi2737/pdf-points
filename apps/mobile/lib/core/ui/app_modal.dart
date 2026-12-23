import 'package:flutter/material.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

import '../theme/app_theme.dart';

const double kDesktopModalBreakpoint = 640.0;

/// Responsive modal type builder matching v1 behavior:
/// Bottom sheet on phones, centered dialog on tablet/desktop PWA.
WoltModalType appModalTypeBuilder(BuildContext context) {
  final width = MediaQuery.sizeOf(context).width;
  return width < kDesktopModalBreakpoint
      ? WoltModalType.bottomSheet()
      : WoltModalType.dialog();
}

/// Seamless full-width footer bar for [WoltModalSheetPage.stickyActionBar].
///
/// [WoltBottomSheetType] already wraps the modal layout in `SafeArea(top: false)`
/// when `useSafeArea` is true (default), so [includeSafeArea] defaults to `false`
/// to avoid double bottom safe-area padding on edge-to-edge Android/iOS devices.
///
/// When [hideWhenKeyboardOpen] is true (default for form modals), the footer
/// hides automatically while the on-screen keyboard is open — detecting both
/// `viewInsets.bottom` (native Android/iOS & Safari) and compressed mobile web
/// viewports with an active [EditableText] focus (Android Chrome PWA) — and
/// reappears smoothly as soon as the keyboard closes.
class AppModalFooterBar extends StatelessWidget {
  /// Consistent bottom clearance for scrollable modal body content above this
  /// sticky footer (`1px` border + `10px` top + `50-54px` button + `12px` bottom
  /// ≈ `75px`, leaving ~20px breathing room).
  static const double contentBottomPadding = 96.0;

  final Widget child;
  final bool hideWhenKeyboardOpen;
  final bool includeSafeArea;

  const AppModalFooterBar({
    super.key,
    required this.child,
    this.hideWhenKeyboardOpen = true,
    this.includeSafeArea = false,
  });

  static bool _hasEditableTextFocus() {
    final focus = FocusManager.instance.primaryFocus;
    final ctx = focus?.context;
    if (ctx == null) return false;
    if (ctx.widget is EditableText) return true;
    return ctx.findAncestorWidgetOfExactType<EditableText>() != null;
  }

  static bool _isSoftKeyboardOpen(BuildContext context) {
    final mq = MediaQuery.of(context);
    final view = View.of(context);
    final physicalInsetBottom =
        view.viewInsets.bottom / (view.devicePixelRatio == 0 ? 1.0 : view.devicePixelRatio);
    final insetBottom = mq.viewInsets.bottom > physicalInsetBottom
        ? mq.viewInsets.bottom
        : physicalInsetBottom;
    if (insetBottom > 80) return true;

    // Fallback for mobile web browsers (e.g. Android Chrome PWA) that resize the
    // viewport height directly instead of reporting viewInsets.bottom > 0.
    final size = mq.size;
    if (size.width < kDesktopModalBreakpoint &&
        size.height < 560 &&
        _hasEditableTextFocus()) {
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: FocusManager.instance,
      builder: (ctx, _) {
        if (hideWhenKeyboardOpen && _isSoftKeyboardOpen(ctx)) {
          return const SizedBox.shrink();
        }

        final bg = AppTheme.surfaceColor(ctx);
        final border = AppTheme.subtleBorder(ctx);

        Widget content = Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: SizedBox(
            width: double.infinity,
            child: child,
          ),
        );

        if (includeSafeArea) {
          content = SafeArea(top: false, child: content);
        }

        return DecoratedBox(
          decoration: BoxDecoration(
            color: bg,
            border: Border(top: BorderSide(color: border, width: 1)),
          ),
          child: content,
        );
      },
    );
  }
}

/// Defers disposing controllers/notifiers until after a modal sheet's exit
/// animation completes and the route fully unmounts from the widget tree.
class ModalDisposeScope extends StatefulWidget {
  final VoidCallback onDispose;
  final Widget child;

  const ModalDisposeScope({
    super.key,
    required this.onDispose,
    required this.child,
  });

  @override
  State<ModalDisposeScope> createState() => _ModalDisposeScopeState();
}

class _ModalDisposeScopeState extends State<ModalDisposeScope> {
  @override
  void dispose() {
    final cb = widget.onDispose;
    WidgetsBinding.instance.addPostFrameCallback((_) => cb());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Re-runs validation ONLY on `FormField`s inside [formKey] that currently
/// display an error (`hasError == true`), so switching app language
/// instantaneously translates active error messages without marking untouched
/// fields as invalid.
void revalidateErroredFormFields(GlobalKey<FormState> formKey) {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    final ctx = formKey.currentContext;
    if (ctx == null || !ctx.mounted) return;
    void visit(Element el) {
      if (el is StatefulElement && el.state is FormFieldState) {
        final state = el.state as FormFieldState;
        if (state.hasError) {
          state.validate();
        }
      }
      el.visitChildren(visit);
    }
    ctx.visitChildElements(visit);
  });
}


