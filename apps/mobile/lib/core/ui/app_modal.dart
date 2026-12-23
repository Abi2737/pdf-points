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

/// Solid opaque full-width footer bar for [WoltModalSheetPage.stickyActionBar].
///
/// When [hideWhenKeyboardOpen] is true (default for form modals), the footer
/// hides automatically while the on-screen keyboard is open — detecting both
/// `viewInsets.bottom` (native Android/iOS & Safari) and compressed mobile web
/// viewports with an active [EditableText] focus (Android Chrome PWA) — and
/// reappears smoothly as soon as the keyboard closes.
class AppModalFooterBar extends StatelessWidget {
  final Widget child;
  final bool hideWhenKeyboardOpen;

  const AppModalFooterBar({
    super.key,
    required this.child,
    this.hideWhenKeyboardOpen = true,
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

        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final bg = isDark ? AppTheme.darkSurface : Colors.white;
        final border = AppTheme.subtleBorder(ctx);

        return DecoratedBox(
          decoration: BoxDecoration(
            color: bg,
            border: Border(top: BorderSide(color: border, width: 1)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.06),
                blurRadius: 12,
                offset: const Offset(0, -3),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              child: SizedBox(
                width: double.infinity,
                child: child,
              ),
            ),
          ),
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


