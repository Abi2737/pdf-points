import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/ui/app_modal.dart';
import '../../../domain/models/camp_models.dart';
import '../../../domain/models/tracking_models.dart';
import '../../../domain/repositories/camp_repository.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../widgets/map_alert_helpers.dart';
import '../widgets/map_ui_primitives.dart';

/// Opens a compact detail modal for a tapped instructor live-location pin.
Future<void> showInstructorPinSheet({
  required BuildContext context,
  required LiveLocation loc,
  required CampBundle bundle,
  required AppLocalizations l10n,
  required void Function(LatLng target, {double zoom}) onCenterMap,
}) async {
  Participant? instrParticipant;
  for (final p in bundle.participants) {
    if (p.linkedUserId == loc.instructorUid || p.id == loc.instructorUid) {
      instrParticipant = p;
      break;
    }
  }
  final phone = instrParticipant?.phone?.trim();

  await WoltModalSheet.show<void>(
    context: context,
    useRootNavigator: true,
    modalTypeBuilder: appModalTypeBuilder,
    pageListBuilder: (sheetCtx) => [
      WoltModalSheetPage(
        hasSabGradient: false,
        topBarTitle: Text(
          loc.instructorName,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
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
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (loc.groupName != null && loc.groupName!.isNotEmpty)
                    MapMetaChip(
                      icon: Icons.groups_rounded,
                      label: '${l10n.groupLabel} ${loc.groupName}',
                    ),
                  MapMetaChip(
                    icon: Icons.schedule_rounded,
                    label: mapRelativeMinutes(loc.updatedAt, l10n),
                  ),
                  if (loc.altitudeMeters != null)
                    MapMetaChip(
                      icon: Icons.terrain_rounded,
                      label: '${loc.altitudeMeters!.round()} m',
                    ),
                  if (loc.batteryPercent != null)
                    MapMetaChip(
                      icon: Icons.battery_std_rounded,
                      label: '${loc.batteryPercent}%',
                    ),
                ],
              ),
              if (loc.lastLiftName != null && loc.lastLiftName!.isNotEmpty) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(
                      Icons.downhill_skiing_rounded,
                      size: 18,
                      color: AppTheme.sprucePrimary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${l10n.lastLiftLabel}: ${loc.lastLiftName}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(sheetCtx).pop();
                        onCenterMap(LatLng(loc.lat, loc.lng), zoom: 15.2);
                      },
                      icon: const Icon(
                        Icons.center_focus_strong_rounded,
                        size: 18,
                      ),
                      label: Text(l10n.centerMapBtn),
                    ),
                  ),
                  if (phone != null && phone.isNotEmpty) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () async {
                          final uri = Uri(scheme: 'tel', path: phone);
                          if (await canLaunchUrl(uri)) {
                            await launchUrl(uri);
                          }
                        },
                        icon: const Icon(Icons.phone_rounded, size: 18),
                        label: Text(l10n.callBtn),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    ],
  );
}
