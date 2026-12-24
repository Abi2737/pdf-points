import 'package:flutter/widgets.dart';
import 'package:flutter_core_ui/flutter_core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/providers/tracking_controller.dart';
import '../../../domain/logic/gpx_logic.dart';
import '../gpx_trim_sheet.dart';
import '../sheets/location_permission_sheet.dart';

typedef MapCenterCallback = void Function(LatLng target, {double zoom});

/// Opens the GPX Trim & Strava Export sheet for [draft], centers on the saved
/// track, and reports the saved track ID back to the caller.
Future<void> openMapTrimForDraft({
  required BuildContext context,
  required WidgetRef ref,
  required GpxDraftForTrim draft,
  required MapCenterCallback onCenterMap,
  required ValueChanged<String> onTrackHighlighted,
  required ValueChanged<String> onSnack,
}) async {
  final bundle = ref.read(activeCampBundleProvider).valueOrNull;
  final user = ref.read(currentUserProvider).valueOrNull;
  final day = bundle != null
      ? ref.read(effectiveSkiDayProvider)
      : DateTime.now().toIso8601String().substring(0, 10);
  final l10n = ref.read(l10nProvider);
  if (!context.mounted) return;
  AppSnackBar.instance.clear();

  final myGroup = bundle != null && user != null
      ? bundle.groups.where((g) => g.instructorUid == user.uid).firstOrNull
      : null;
  final defaultTitle = bundle != null
      ? '${bundle.camp.name} · ${myGroup?.name ?? user?.fullName ?? 'Instructor'} ($day)'
      : 'Solo · ${user?.fullName ?? 'Poiana Brașov'} ($day)';

  final saved = await showGpxTrimAndExportSheet(
    context: context,
    ref: ref,
    draft: draft,
    camp: bundle?.camp,
    defaultTrackName: defaultTitle,
  );

  if (saved == null || !context.mounted) return;
  onTrackHighlighted(saved.track.id);
  final pts = GpxLogic.decodePolyline(saved.track.simplifiedPolyline);
  if (pts.isNotEmpty) {
    final mid = pts[pts.length ~/ 2];
    onCenterMap(LatLng(mid.lat, mid.lng), zoom: 14.4);
  }
  onSnack(
    l10n.gpxSavedSnack(
      '${saved.track.stats.distanceKm}',
      saved.track.stats.verticalDropM.toInt(),
    ),
  );
}

/// Starts or stops GPX recording with GPS permission fallback sheet.
Future<void> handleMapToggleGpxRecording({
  required BuildContext context,
  required WidgetRef ref,
  required MapCenterCallback onCenterMap,
  required ValueChanged<String> onTrackHighlighted,
  required ValueChanged<String> onSnack,
}) async {
  final l10n = ref.read(l10nProvider);
  final tracking = ref.read(trackingControllerProvider);
  final ctrl = ref.read(trackingControllerProvider.notifier);

  if (!tracking.isRecordingGpx) {
    final started = await ctrl.startGpxRecording();
    if (!context.mounted) return;
    final after = ref.read(trackingControllerProvider);
    if (after.currentPosition != null) {
      onCenterMap(
        LatLng(after.currentPosition!.lat, after.currentPosition!.lng),
        zoom: 15.2,
      );
    }
    if (!started) {
      await showLocationPermissionSheet(
        context: context,
        ref: ref,
        errorKind: after.gpsErrorKind,
        allowDemoSimulate: true,
        onRetry: () => handleMapToggleGpxRecording(
          context: context,
          ref: ref,
          onCenterMap: onCenterMap,
          onTrackHighlighted: onTrackHighlighted,
          onSnack: onSnack,
        ),
      );
    } else {
      onSnack(l10n.realGpsStartedSnack);
    }
    return;
  }

  final draft = await ctrl.stopRecordingForReview();
  if (!context.mounted) return;
  if (draft == null) {
    onSnack(l10n.trackTooShortSnack);
    return;
  }
  await openMapTrimForDraft(
    context: context,
    ref: ref,
    draft: draft,
    onCenterMap: onCenterMap,
    onTrackHighlighted: onTrackHighlighted,
    onSnack: onSnack,
  );
}

/// Centers the map on the instructor's live GPS fix or opens permission help.
Future<void> handleMapCenterGps({
  required BuildContext context,
  required WidgetRef ref,
  required MapCenterCallback onCenterMap,
}) async {
  final cur = ref.read(trackingControllerProvider).currentPosition;
  if (cur != null) {
    onCenterMap(LatLng(cur.lat, cur.lng), zoom: 15.2);
    return;
  }
  final fetched = await ref
      .read(trackingControllerProvider.notifier)
      .fetchCurrentRealLocation();
  if (!context.mounted) return;
  if (fetched != null) {
    onCenterMap(LatLng(fetched.lat, fetched.lng), zoom: 15.2);
    return;
  }
  final err = ref.read(trackingControllerProvider).gpsErrorKind;
  await showLocationPermissionSheet(
    context: context,
    ref: ref,
    errorKind: err,
    onRetry: () async {
      final again = await ref
          .read(trackingControllerProvider.notifier)
          .fetchCurrentRealLocation();
      if (again != null && context.mounted) {
        onCenterMap(LatLng(again.lat, again.lng), zoom: 15.2);
      }
    },
  );
}

/// Toggles 3-min instructor pin sharing with permission sheet fallback.
Future<void> handleMapToggleLocationShare({
  required BuildContext context,
  required WidgetRef ref,
}) async {
  final ok = await ref
      .read(trackingControllerProvider.notifier)
      .toggleLocationSharing();
  if (!ok && context.mounted) {
    final err = ref.read(trackingControllerProvider).gpsErrorKind;
    await showLocationPermissionSheet(
      context: context,
      ref: ref,
      errorKind: err,
      onRetry: () async {
        await ref
            .read(trackingControllerProvider.notifier)
            .toggleLocationSharing();
      },
    );
  }
}
