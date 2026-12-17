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
