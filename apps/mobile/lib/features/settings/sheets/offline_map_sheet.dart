import 'package:flutter/material.dart';
import 'package:flutter_core_ui/flutter_core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/providers/offline_map_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/ui/app_modal.dart';

/// Opens the Poiana Brașov offline map download & cache management sheet.
Future<void> showOfflineMapSheet(BuildContext context) {
  AppSnackBar.instance.clear();
  return WoltModalSheet.show<void>(
    context: context,
    useRootNavigator: true,
    modalTypeBuilder: appModalTypeBuilder,
    onModalDismissedWithBarrierTap: () {
      Navigator.of(context, rootNavigator: true).pop();
    },
    pageListBuilder: (modalContext) => [
      WoltModalSheetPage(
        isTopBarLayerAlwaysVisible: true,
        hasSabGradient: false,
        topBarTitle: Consumer(
          builder: (ctx, ref, _) {
            final l10n = ref.watch(l10nProvider);
            return Text(
              l10n.offlineMapSheetTitle,
              style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            );
          },
        ),
        trailingNavBarWidget: IconButton(
          padding: const EdgeInsets.all(14),
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(modalContext).pop(),
        ),
        child: const _OfflineMapSheetBody(),
      ),
    ],
  );
}

class _OfflineMapSheetBody extends ConsumerWidget {
  const _OfflineMapSheetBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = ref.watch(l10nProvider);
    final state = ref.watch(offlineMapControllerProvider);
    final ctrl = ref.read(offlineMapControllerProvider.notifier);
    final primary = AppTheme.accentPrimary(context);
    final onPrimary = AppTheme.onAccentPrimary(context);
    final muted = AppTheme.mutedText(context);
    final stats = state.stats;
    final mbText = stats.totalMegabytes.toStringAsFixed(1);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: primary.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(AppTheme.radiusCard),
              border: Border.all(color: primary.withValues(alpha: 0.28)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  stats.isComplete
                      ? Icons.offline_pin_rounded
                      : Icons.map_outlined,
                  color: stats.isComplete ? AppTheme.emerald : primary,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        stats.isComplete
                            ? l10n.offlineMapReadyStatus(
                                mbText,
                                stats.cachedTiles,
                              )
                            : (stats.hasAnyCache
                                ? l10n.offlineMapPartialStatus(
                                    stats.cachedTiles,
                                    stats.totalExpectedTiles,
                                    mbText,
                                  )
                                : l10n.offlineMapEmptyStatus),
                        key: const Key('offline_map_status_text'),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.offlineMapDescription,
                        style: TextStyle(fontSize: 12.5, color: muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (state.isDownloading) ...[
            LinearProgressIndicator(
              key: const Key('offline_map_progress_bar'),
              value: state.downloadTotal > 0 ? state.downloadFraction : null,
              borderRadius: BorderRadius.circular(8),
              minHeight: 8,
            ),
            const SizedBox(height: 8),
            Text(
              l10n.offlineMapDownloadingProgress(
                state.downloadCompleted,
                state.downloadTotal,
              ),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: primary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              key: const Key('offline_map_cancel_btn'),
              onPressed: ctrl.cancelDownload,
              icon: const Icon(Icons.stop_circle_outlined),
              label: Text(l10n.cancel),
            ),
          ] else ...[
            if (!stats.isSupported)
              Text(
                l10n.offlineMapWebUnsupported,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: muted),
              )
            else
              FilledButton.icon(
                key: const Key('offline_map_download_btn'),
                style: FilledButton.styleFrom(
                  backgroundColor: primary,
                  foregroundColor: onPrimary,
                  minimumSize: const Size(double.infinity, 50),
                ),
                onPressed: () async {
                  final res = await ctrl.downloadPoianaMap();
                  if (res != null && res.hasAnyCache) {
                    AppSnackBar.instance.showSuccess(
                      l10n.offlineMapDownloadDoneSnack(
                        res.totalMegabytes.toStringAsFixed(1),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.download_for_offline_rounded),
                label: Text(
                  stats.isComplete
                      ? l10n.offlineMapRedownloadBtn
                      : l10n.offlineMapDownloadBtn,
                ),
              ),
            if (stats.hasAnyCache) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                key: const Key('offline_map_clear_btn'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.crimson,
                  side: BorderSide(
                    color: AppTheme.crimson.withValues(alpha: 0.45),
                  ),
                ),
                onPressed: () async {
                  await ctrl.clearCache();
                  AppSnackBar.instance.showInfo(l10n.offlineMapClearedSnack);
                },
                icon: const Icon(Icons.delete_outline_rounded),
                label: Text(l10n.offlineMapClearCacheBtn(mbText)),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
