import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/providers/app_providers.dart';
import '../../core/providers/tracking_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_modal.dart';
import '../../core/utils/gpx_platform_helper.dart';
import '../../domain/logic/gpx_logic.dart';
import '../../domain/models/camp_models.dart';

/// Opens the interactive visual GPX Trim + Strava Export modal after stopping a recording
/// (or when recovering an interrupted local GPX draft).
Future<SavedGpxResult?> showGpxTrimAndExportSheet({
  required BuildContext context,
  required WidgetRef ref,
  required GpxDraftForTrim draft,
  required Camp camp,
  required String defaultTrackName,
}) async {
  return WoltModalSheet.show<SavedGpxResult?>(
    context: context,
    modalTypeBuilder: appModalTypeBuilder,
    barrierDismissible: false,
    pageListBuilder: (sheetCtx) => [
      WoltModalSheetPage(
        hasSabGradient: false,
        forceMaxHeight: true,
        topBarTitle: _TrimTopTitle(isRecovered: draft.isRecovered),
        isTopBarLayerAlwaysVisible: true,
        child: _GpxTrimSheetBody(
          draft: draft,
          camp: camp,
          defaultTrackName: defaultTrackName,
          onDone: (result) => Navigator.of(sheetCtx).pop(result),
          onDiscardConfirmed: () async {
            await ref.read(trackingControllerProvider.notifier).discardDraft();
            if (sheetCtx.mounted) Navigator.of(sheetCtx).pop(null);
          },
        ),
      ),
    ],
  );
}

class _TrimTopTitle extends ConsumerWidget {
  final bool isRecovered;

  const _TrimTopTitle({required this.isRecovered});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    return Text(
      isRecovered
          ? (s.isRo ? 'Traseu GPX recuperat' : 'Recovered GPX Track')
          : (s.isRo ? 'Trim & Salvare GPX (Strava)' : 'Trim & Save GPX (Strava)'),
      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
    );
  }
}

class _GpxTrimSheetBody extends ConsumerStatefulWidget {
  final GpxDraftForTrim draft;
  final Camp camp;
  final String defaultTrackName;
  final void Function(SavedGpxResult result) onDone;
  final Future<void> Function() onDiscardConfirmed;

  const _GpxTrimSheetBody({
    required this.draft,
    required this.camp,
    required this.defaultTrackName,
    required this.onDone,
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

  @override
  void initState() {
    super.initState();
    final maxIdx = math.max(0, widget.draft.points.length - 1);
    if (widget.draft.suggestion.hasSuggestion) {
      _startIdx = widget.draft.suggestion.startIndex.clamp(0, math.max(0, maxIdx - 1));
      _endIdx = widget.draft.suggestion.endIndex.clamp(_startIdx + 1, maxIdx);
    } else {
      _startIdx = 0;
      _endIdx = maxIdx;
    }
    _trackName = widget.defaultTrackName;
    _activityType = GpxActivityType.defaultForCamp(widget.camp.campType);
  }

  List<GpxPoint> get _trimmedPoints =>
      widget.draft.points.sublist(_startIdx, _endIdx + 1);

  bool get _isAtFullTrack =>
      _startIdx == 0 && _endIdx == widget.draft.points.length - 1;

  bool get _isAtSuggestion =>
      widget.draft.suggestion.hasSuggestion &&
      _startIdx == widget.draft.suggestion.startIndex &&
      _endIdx == widget.draft.suggestion.endIndex;

  LatLngBounds _computeBounds(List<GpxPoint> pts) {
    double minLat = pts.first.lat;
    double maxLat = pts.first.lat;
    double minLng = pts.first.lng;
    double maxLng = pts.first.lng;
    for (final p in pts) {
      if (p.lat < minLat) minLat = p.lat;
      if (p.lat > maxLat) maxLat = p.lat;
      if (p.lng < minLng) minLng = p.lng;
      if (p.lng > maxLng) maxLng = p.lng;
    }
    // Guarantee non-zero span so CameraFit.bounds never divides by zero
    if ((maxLat - minLat).abs() < 0.0012) {
      minLat -= 0.0008;
      maxLat += 0.0008;
    }
    if ((maxLng - minLng).abs() < 0.0012) {
      minLng -= 0.0008;
      maxLng += 0.0008;
    }
    return LatLngBounds(LatLng(minLat, minLng), LatLng(maxLat, maxLng));
  }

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

  Future<void> _confirmDiscard(AppStrings s) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          s.isRo ? 'Renunți la traseul GPX?' : 'Discard GPX track?',
        ),
        content: Text(
          s.isRo
              ? 'Punctele GPS înregistrate în această sesiune vor fi șterse definitiv.'
              : 'The GPS points recorded in this session will be permanently deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.cancel),
          ),
          FilledButton(
            key: const Key('confirm_discard_gpx_btn'),
            style: FilledButton.styleFrom(backgroundColor: AppTheme.crimson),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(s.isRo ? 'Șterge traseul' : 'Discard'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await widget.onDiscardConfirmed();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final tileProvider = ref.watch(mapTileProviderProvider);
    final theme = Theme.of(context);
    final pts = widget.draft.points;
    final maxIdx = pts.length - 1;
    final kept = _trimmedPoints;
    final stats = GpxLogic.computeStats(kept);
    final timeFmt = DateFormat('HH:mm:ss');

    final trimmedStartPts =
        _startIdx > 0 ? pts.sublist(0, _startIdx + 1) : const <GpxPoint>[];
    final trimmedEndPts =
        _endIdx < maxIdx ? pts.sublist(_endIdx, maxIdx + 1) : const <GpxPoint>[];

    final polylines = <Polyline>[
      if (trimmedStartPts.length >= 2)
        Polyline(
          points: trimmedStartPts.map((p) => LatLng(p.lat, p.lng)).toList(),
          strokeWidth: 3.5,
          color: AppTheme.crimson.withValues(alpha: 0.45),
        ),
      if (trimmedEndPts.length >= 2)
        Polyline(
          points: trimmedEndPts.map((p) => LatLng(p.lat, p.lng)).toList(),
          strokeWidth: 3.5,
          color: AppTheme.crimson.withValues(alpha: 0.45),
        ),
      if (kept.length >= 2)
        Polyline(
          points: kept.map((p) => LatLng(p.lat, p.lng)).toList(),
          strokeWidth: 5.0,
          color: AppTheme.sprucePrimary,
          borderStrokeWidth: 2.0,
          borderColor: Colors.white,
        ),
    ];

    final startPt = pts[_startIdx];
    final endPt = pts[_endIdx];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // 1. Visual interactive trim map
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              height: 195,
              child: Stack(
                children: [
                  FlutterMap(
                    options: MapOptions(
                      initialCameraFit: CameraFit.bounds(
                        bounds: _computeBounds(pts),
                        padding: const EdgeInsets.all(28),
                        maxZoom: 16.5,
                      ),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'ro.pdfcamps.pdfpoints',
                        tileProvider: tileProvider,
                      ),
                      if (_showPistes)
                        TileLayer(
                          urlTemplate:
                              'https://tiles.opensnowmap.org/pistes/{z}/{x}/{y}.png',
                          userAgentPackageName: 'ro.pdfcamps.pdfpoints',
                          tileProvider: tileProvider,
                        ),
                      PolylineLayer(polylines: polylines),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: LatLng(startPt.lat, startPt.lng),
                            width: 28,
                            height: 28,
                            child: _TrimAnchorBadge(
                              label: 'S',
                              color: AppTheme.sprucePrimary,
                            ),
                          ),
                          Marker(
                            point: LatLng(endPt.lat, endPt.lng),
                            width: 28,
                            height: 28,
                            child: _TrimAnchorBadge(
                              label: 'F',
                              color: AppTheme.crimson,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Material(
                      color: _showPistes
                          ? AppTheme.sprucePrimary
                          : Colors.white.withValues(alpha: 0.92),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => setState(() => _showPistes = !_showPistes),
                        child: Padding(
                          padding: const EdgeInsets.all(7),
                          child: Icon(
                            Icons.downhill_skiing_rounded,
                            size: 18,
                            color: _showPistes
                                ? Colors.white
                                : AppTheme.sprucePrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Legend chip bottom-left
                  Positioned(
                    left: 8,
                    bottom: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 10,
                            height: 3.5,
                            color: AppTheme.sprucePrimary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            s.isRo ? 'Păstrat' : 'Kept',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.inkDark,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            width: 10,
                            height: 3.5,
                            color: AppTheme.crimson.withValues(alpha: 0.55),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            s.isRo ? 'Tăiat' : 'Trimmed',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.inkDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),

          // 2. Auto-trim suggestion banner (pre-applied with 1-tap reset to full track)
          if (widget.draft.suggestion.hasSuggestion) ...[
            Container(
              key: const Key('auto_trim_suggestion_banner'),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: AppTheme.sprucePrimary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppTheme.sprucePrimary.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.auto_fix_high_rounded,
                    size: 18,
                    color: AppTheme.sprucePrimary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.draft.suggestion.explanation(s.lang),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  TextButton(
                    key: const Key('trim_suggestion_toggle_btn'),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    onPressed: () {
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
                    child: Text(
                      _isAtFullTrack
                          ? (s.isRo ? 'Aplică sugestia' : 'Apply suggestion')
                          : (s.isRo ? 'Traseul complet' : 'Full track'),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],

          // 3. Interactive Dual-Thumb Range Slider (Start / End trim)
          Row(
            children: [
              Flexible(
                child: Text(
                  'S: ${timeFmt.format(startPt.timestamp.toLocal())}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.sprucePrimary,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${kept.length}/${pts.length} ${s.isRo ? 'pct' : 'pts'}',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  'F: ${timeFmt.format(endPt.timestamp.toLocal())}',
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.crimson,
                  ),
                ),
              ),
            ],
          ),
          if (maxIdx >= 2)
            RangeSlider(
              key: const Key('gpx_trim_range_slider'),
              min: 0,
              max: maxIdx.toDouble(),
              divisions: maxIdx,
              activeColor: AppTheme.sprucePrimary,
              inactiveColor: AppTheme.crimson.withValues(alpha: 0.25),
              values: RangeValues(_startIdx.toDouble(), _endIdx.toDouble()),
              onChanged: (rv) {
                int ns = rv.start.round().clamp(0, maxIdx - 1);
                int ne = rv.end.round().clamp(1, maxIdx);
                if (ne <= ns) {
                  if (ns < maxIdx) {
                    ne = ns + 1;
                  } else {
                    ns = ne - 1;
                  }
                }
                setState(() {
                  _startIdx = ns;
                  _endIdx = ne;
                });
              },
            ),

          // 4. Live recalculated stats
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _StatPill(
                icon: Icons.straighten_rounded,
                label: '${stats.distanceKm} km',
              ),
              _StatPill(
                icon: Icons.south_east_rounded,
                label: '${stats.verticalDropM.toInt()} m↓',
              ),
              _StatPill(
                icon: Icons.speed_rounded,
                label: '${stats.maxSpeedKmh} km/h',
              ),
              _StatPill(
                icon: Icons.timer_outlined,
                label: '${stats.durationMinutes} min',
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 5. Editable track name & Strava activity type
          TextFormField(
            key: const Key('gpx_track_name_input'),
            initialValue: _trackName,
            onChanged: (v) => _trackName = v,
            decoration: InputDecoration(
              labelText: s.isRo ? 'Titlu traseu (Strava)' : 'Track title (Strava)',
              isDense: true,
            ),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<GpxActivityType>(
            key: const Key('gpx_activity_type_dropdown'),
            value: _activityType,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: s.isRo ? 'Tip activitate Strava' : 'Strava activity type',
              isDense: true,
            ),
            items: GpxActivityType.values
                .map(
                  (t) => DropdownMenuItem(
                    value: t,
                    child: Text(
                      t.label(s.lang),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _activityType = v);
            },
          ),
          const SizedBox(height: 14),

          // 6. Save & Share / Download / Discard buttons
          FilledButton.icon(
            key: const Key('trim_save_and_share_btn'),
            onPressed: _busy ? null : _handleSaveAndShare,
            icon: _busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.ios_share_rounded, size: 19),
            label: Text(
              s.isRo ? 'Salvează & Share .gpx (Strava)' : 'Save & Share .gpx (Strava)',
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('trim_download_gpx_btn'),
                  onPressed: _busy ? null : _handleSaveAndDownload,
                  icon: const Icon(Icons.download_rounded, size: 18),
                  label: Text(
                    s.isRo ? 'Descarcă .gpx' : 'Download .gpx',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  key: const Key('trim_save_only_btn'),
                  onPressed: _busy ? null : _handleSaveOnly,
                  child: Text(
                    s.isRo ? 'Doar salvează' : 'Save only',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Center(
            child: TextButton.icon(
              key: const Key('trim_discard_btn'),
              style: TextButton.styleFrom(foregroundColor: AppTheme.crimson),
              onPressed: _busy ? null : () => _confirmDiscard(s),
              icon: const Icon(Icons.delete_outline, size: 18),
              label: Text(
                s.isRo ? 'Renunță și șterge traseul' : 'Discard track',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrimAnchorBadge extends StatelessWidget {
  final String label;
  final Color color;

  const _TrimAnchorBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2.2),
        boxShadow: const [
          BoxShadow(color: Color(0x40000000), blurRadius: 4),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _StatPill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: AppTheme.sprucePrimary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppTheme.sprucePrimary),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppTheme.sprucePrimary,
            ),
          ),
        ],
      ),
    );
  }
}
