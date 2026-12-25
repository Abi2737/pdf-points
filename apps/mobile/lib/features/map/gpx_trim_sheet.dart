import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_core_ui/flutter_core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

import '../../core/l10n/l10n_formatters.dart';
import '../../core/providers/app_providers.dart';
import '../../core/providers/tracking_controller.dart';
import '../../core/ui/app_modal.dart';
import '../../core/utils/gpx_platform_helper.dart';
import '../../domain/logic/gpx_analyzer.dart';
import '../../domain/logic/gpx_logic.dart';
import '../../domain/models/camp_models.dart';
import '../../l10n/generated/app_localizations.dart';
import 'controllers/gpx_missed_lift_helper.dart';
import 'widgets/gpx_analysis_insights_card.dart';
import 'widgets/gpx_trim_controls.dart';
import 'widgets/gpx_trim_dialogs.dart';
import 'widgets/gpx_trim_map_preview.dart';

export 'widgets/elevation_trim_scrubber.dart';

/// Opens the interactive visual GPX Trim + Strava Export modal after stopping a recording
/// (or when recovering an interrupted local GPX draft).
Future<SavedGpxResult?> showGpxTrimAndExportSheet({
  required BuildContext context,
  required WidgetRef ref,
  required GpxDraftForTrim draft,
  Camp? camp,
  required String defaultTrackName,
}) async {
  return WoltModalSheet.show<SavedGpxResult?>(
    context: context,
    useRootNavigator: true,
    modalTypeBuilder: appModalTypeBuilder,
    barrierDismissible: false,
    pageListBuilder: (sheetCtx) => [
      WoltModalSheetPage(
        hasSabGradient: false,
        forceMaxHeight: true,
        topBarTitle: _TrimTopTitle(
          isRecovered: draft.isRecovered,
          isReTrim: draft.isReTrim,
        ),
        isTopBarLayerAlwaysVisible: true,
        trailingNavBarWidget: IconButton(
          key: const Key('gpx_trim_close_btn'),
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(sheetCtx).maybePop(),
        ),
        child: _GpxTrimSheetBody(
          draft: draft,
          camp: camp,
          defaultTrackName: draft.initialTitle ?? defaultTrackName,
          onDone: (result) => Navigator.of(sheetCtx).pop(result),
          onKeepAsDraft: () => Navigator.of(sheetCtx).pop(null),
          onDiscardConfirmed: () async {
            if (!draft.isReTrim) {
              await ref
                  .read(trackingControllerProvider.notifier)
                  .discardDraft(draftId: draft.id);
            }
            if (sheetCtx.mounted) Navigator.of(sheetCtx).pop(null);
          },
        ),
      ),
    ],
  );
}

class _TrimTopTitle extends ConsumerWidget {
  final bool isRecovered;
  final bool isReTrim;

  const _TrimTopTitle({required this.isRecovered, required this.isReTrim});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = ref.watch(l10nProvider);
    final title = isReTrim
        ? l10n.gpxReTrimTitle
        : (isRecovered ? l10n.gpxRecoveredTrackTitle : l10n.gpxTrimSaveTitle);
    return Text(
      title,
      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
    );
  }
}

class _GpxTrimSheetBody extends ConsumerStatefulWidget {
  final GpxDraftForTrim draft;
  final Camp? camp;
  final String defaultTrackName;
  final void Function(SavedGpxResult result) onDone;
  final VoidCallback onKeepAsDraft;
  final Future<void> Function() onDiscardConfirmed;

  const _GpxTrimSheetBody({
    required this.draft,
    this.camp,
    required this.defaultTrackName,
    required this.onDone,
    required this.onKeepAsDraft,
    required this.onDiscardConfirmed,
  });

  @override
  ConsumerState<_GpxTrimSheetBody> createState() => _GpxTrimSheetBodyState();
}

class _GpxTrimSheetBodyState extends ConsumerState<_GpxTrimSheetBody> {
  late int _startIdx;
  late int _endIdx;
  late String _trackName;
  late GpxActivityType _activityType;
  bool _busy = false;
  bool _showPistes = true;
  SavedGpxResult? _savedResult;
  final Set<String> _addedMissedLiftKeys = {};

  @override
  void initState() {
    super.initState();
    final maxIdx = math.max(0, widget.draft.points.length - 1);
    if (widget.draft.suggestion.hasSuggestion) {
      _startIdx =
          widget.draft.suggestion.startIndex.clamp(0, math.max(0, maxIdx - 1));
      _endIdx = widget.draft.suggestion.endIndex.clamp(_startIdx + 1, maxIdx);
    } else {
      _startIdx = 0;
      _endIdx = maxIdx;
    }
    _trackName = widget.defaultTrackName;
    _activityType = widget.camp != null
        ? GpxActivityType.defaultForCamp(widget.camp!.campType)
        : GpxActivityType.alpineSki;
  }

  List<GpxPoint> get _trimmedPoints =>
      widget.draft.points.sublist(_startIdx, _endIdx + 1);

  bool get _isAtFullTrack =>
      _startIdx == 0 && _endIdx == widget.draft.points.length - 1;

  bool get _isAtSuggestion =>
      widget.draft.suggestion.hasSuggestion &&
      _startIdx == widget.draft.suggestion.startIndex &&
      _endIdx == widget.draft.suggestion.endIndex;

  Future<SavedGpxResult?> _ensureSaved() async {
    if (_savedResult != null) return _savedResult;
    setState(() => _busy = true);
    try {
      final res = await ref
          .read(trackingControllerProvider.notifier)
          .commitTrimmedGpx(
            trimmedPoints: _trimmedPoints,
            trackName: _trackName,
            activityType: _activityType,
            draftId: widget.draft.isReTrim ? null : widget.draft.id,
            existingTrackId: widget.draft.existingTrackId,
            forceCampTrack: widget.draft.existingIsCampTrack,
          );
      _savedResult = res;
      return res;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleSaveAndShare() async {
    final res = await _ensureSaved();
    if (res == null || !mounted) return;
    bool sharedOk = false;
    try {
      await Share.shareXFiles(
        [
          XFile.fromData(
            Uint8List.fromList(utf8.encode(res.gpxXml)),
            name: res.filename,
            mimeType: 'application/gpx+xml',
          ),
        ],
        subject: 'Strava GPX — $_trackName',
        text:
            '$_trackName · ${res.track.stats.distanceKm} km · ${res.track.stats.verticalDropM.toInt()}m↓',
      );
      sharedOk = true;
    } catch (_) {
      // Some desktop/mobile browsers disallow .gpx in navigator.share — fallback to direct browser download
      sharedOk = downloadGpxInBrowser(
        filename: res.filename,
        xmlContent: res.gpxXml,
      );
    }
    if (!sharedOk) {
      try {
        await Share.share(res.gpxXml, subject: res.filename);
      } catch (_) {}
    }
    if (mounted) widget.onDone(res);
  }

  Future<void> _handleSaveAndDownload() async {
    final res = await _ensureSaved();
    if (res == null || !mounted) return;
    final downloaded = downloadGpxInBrowser(
      filename: res.filename,
      xmlContent: res.gpxXml,
    );
    if (!downloaded) {
      // On native Android/iOS, Share sheet allows Save to Files / open directly in Strava
      try {
        await Share.shareXFiles(
          [
            XFile.fromData(
              Uint8List.fromList(utf8.encode(res.gpxXml)),
              name: res.filename,
              mimeType: 'application/gpx+xml',
            ),
          ],
          subject: res.filename,
        );
      } catch (_) {}
    }
    if (mounted) widget.onDone(res);
  }

  Future<void> _handleSaveOnly() async {
    final res = await _ensureSaved();
    if (res != null && mounted) {
      widget.onDone(res);
    }
  }

  Future<void> _confirmDiscard(AppLocalizations l10n) async {
    if (widget.draft.isReTrim) {
      await widget.onDiscardConfirmed();
      return;
    }
    final confirmed = await showConfirmDiscardGpxDialog(
      context: context,
      l10n: l10n,
    );
    if (confirmed) {
      await widget.onDiscardConfirmed();
    }
  }

  Future<void> _handleBackAttempt() async {
    if (_busy) return;
    if (_savedResult != null) {
      widget.onDone(_savedResult!);
      return;
    }
    final l10n = ref.read(l10nProvider);
    final action = await showGpxBackGuardDialog(
      context: context,
      l10n: l10n,
      isReTrim: widget.draft.isReTrim,
    );
    if (!mounted) return;
    switch (action) {
      case GpxBackAction.continueEditing:
        return;
      case GpxBackAction.keepAsDraft:
        AppSnackBar.instance.showInfo(l10n.gpxKeptAsDraftSnack);
        widget.onKeepAsDraft();
      case GpxBackAction.discard:
        await widget.onDiscardConfirmed();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = ref.watch(l10nProvider);
    final tileProvider = ref.watch(mapTileProviderProvider);
    final bundle = ref.watch(activeCampBundleProvider).valueOrNull;
    final day = bundle != null ? ref.watch(effectiveSkiDayProvider) : null;
    final dayManualLifts = bundle != null
        ? bundle.liftEvents.where((e) => !e.deleted && e.day == day).toList()
        : const [];
    final pts = widget.draft.points;
    final maxIdx = pts.length - 1;
    final stats = GpxLogic.computeStats(_trimmedPoints);
    final analysis = GpxAnalyzer.analyze(
      points: _trimmedPoints,
      manualLiftEvents: dayManualLifts.cast(),
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBackAttempt();
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          GpxTrimMapPreview(
            points: pts,
            startIndex: _startIdx,
            endIndex: _endIdx,
            showPistes: _showPistes,
            tileProvider: tileProvider,
            l10n: l10n,
            onTogglePistes: () => setState(() => _showPistes = !_showPistes),
          ),
          const SizedBox(height: 10),
          if (widget.draft.suggestion.hasSuggestion) ...[
            GpxTrimAutoSuggestionBanner(
              explanation: widget.draft.suggestion.localizedExplanation(l10n),
              isAtFullTrack: _isAtFullTrack,
              l10n: l10n,
              onToggleSuggestion: () {
                setState(() {
                  if (_isAtSuggestion || !_isAtFullTrack) {
                    _startIdx = 0;
                    _endIdx = maxIdx;
                  } else {
                    _startIdx = widget.draft.suggestion.startIndex;
                    _endIdx = widget.draft.suggestion.endIndex;
                  }
                });
              },
            ),
            const SizedBox(height: 8),
          ],
          if (analysis.hasInsights) ...[
            GpxAnalysisInsightsCard(
              analysis: analysis,
              addedMissedKeys: _addedMissedLiftKeys,
              canQuickAddLift: bundle != null && !bundle.camp.isLocked,
              l10n: l10n,
              onQuickAddMissedLift: (lift) async {
                final count = await quickAddGpxMissedLiftForGroup(
                  ref: ref,
                  detectedLift: lift,
                );
                if (count > 0 && mounted) {
                  setState(() {
                    _addedMissedLiftKeys.add(
                      GpxAnalysisInsightsCard.liftSuggestionKey(lift),
                    );
                  });
                  AppSnackBar.instance.showSuccess(
                    l10n.gpxMissedLiftAddedSnack(lift.liftName, count),
                  );
                }
              },
            ),
            const SizedBox(height: 8),
          ],
          GpxTrimScrubberSection(
            points: pts,
            startIndex: _startIdx,
            endIndex: _endIdx,
            l10n: l10n,
            onRangeChanged: (ns, ne) {
              setState(() {
                _startIdx = ns;
                _endIdx = ne;
              });
            },
          ),
          const SizedBox(height: 10),
          GpxTrimControls(
            stats: stats,
            initialTrackName: _trackName,
            activityType: _activityType,
            busy: _busy,
            l10n: l10n,
            onTrackNameChanged: (v) => _trackName = v,
            onActivityTypeChanged: (v) => setState(() => _activityType = v),
            onSaveAndShare: _handleSaveAndShare,
            onSaveAndDownload: _handleSaveAndDownload,
            onSaveOnly: _handleSaveOnly,
            onDiscard: () => _confirmDiscard(l10n),
          ),
        ],
      ),
      ),
    );
  }
}
