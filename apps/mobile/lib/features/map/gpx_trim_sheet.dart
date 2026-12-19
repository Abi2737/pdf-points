import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart' hide Path;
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
  Camp? camp,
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
  final Camp? camp;
  final String defaultTrackName;
  final void Function(SavedGpxResult result) onDone;
  final Future<void> Function() onDiscardConfirmed;

  const _GpxTrimSheetBody({
    required this.draft,
    this.camp,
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

          // 3. Audio-style Interactive Elevation Trim Scrubber (Start / End handles)
          Row(
            children: [
              Flexible(
                child: Text(
                  startPt.altitudeM != 0
                      ? 'S: ${timeFmt.format(startPt.timestamp.toLocal())} · ${startPt.altitudeM.round()}m'
                      : 'S: ${timeFmt.format(startPt.timestamp.toLocal())}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.sprucePrimary,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '${kept.length}/${pts.length} ${s.isRo ? 'pct' : 'pts'}',
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                  fontSize: 11.5,
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  endPt.altitudeM != 0
                      ? 'F: ${timeFmt.format(endPt.timestamp.toLocal())} · ${endPt.altitudeM.round()}m'
                      : 'F: ${timeFmt.format(endPt.timestamp.toLocal())}',
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.crimson,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (maxIdx >= 1)
            ElevationTrimScrubber(
              key: const Key('gpx_elevation_trim_scrubber'),
              points: pts,
              startIndex: _startIdx,
              endIndex: _endIdx,
              isRo: s.isRo,
              onChanged: (ns, ne) {
                setState(() {
                  _startIdx = ns;
                  _endIdx = ne;
                });
              },
            ),
          const SizedBox(height: 10),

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

/// Audio-trimmer style elevation waveform scrubber with draggable left (Start) and right (End) handles.
/// Displays real GPS elevation profile (meters); gracefully falls back to speed profile (km/h)
/// if browser GPS provided flat 0m altitude so stationary tails remain visually unmistakable.
class ElevationTrimScrubber extends StatefulWidget {
  final List<GpxPoint> points;
  final int startIndex;
  final int endIndex;
  final bool isRo;
  final void Function(int startIndex, int endIndex) onChanged;

  const ElevationTrimScrubber({
    super.key,
    required this.points,
    required this.startIndex,
    required this.endIndex,
    required this.isRo,
    required this.onChanged,
  });

  @override
  State<ElevationTrimScrubber> createState() => _ElevationTrimScrubberState();
}

class _ElevationTrimScrubberState extends State<ElevationTrimScrubber> {
  static const double _handleWidth = 20.0;
  static const double _hitboxWidth = 38.0;
  static const double _scrubberHeight = 86.0;

  double _dragStartFrac = 0;
  double _dragStartDx = 0;

  ({List<double> values, double minVal, double maxVal, bool isElevation})
      _extractSeries() {
    final pts = widget.points;
    final alts = pts.map((p) => p.altitudeM).toList();
    final nonZeroAlts = alts.where((a) => a.isFinite && a != 0).toList();
    if (nonZeroAlts.length >= 2) {
      final minA = nonZeroAlts.reduce(math.min);
      final maxA = nonZeroAlts.reduce(math.max);
      if ((maxA - minA).abs() >= 2.0) {
        return (values: alts, minVal: minA, maxVal: maxA, isElevation: true);
      }
    }

    // Fallback: speed profile (km/h) when flat/no GPS barometer so stationary tails read as 0 bars
    final speeds = <double>[];
    for (int i = 0; i < pts.length; i++) {
      double kmh = pts[i].speedMps * 3.6;
      if (kmh <= 0.1 && i > 0) {
        final dt = pts[i]
                .timestamp
                .difference(pts[i - 1].timestamp)
                .inMilliseconds /
            1000.0;
        if (dt > 0.5) {
          final segM = GpxLogic.haversineMeters(
            pts[i - 1].lat,
            pts[i - 1].lng,
            pts[i].lat,
            pts[i].lng,
          );
          kmh = (segM / dt) * 3.6;
        }
      }
      speeds.add(kmh.clamp(0, 120));
    }
    final maxS = speeds.isEmpty ? 10.0 : math.max(5.0, speeds.reduce(math.max));
    return (values: speeds, minVal: 0.0, maxVal: maxS, isElevation: false);
  }

  int _fracToIndex(double frac, int maxIdx) =>
      (frac.clamp(0.0, 1.0) * maxIdx).round().clamp(0, maxIdx);

  @override
  Widget build(BuildContext context) {
    final maxIdx = math.max(1, widget.points.length - 1);
    final startFrac = (widget.startIndex / maxIdx).clamp(0.0, 1.0);
    final endFrac = (widget.endIndex / maxIdx).clamp(0.0, 1.0);
    final series = _extractSeries();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return LayoutBuilder(
      builder: (context, constraints) {
        final totalWidth = constraints.maxWidth;
        final usableWidth = math.max(40.0, totalWidth - _handleWidth * 2);
        final leftX = _handleWidth + startFrac * usableWidth;
        final rightX = _handleWidth + endFrac * usableWidth;

        return SizedBox(
          height: _scrubberHeight,
          width: totalWidth,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Waveform + dimmed trimmed overlays + selection top/bottom rails
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: CustomPaint(
                    painter: _ElevationWaveformPainter(
                      values: series.values,
                      minVal: series.minVal,
                      maxVal: series.maxVal,
                      startFrac: startFrac,
                      endFrac: endFrac,
                      handleWidth: _handleWidth,
                      isDark: isDark,
                    ),
                  ),
                ),
              ),

              // Top-left scale indicator (max elevation or speed fallback)
              Positioned(
                top: 4,
                left: _handleWidth + 6,
                child: IgnorePointer(
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                    decoration: BoxDecoration(
                      color: (isDark ? const Color(0xCC0E1719) : Colors.white)
                          .withValues(alpha: 0.82),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      series.isElevation
                          ? '${series.maxVal.round()} m'
                          : '${widget.isRo ? 'Viteză' : 'Speed'} · ${series.maxVal.round()} km/h',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        color: isDark
                            ? const Color(0xFFB5D2D2)
                            : AppTheme.sprucePrimary,
                      ),
                    ),
                  ),
                ),
              ),

              // Bottom-left min elevation label
              if (series.isElevation)
                Positioned(
                  bottom: 4,
                  left: _handleWidth + 6,
                  child: IgnorePointer(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 5, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: (isDark ? const Color(0xCC0E1719) : Colors.white)
                            .withValues(alpha: 0.82),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        '${series.minVal.round()} m',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? const Color(0xFF9BB4B4)
                              : AppTheme.spruceSeed,
                        ),
                      ),
                    ),
                  ),
                ),

              // Left draggable trim handle (Start)
              Positioned(
                left: (leftX - _handleWidth - (_hitboxWidth - _handleWidth) / 2)
                    .clamp(-(_hitboxWidth - _handleWidth) / 2,
                        totalWidth - _hitboxWidth),
                top: 0,
                bottom: 0,
                width: _hitboxWidth,
                child: GestureDetector(
                  key: const Key('trim_handle_start'),
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragStart: (d) {
                    _dragStartFrac = startFrac;
                    _dragStartDx = d.globalPosition.dx;
                  },
                  onHorizontalDragUpdate: (d) {
                    final deltaFrac =
                        (d.globalPosition.dx - _dragStartDx) / usableWidth;
                    final nextIdx =
                        _fracToIndex(_dragStartFrac + deltaFrac, maxIdx)
                            .clamp(0, widget.endIndex - 1);
                    if (nextIdx != widget.startIndex) {
                      widget.onChanged(nextIdx, widget.endIndex);
                    }
                  },
                  child: Center(
                    child: _AudioTrimHandle(
                      width: _handleWidth,
                      color: AppTheme.sprucePrimary,
                      isLeft: true,
                    ),
                  ),
                ),
              ),

              // Right draggable trim handle (End)
              Positioned(
                left: (rightX - (_hitboxWidth - _handleWidth) / 2)
                    .clamp(0.0, totalWidth - _hitboxWidth + (_hitboxWidth - _handleWidth) / 2),
                top: 0,
                bottom: 0,
                width: _hitboxWidth,
                child: GestureDetector(
                  key: const Key('trim_handle_end'),
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragStart: (d) {
                    _dragStartFrac = endFrac;
                    _dragStartDx = d.globalPosition.dx;
                  },
                  onHorizontalDragUpdate: (d) {
                    final deltaFrac =
                        (d.globalPosition.dx - _dragStartDx) / usableWidth;
                    final nextIdx =
                        _fracToIndex(_dragStartFrac + deltaFrac, maxIdx)
                            .clamp(widget.startIndex + 1, maxIdx);
                    if (nextIdx != widget.endIndex) {
                      widget.onChanged(widget.startIndex, nextIdx);
                    }
                  },
                  child: Center(
                    child: _AudioTrimHandle(
                      width: _handleWidth,
                      color: AppTheme.crimson,
                      isLeft: false,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AudioTrimHandle extends StatelessWidget {
  final double width;
  final Color color;
  final bool isLeft;

  const _AudioTrimHandle({
    required this.width,
    required this.color,
    required this.isLeft,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: double.infinity,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.horizontal(
          left: isLeft ? const Radius.circular(10) : const Radius.circular(3),
          right: isLeft ? const Radius.circular(3) : const Radius.circular(10),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 2,
              height: 22,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 3),
            Container(
              width: 2,
              height: 22,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ElevationWaveformPainter extends CustomPainter {
  final List<double> values;
  final double minVal;
  final double maxVal;
  final double startFrac;
  final double endFrac;
  final double handleWidth;
  final bool isDark;

  _ElevationWaveformPainter({
    required this.values,
    required this.minVal,
    required this.maxVal,
    required this.startFrac,
    required this.endFrac,
    required this.handleWidth,
    required this.isDark,
  });

  double _sampleAt(double t) {
    if (values.isEmpty) return 0;
    if (values.length == 1) return values.first;
    final pos = t.clamp(0.0, 1.0) * (values.length - 1);
    final lo = pos.floor().clamp(0, values.length - 1);
    final hi = pos.ceil().clamp(0, values.length - 1);
    final frac = pos - lo;
    return values[lo] * (1 - frac) + values[hi] * frac;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()
      ..color = isDark ? const Color(0xFF122023) : const Color(0xFFEAF1F3);
    canvas.drawRect(Offset.zero & size, bgPaint);

    // Subtle horizontal elevation reference lines
    final gridPaint = Paint()
      ..color = (isDark ? Colors.white : AppTheme.sprucePrimary)
          .withValues(alpha: 0.08)
      ..strokeWidth = 1;
    for (final frac in const [0.25, 0.5, 0.75]) {
      final y = size.height * frac;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final usableWidth = math.max(10.0, size.width - handleWidth * 2);
    final leftX = handleWidth + startFrac * usableWidth;
    final rightX = handleWidth + endFrac * usableWidth;

    // Draw audio-style vertical elevation waveform bars across the full track width
    const barWidth = 3.2;
    const gap = 1.8;
    const step = barWidth + gap;
    final barCount = math.max(12, (usableWidth / step).floor());
    final span = math.max(0.001, maxVal - minVal);
    final bottomY = size.height - 6.0;
    final maxBarH = size.height - 16.0;

    final keptBarPaint = Paint()..color = AppTheme.sprucePrimary;
    final trimmedBarPaint = Paint()
      ..color = (isDark ? Colors.white : AppTheme.inkDark)
          .withValues(alpha: 0.22);

    final contourPath = Path();
    bool startedContour = false;

    for (int i = 0; i < barCount; i++) {
      final t = barCount == 1 ? 0.0 : i / (barCount - 1);
      final x = handleWidth + t * usableWidth;
      final v = _sampleAt(t);
      final norm = ((v - minVal) / span).clamp(0.0, 1.0);
      final h = maxBarH * (0.12 + 0.88 * norm);
      final topY = bottomY - h;
      final isKept = t >= startFrac - 0.0001 && t <= endFrac + 0.0001;

      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x - barWidth / 2, topY, barWidth, h),
        const Radius.circular(2),
      );
      canvas.drawRRect(rect, isKept ? keptBarPaint : trimmedBarPaint);

      if (isKept) {
        if (!startedContour) {
          contourPath.moveTo(x, topY);
          startedContour = true;
        } else {
          contourPath.lineTo(x, topY);
        }
      }
    }

    // Crisp alpine ridge line along top of kept bars
    if (startedContour) {
      final contourPaint = Paint()
        ..color = isDark ? const Color(0xFF7FC0C0) : AppTheme.spruceDeep
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6;
      canvas.drawPath(contourPath, contourPaint);
    }

    // Dimmed crimson-tinted scrim over trimmed-out left & right tails
    final trimScrimPaint = Paint()
      ..color = AppTheme.crimson.withValues(alpha: 0.14);
    if (leftX > 0) {
      canvas.drawRect(Rect.fromLTWH(0, 0, leftX, size.height), trimScrimPaint);
    }
    if (rightX < size.width) {
      canvas.drawRect(
        Rect.fromLTWH(rightX, 0, size.width - rightX, size.height),
        trimScrimPaint,
      );
    }

    // Top & bottom selection rails connecting left & right trim handles
    final railPaint = Paint()
      ..color = AppTheme.sprucePrimary
      ..strokeWidth = 3.0;
    canvas.drawLine(Offset(leftX, 1.5), Offset(rightX, 1.5), railPaint);
    canvas.drawLine(
      Offset(leftX, size.height - 1.5),
      Offset(rightX, size.height - 1.5),
      railPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ElevationWaveformPainter oldDelegate) {
    return oldDelegate.startFrac != startFrac ||
        oldDelegate.endFrac != endFrac ||
        oldDelegate.values.length != values.length ||
        oldDelegate.isDark != isDark;
  }
}

