import 'package:flutter_core_ui/flutter_core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../core/constants/poiana_constants.dart';
import '../../core/providers/app_providers.dart';
import '../../core/providers/tracking_controller.dart';
import '../../domain/logic/gpx_logic.dart';
import '../../domain/logic/poiana_tile_math.dart';
import '../../domain/models/tracking_models.dart';
import 'gpx_trim_sheet.dart';
import 'sheets/alert_detail_sheet.dart';
import 'sheets/alerts_composer_sheet.dart';
import 'sheets/gpx_tracks_sheet.dart';
import 'sheets/instructor_pin_sheet.dart';
import 'sheets/location_permission_sheet.dart';
import 'widgets/map_alert_helpers.dart';
import 'widgets/map_controls_column.dart';
import 'widgets/map_gpx_recording_bar.dart';
import 'widgets/map_markers_layer.dart';
import 'widgets/map_top_status_overlay.dart';
import 'widgets/poiana_map_labels_layer.dart';

/// Unified full-screen "Hartă & GPX" tab (Postăvarul-Up default + upright labels).
class MapAlertsScreen extends ConsumerStatefulWidget {
  const MapAlertsScreen({super.key});

  @override
  ConsumerState<MapAlertsScreen> createState() => _MapAlertsScreenState();
}

class _MapAlertsScreenState extends ConsumerState<MapAlertsScreen> {
  static const _poianaCenter = LatLng(kPoianaGeofenceLat, kPoianaGeofenceLng);
  static const double _kPostavaruUpRotation = 180.0;

  final MapController _mapController = MapController();
  bool _postavaruUp = true;
  bool _showPistesLayer = true;
  double _currentZoom = 13.7;
  String? _highlightedTrackId;

  void _toggleOrientation() {
    final next = !_postavaruUp;
    setState(() => _postavaruUp = next);
    try {
      _mapController.rotate(next ? _kPostavaruUpRotation : 0.0);
    } catch (_) {}
    final l10n = ref.read(l10nProvider);
    _showSnack(
      next
          ? l10n.mapOrientationPostavaruUpTooltip
          : l10n.mapOrientationNorthUpTooltip,
    );
  }

  void _centerMap(LatLng target, {double zoom = 14.4}) {
    try {
      _mapController.move(target, zoom);
    } catch (_) {
      // Safe guard if map hasn't finished initial layout in tests
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    AppSnackBar.instance.showInfo(msg);
  }

  Future<void> _openTrimForDraft(GpxDraftForTrim draft) async {
    final bundle = ref.read(activeCampBundleProvider).valueOrNull;
    final user = ref.read(currentUserProvider).valueOrNull;
    final day = bundle != null
        ? ref.read(effectiveSkiDayProvider)
        : DateTime.now().toIso8601String().substring(0, 10);
    final l10n = ref.read(l10nProvider);
    if (!mounted) return;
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

    if (saved == null || !mounted) return;
    setState(() => _highlightedTrackId = saved.track.id);
    final pts = GpxLogic.decodePolyline(saved.track.simplifiedPolyline);
    if (pts.isNotEmpty) {
      final mid = pts[pts.length ~/ 2];
      _centerMap(LatLng(mid.lat, mid.lng), zoom: 14.4);
    }
    _showSnack(
      l10n.gpxSavedSnack(
        '${saved.track.stats.distanceKm}',
        saved.track.stats.verticalDropM.toInt(),
      ),
    );
  }

  Future<void> _onToggleGpxRecording() async {
    final l10n = ref.read(l10nProvider);
    final tracking = ref.read(trackingControllerProvider);
    final ctrl = ref.read(trackingControllerProvider.notifier);

    if (!tracking.isRecordingGpx) {
      final started = await ctrl.startGpxRecording();
      if (!mounted) return;
      final after = ref.read(trackingControllerProvider);
      if (after.currentPosition != null) {
        _centerMap(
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
          onRetry: _onToggleGpxRecording,
        );
      } else {
        _showSnack(l10n.realGpsStartedSnack);
      }
      return;
    }

    final draft = await ctrl.stopRecordingForReview();
    if (!mounted) return;
    if (draft == null) {
      _showSnack(l10n.trackTooShortSnack);
      return;
    }
    await _openTrimForDraft(draft);
  }

  Future<void> _onCenterGps() async {
    final cur = ref.read(trackingControllerProvider).currentPosition;
    if (cur != null) {
      _centerMap(LatLng(cur.lat, cur.lng), zoom: 15.2);
      return;
    }
    final fetched = await ref
        .read(trackingControllerProvider.notifier)
        .fetchCurrentRealLocation();
    if (!mounted) return;
    if (fetched != null) {
      _centerMap(LatLng(fetched.lat, fetched.lng), zoom: 15.2);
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
        if (again != null && mounted) {
          _centerMap(LatLng(again.lat, again.lng), zoom: 15.2);
        }
      },
    );
  }

  Future<void> _onToggleLocationShare() async {
    final ok = await ref
        .read(trackingControllerProvider.notifier)
        .toggleLocationSharing();
    if (!ok && mounted) {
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

  @override
  Widget build(BuildContext context) {
    final l10n = ref.watch(l10nProvider);
    final bundle = ref.watch(activeCampBundleProvider).valueOrNull;
    final user = ref.watch(currentUserProvider).valueOrNull;
    final tracking = ref.watch(trackingControllerProvider);
    final tileProvider = ref.watch(mapTileProviderProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasCamp = bundle != null && user != null;

    final savedTracks =
        hasCamp ? bundle.gpxTracks : tracking.personalGpxTracks;
    final contextTitle = hasCamp ? bundle.camp.name : 'PdF Points Solo';

    final openAlerts = hasCamp
        ? bundle.alerts.where((a) => a.status == 'open').toList()
        : const <CampAlert>[];
    final otherInstructors = hasCamp
        ? bundle.liveLocations
            .where((l) => l.instructorUid != user.uid)
            .toList()
        : const <LiveLocation>[];

    final polylines = buildMapPolylines(
      savedTracks: savedTracks,
      highlightedTrackId: _highlightedTrackId,
      activeTrackPoints: tracking.activeTrackPoints,
    );

    final markers = buildMapMarkers(
      otherInstructors: otherInstructors,
      openAlerts: openAlerts,
      tracking: tracking,
      l10n: l10n,
      onInstructorTap: hasCamp
          ? (loc) => showInstructorPinSheet(
                context: context,
                loc: loc,
                bundle: bundle,
                l10n: l10n,
                onCenterMap: _centerMap,
              )
          : null,
      onAlertTap: hasCamp
          ? (alert) => showAlertDetailSheet(
                context: context,
                ref: ref,
                alert: alert,
                bundle: bundle,
                l10n: l10n,
              )
          : null,
    );

    // Auto-center the map once when the user's real GPS position arrives for the first time
    ref.listen<TrackingState>(trackingControllerProvider, (prev, next) {
      if (prev?.currentPosition == null && next.currentPosition != null) {
        _centerMap(
          LatLng(next.currentPosition!.lat, next.currentPosition!.lng),
          zoom: 15.0,
        );
      }
    });

    final surfaceCardColor =
        isDark ? const Color(0xF5132020) : Colors.white.withValues(alpha: 0.96);
    final borderColor =
        isDark ? const Color(0xFF283D42) : const Color(0xFFD5E0E5);
    final statusText = resolveMapStatusText(
      tracking: tracking,
      hasCamp: hasCamp,
      savedTracksCount: savedTracks.length,
      otherInstructorsCount: otherInstructors.length,
      l10n: l10n,
    );

    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _poianaCenter,
              initialZoom: 13.7,
              initialRotation: _kPostavaruUpRotation,
              minZoom: 11,
              maxZoom: 18,
              onPositionChanged: (camera, _) {
                final qZoom = (camera.zoom * 4).round() / 4.0;
                if ((qZoom - _currentZoom).abs() < 0.25 || !mounted) return;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted && (qZoom - _currentZoom).abs() >= 0.25) {
                    setState(() => _currentZoom = qZoom);
                  }
                });
              },
            ),
            children: [
              TileLayer(
                key: ValueKey(_postavaruUp ? 'voyager_nolabels' : 'osm'),
                urlTemplate: _postavaruUp
                    ? PoianaTileLayerId.baseNoLabels.urlTemplate
                    : PoianaTileLayerId.osm.urlTemplate,
                userAgentPackageName: 'ro.pdfcamps.pdfpoints',
                tileProvider: tileProvider,
              ),
              if (_showPistesLayer)
                TileLayer(
                  urlTemplate: PoianaTileLayerId.pistes.urlTemplate,
                  userAgentPackageName: 'ro.pdfcamps.pdfpoints',
                  tileProvider: tileProvider,
                ),
              if (polylines.isNotEmpty) PolylineLayer(polylines: polylines),
              PoianaMapLabelsLayer(
                zoom: _currentZoom,
                showPisteAndLiftLabels: _showPistesLayer,
              ),
              if (markers.isNotEmpty) MarkerLayer(markers: markers),
            ],
          ),
          MapTopStatusOverlay(
            tracking: tracking,
            statusText: statusText,
            surfaceCardColor: surfaceCardColor,
            borderColor: borderColor,
            l10n: l10n,
            onStatusTap: () {
              final cur = tracking.currentPosition;
              if (cur != null) {
                _centerMap(LatLng(cur.lat, cur.lng), zoom: 15.0);
              } else {
                _centerMap(_poianaCenter, zoom: 13.6);
              }
            },
            onOpenRecoveredDraft: _openTrimForDraft,
          ),
          MapControlsColumn(
            postavaruUp: _postavaruUp,
            showPistesLayer: _showPistesLayer,
            hasCurrentPosition: tracking.currentPosition != null,
            savedTracksCount: savedTracks.length,
            hasHighlightedTrack: _highlightedTrackId != null,
            surfaceCardColor: surfaceCardColor,
            borderColor: borderColor,
            l10n: l10n,
            onToggleOrientation: _toggleOrientation,
            onTogglePistes: () =>
                setState(() => _showPistesLayer = !_showPistesLayer),
            onCenterGps: _onCenterGps,
            onOpenGpxTracks: () => showGpxTracksSheet(
              context: context,
              sourceTracks: savedTracks,
              l10n: l10n,
              highlightedTrackId: _highlightedTrackId,
              onShowOnMap: (t) {
                setState(() => _highlightedTrackId = t.id);
                final pts = GpxLogic.decodePolyline(t.simplifiedPolyline);
                if (pts.isNotEmpty) {
                  final mid = pts[pts.length ~/ 2];
                  _centerMap(LatLng(mid.lat, mid.lng), zoom: 14.1);
                }
              },
              onExportTrack: (t, {preferDirectDownload = false}) =>
                  exportMapTrackGpx(
                track: t,
                campName: contextTitle,
                l10n: ref.read(l10nProvider),
                onSnack: _showSnack,
                preferDirectDownload: preferDirectDownload,
              ),
            ),
          ),
          MapGpxRecordingBar(
            tracking: tracking,
            hasCamp: hasCamp,
            openAlertsCount: openAlerts.length,
            surfaceCardColor: surfaceCardColor,
            borderColor: borderColor,
            l10n: l10n,
            onToggleGpxRecording: _onToggleGpxRecording,
            onToggleLocationShare: _onToggleLocationShare,
            onOpenAlertsSheet: () {
              if (!hasCamp) return;
              showAlertsComposerSheet(
                context: context,
                ref: ref,
                bundle: bundle,
                user: user,
                l10n: l10n,
                onCenterMap: _centerMap,
                onSnack: _showSnack,
              );
            },
          ),
        ],
      ),
    );
  }
}
