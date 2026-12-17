import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/providers/app_providers.dart';
import '../../domain/logic/camp_logic.dart';
import '../../domain/models/camp_models.dart';
import '../../domain/repositories/camp_repository.dart';

class WhatsAppSummarySheet extends ConsumerWidget {
  final CampBundle bundle;
  final String day;
  final Participant instructor;
  final List<Participant> groupStudents;

  const WhatsAppSummarySheet({
    super.key,
    required this.bundle,
    required this.day,
    required this.instructor,
    required this.groupStudents,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final lang = ref.watch(appLangProvider);
    final theme = Theme.of(context);

    final reportText = CampLogic.formatWhatsAppDailyReport(
      camp: bundle.camp,
      day: day,
      instructor: instructor,
      groupStudents: groupStudents,
      allParticipants: bundle.participants,
      liftEvents: bundle.liftEvents,
      lang: lang,
    );

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Icon(Icons.share_rounded),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${s.whatsappReport} · $day',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 320),
              child: SingleChildScrollView(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: theme.colorScheme.outlineVariant),
                  ),
                  child: SelectableText(
                    reportText,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 13.5,
                      height: 1.45,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: reportText));
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(s.copied)),
                        );
                      }
                    },
                    icon: const Icon(Icons.copy_rounded),
                    label: Text(s.copy),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () async {
                      await Share.share(reportText);
                    },
                    icon: const Icon(Icons.send_rounded),
                    label: Text(s.share),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
