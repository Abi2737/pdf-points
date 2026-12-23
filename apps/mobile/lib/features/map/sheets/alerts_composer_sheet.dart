import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:uuid/uuid.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

import '../../../core/constants/poiana_constants.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/providers/tracking_controller.dart';
import '../../../core/ui/app_modal.dart';
import '../../../domain/models/camp_models.dart';
import '../../../domain/models/tracking_models.dart';
import '../../../domain/repositories/camp_repository.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../widgets/alerts_composer_detail_page.dart';
import '../widgets/alerts_composer_overview_page.dart';
import '../widgets/map_alert_helpers.dart';

const _alertUuid = Uuid();

/// Opens the 2-page WoltModalSheet for Alerts Coordination + Participant Picker
/// (own group first) + 1-tap WhatsApp sharing and 20-min Search Boost toggle.
Future<void> showAlertsComposerSheet({
  required BuildContext context,
  required WidgetRef ref,
  required CampBundle bundle,
  required AppUser user,
  required AppLocalizations l10n,
  required void Function(LatLng target, {double zoom}) onCenterMap,
  required void Function(String message) onSnack,
}) async {
  final pageIndexNotifier = ValueNotifier<int>(0);
  final selectionNotifier = ValueNotifier<({AlertType type, int revision})>((
    type: AlertType.lostParticipant,
    revision: 0,
  ));

  final myGroup =
      bundle.groups.where((g) => g.instructorUid == user.uid).firstOrNull;
  final allStudents = bundle.participants.where((p) => !p.isInstructor).toList()
    ..sort((a, b) => a.fullName.compareTo(b.fullName));
  final myStudents = myGroup == null
      ? const <Participant>[]
      : allStudents.where((p) => p.currentGroupId == myGroup.id).toList();
  final otherStudents = myGroup == null
      ? allStudents
      : allStudents.where((p) => p.currentGroupId != myGroup.id).toList();

  final tracking = ref.read(trackingControllerProvider);
  final openAlerts = bundle.alerts.where((a) => a.status == 'open').toList();

  Future<void> submitAlert(
    BuildContext sheetCtx, {
    required AlertType selectedType,
    required Participant? selectedParticipant,
    required String note,
    required bool alsoShareWhatsApp,
  }) async {
    final pos = ref.read(trackingControllerProvider).currentPosition;
    final lat = pos?.lat ?? kPoianaGeofenceLat;
    final lng = pos?.lng ?? kPoianaGeofenceLng;

    final defaultMsg =
        mapDefaultAlertMessage(selectedType, selectedParticipant, l10n);
    final finalMsg = note.trim().isEmpty ? defaultMsg : note.trim();

    final alert = CampAlert(
      id: 'al-${_alertUuid.v4().substring(0, 8)}',
      type: selectedType,
      createdByUid: user.uid,
      createdByName: user.fullName,
      participantId: selectedParticipant?.id,
      participantName: selectedParticipant?.fullName,
      message: finalMsg,
      lat: lat,
      lng: lng,
      createdAt: DateTime.now().toUtc().toIso8601String(),
    );

    await ref.read(trackingAlertRepositoryProvider).addAlert(
          campId: bundle.camp.id,
          alert: alert,
        );

    if (sheetCtx.mounted) {
      Navigator.of(sheetCtx).pop();
    }
    onCenterMap(LatLng(lat, lng), zoom: 14.8);

    // Automatically activate 20-min Search Boost in background for lost student or emergency
    if (selectedType == AlertType.lostParticipant ||
        selectedType == AlertType.emergency) {
      unawaited(
        ref.read(trackingControllerProvider.notifier).activateSearchBoost(),
      );
    }

    if (alsoShareWhatsApp) {
      await shareMapAlertOnWhatsApp(alert: alert, bundle: bundle, l10n: l10n);
    } else {
      onSnack(l10n.alertPinAddedSnack);
    }
  }

  try {
    await WoltModalSheet.show<void>(
      context: context,
      useRootNavigator: true,
      pageIndexNotifier: pageIndexNotifier,
      modalTypeBuilder: appModalTypeBuilder,
      onModalDismissedWithBarrierTap: () =>
          Navigator.of(context, rootNavigator: true).pop(),
      pageListBuilder: (sheetCtx) => [
        // PAGE 0: Active alerts (compact) + 4 compact alert types + 20-min Search Boost toggle
        WoltModalSheetPage(
          hasSabGradient: false,
          topBarTitle: Text(
            l10n.alertsCoordinationTitle,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          isTopBarLayerAlwaysVisible: true,
          trailingNavBarWidget: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(sheetCtx).pop(),
          ),
          child: AlertsComposerOverviewPage(
            openAlerts: openAlerts,
            isSearchBoostActive: tracking.isSearchBoostActive,
            l10n: l10n,
            onFocusAlertOnMap: (target, {zoom = 15.2}) {
              Navigator.of(sheetCtx).pop();
              onCenterMap(target, zoom: zoom);
            },
            onShareWhatsApp: (a) => shareMapAlertOnWhatsApp(
              alert: a,
              bundle: bundle,
              l10n: l10n,
            ),
            onResolveAlert: (a) async {
              await ref.read(trackingAlertRepositoryProvider).resolveAlert(
                    campId: bundle.camp.id,
                    alertId: a.id,
                  );
              if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
            },
            onSelectAlertType: (type) {
              selectionNotifier.value = (
                type: type,
                revision: selectionNotifier.value.revision + 1,
              );
              pageIndexNotifier.value = 1;
            },
            onToggleSearchBoost: () async {
              final ctrl = ref.read(trackingControllerProvider.notifier);
              if (tracking.isSearchBoostActive) {
                await ctrl.stopSearchBoost();
              } else {
                await ctrl.activateSearchBoost();
              }
              if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
            },
          ),
        ),

        // PAGE 1: Participant Picker (own group FIRST!) + optional note + Pin / WhatsApp actions
        WoltModalSheetPage(
          hasSabGradient: false,
          leadingNavBarWidget: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => pageIndexNotifier.value = 0,
          ),
          topBarTitle: ValueListenableBuilder(
            valueListenable: selectionNotifier,
            builder: (_, sel, __) => Text(
              mapAlertLabel(sel.type, l10n),
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
          ),
          isTopBarLayerAlwaysVisible: true,
          trailingNavBarWidget: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(sheetCtx).pop(),
          ),
          child: ValueListenableBuilder(
            valueListenable: selectionNotifier,
            builder: (_, sel, __) => AlertsComposerDetailPage(
              key: ValueKey('${sel.type.name}_${sel.revision}'),
              alertType: sel.type,
              myGroup: myGroup,
              myStudents: myStudents,
              otherStudents: otherStudents,
              l10n: l10n,
              onSubmit: ({
                required participant,
                required note,
                required alsoShareWhatsApp,
              }) =>
                  submitAlert(
                sheetCtx,
                selectedType: sel.type,
                selectedParticipant: participant,
                note: note,
                alsoShareWhatsApp: alsoShareWhatsApp,
              ),
            ),
          ),
        ),
      ],
    );
  } finally {
    pageIndexNotifier.dispose();
    selectionNotifier.dispose();
  }
}
