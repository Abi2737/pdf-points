import 'package:flutter/material.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

const double kDesktopModalBreakpoint = 640.0;

/// Responsive modal type builder matching v1 behavior:
/// Bottom sheet on phones, centered dialog on tablet/desktop PWA.
WoltModalType appModalTypeBuilder(BuildContext context) {
  final width = MediaQuery.sizeOf(context).width;
  return width < kDesktopModalBreakpoint
      ? WoltModalType.bottomSheet()
      : WoltModalType.dialog();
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


