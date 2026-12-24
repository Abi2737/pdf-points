import 'package:flutter_core_ui/flutter_core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

import '../../core/l10n/l10n_formatters.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_modal.dart';
import '../../domain/logic/camp_logic.dart';
import '../../domain/models/camp_models.dart';
import '../../domain/repositories/camp_repository.dart';

class WhatsAppSummarySheet {
  static Future<void> show({
    required BuildContext context,
    required WidgetRef ref,
    required CampBundle bundle,
    required String day,
    required Participant instructor,
    required List<Participant> groupStudents,
  }) {
    final l10n = ref.read(l10nProvider);
    final reportText = CampL10nFormatter.formatWhatsAppDailyReport(
      camp: bundle.camp,
      day: day,
      instructor: instructor,
      groupStudents: groupStudents,
      allParticipants: bundle.participants,
      liftEvents: bundle.liftEvents,
      l10n: l10n,
    );

    AppSnackBar.instance.clear();
    return WoltModalSheet.show<void>(
      context: context,
      useRootNavigator: true,
      modalTypeBuilder: appModalTypeBuilder,
      onModalDismissedWithBarrierTap: () {
        Navigator.of(context, rootNavigator: true).pop();
      },
      pageListBuilder: (modalContext) {
        final primary = AppTheme.accentPrimary(modalContext);
        final onPrimary = AppTheme.onAccentPrimary(modalContext);
        return [
          WoltModalSheetPage(
            isTopBarLayerAlwaysVisible: true,
            hasSabGradient: false,
            topBarTitle: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.whatsappReport,
                  style: Theme.of(modalContext).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                Text(
                  CampLogic.formatIsoDateDisplay(day),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: primary,
                  ),
                ),
              ],
            ),
            trailingNavBarWidget: IconButton(
              padding: const EdgeInsets.all(14),
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.of(modalContext).pop(),
            ),
            stickyActionBar: AppModalFooterBar(
              hideWhenKeyboardOpen: false,
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await Clipboard.setData(
                          ClipboardData(text: reportText),
                        );
                        if (modalContext.mounted) {
                          AppSnackBar.instance.showSuccess(l10n.copied);
                        }
                      },
                      icon: const Icon(Icons.copy_rounded),
                      label: Text(l10n.copy),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: primary,
                        foregroundColor: onPrimary,
                      ),
                      onPressed: () async {
                        await Share.share(reportText);
                      },
                      icon: const Icon(Icons.send_rounded),
                      label: Text(l10n.share),
                    ),
                  ),
                ],
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                16,
                12,
                16,
                AppModalFooterBar.contentBottomPadding,
              ),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: primary.withValues(alpha: 0.28),
                  ),
                ),
                child: SelectableText(
                  reportText,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 13.5,
                    height: 1.5,
                  ),
                ),
              ),
            ),
          ),
        ];
      },
    );
  }
}
