import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/providers/tracking_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/ui/app_modal.dart';

/// Opens a modal guiding the user to enable device/browser GPS permissions,
/// with optional demo track simulation fallback in demo mode.
Future<void> showLocationPermissionSheet({
  required BuildContext context,
  required WidgetRef ref,
  required GpsErrorKind? errorKind,
  required Future<void> Function() onRetry,
  bool allowDemoSimulate = false,
}) async {
  final l10n = ref.read(l10nProvider);
  final isDemo = ref.read(isDemoModeProvider);
  final isIos = defaultTargetPlatform == TargetPlatform.iOS;

  final String title;
  final String subtitle;
  switch (errorKind) {
    case GpsErrorKind.serviceDisabled:
      title = l10n.gpsErrServiceDisabledTitle;
      subtitle = l10n.gpsErrServiceDisabledSub;
    case GpsErrorKind.signalUnavailable:
      title = l10n.gpsErrSignalUnavailableTitle;
      subtitle = l10n.gpsErrSignalUnavailableSub;
    case GpsErrorKind.permissionDenied:
      title = l10n.gpsErrPermissionDeniedTitle;
      subtitle = l10n.gpsErrPermissionDeniedSub;
    case GpsErrorKind.permissionBlocked:
    case null:
      title = l10n.gpsErrPermissionBlockedTitle;
      subtitle = l10n.gpsErrPermissionBlockedSub;
  }

  final pwaSteps = isIos ? l10n.gpsPwaStepsIos : l10n.gpsPwaStepsAndroid;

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
            const Icon(
              Icons.location_off_rounded,
              color: AppTheme.sprucePrimary,
              size: 20,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                title,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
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
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(subtitle, style: const TextStyle(fontSize: 14)),
              if (kIsWeb) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.sprucePrimary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppTheme.sprucePrimary.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.settings_outlined,
                            size: 16,
                            color: AppTheme.sprucePrimary,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              l10n.gpsPwaHowToHeader,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 12.5,
                                color: AppTheme.sprucePrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        pwaSteps,
                        style: const TextStyle(fontSize: 12.5, height: 1.4),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              if (!kIsWeb) ...[
                FilledButton.icon(
                  key: const Key('open_device_settings_btn'),
                  onPressed: () async {
                    await ref
                        .read(trackingControllerProvider.notifier)
                        .openDeviceLocationSettings(
                          locationService:
                              errorKind == GpsErrorKind.serviceDisabled,
                        );
                  },
                  icon: const Icon(Icons.settings_rounded, size: 18),
                  label: Text(l10n.openSettingsBtn),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  key: const Key('retry_gps_btn'),
                  onPressed: () async {
                    Navigator.of(sheetCtx).pop();
                    await onRetry();
                  },
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(l10n.retryGpsBtn),
                ),
              ] else ...[
                FilledButton.icon(
                  key: const Key('retry_gps_btn'),
                  onPressed: () async {
                    Navigator.of(sheetCtx).pop();
                    await onRetry();
                  },
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(l10n.retryGpsBtn),
                ),
              ],
              if (allowDemoSimulate && isDemo) ...[
                const SizedBox(height: 6),
                TextButton.icon(
                  key: const Key('simulate_demo_gpx_btn'),
                  onPressed: () {
                    Navigator.of(sheetCtx).pop();
                    ref
                        .read(trackingControllerProvider.notifier)
                        .startSimulatedDemoGpx();
                  },
                  icon: const Icon(Icons.play_arrow_rounded, size: 18),
                  label: Text(l10n.testDemoTrackBtn),
                ),
              ],
            ],
          ),
        ),
      ),
    ],
  );
}
