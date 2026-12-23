import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/ui/app_modal.dart';
import '../../../domain/models/tracking_models.dart';
import '../../../domain/repositories/camp_repository.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../widgets/map_alert_helpers.dart';

/// Opens a compact detail modal for a tapped alert pin on the map.
Future<void> showAlertDetailSheet({
  required BuildContext context,
  required WidgetRef ref,
  required CampAlert alert,
  required CampBundle bundle,
  required AppLocalizations l10n,
}) async {
  final color = mapAlertColor(alert.type);
  await WoltModalSheet.show<void>(
    context: context,
    useRootNavigator: true,
    modalTypeBuilder: appModalTypeBuilder,
    pageListBuilder: (sheetCtx) => [
      WoltModalSheetPage(
        hasSabGradient: false,
        topBarTitle: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(mapAlertIcon(alert.type), color: color, size: 20),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                mapAlertLabel(alert.type, l10n),
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
              ),
            ),
          ],
        ),
        isTopBarLayerAlwaysVisible: true,
        trailingNavBarWidget: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(sheetCtx).pop(),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${alert.createdByName} · ${mapRelativeMinutes(alert.createdAt, l10n)}',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Theme.of(sheetCtx).colorScheme.onSurfaceVariant,
                ),
              ),
              if (alert.participantName != null &&
                  alert.participantName!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.person_rounded, size: 16, color: color),
                      const SizedBox(width: 6),
                      Text(
                        alert.participantName!,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (alert.message.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(alert.message, style: const TextStyle(fontSize: 15)),
              ],
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await ref
                            .read(trackingAlertRepositoryProvider)
                            .resolveAlert(
                              campId: bundle.camp.id,
                              alertId: alert.id,
                            );
                        if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                      },
                      icon: const Icon(Icons.check_circle_outline, size: 18),
                      label: Text(l10n.resolve),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () async {
                        Navigator.of(sheetCtx).pop();
                        await shareMapAlertOnWhatsApp(
                          alert: alert,
                          bundle: bundle,
                          l10n: l10n,
                        );
                      },
                      icon: const Icon(Icons.share_rounded, size: 18),
                      label: const Text('WhatsApp'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ],
  );
}
