import 'package:flutter_core_ui/flutter_core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../core/constants/poiana_constants.dart';
import '../../core/providers/app_providers.dart';
import '../../core/providers/map_style_providers.dart';
import '../../core/providers/poiana_ski_map_provider.dart';
import '../../core/providers/tracking_controller.dart';
import '../../domain/logic/gpx_logic.dart';
import '../../domain/logic/poiana_tile_math.dart';
import '../../domain/models/poiana_ski_map_models.dart';
import '../../domain/models/tracking_models.dart';
import 'controllers/map_gps_actions_helper.dart';
import 'controllers/poiana_map_focus_helper.dart';
import 'sheets/alert_detail_sheet.dart';
import 'sheets/alerts_composer_sheet.dart';
import 'sheets/instructor_pin_sheet.dart';
import 'sheets/poiana_ski_explorer_sheet.dart';
import 'widgets/map_alert_helpers.dart';
import 'widgets/map_controls_column.dart';
import 'widgets/map_gpx_recording_bar.dart';
import 'widgets/map_markers_layer.dart';
import 'widgets/map_top_status_overlay.dart';
import 'widgets/poiana_map_canvas.dart';
import 'widgets/poiana_selected_feature_card.dart';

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

  void _toggleBaseMode() {
    final notifier = ref.read(mapBaseModeProvider.notifier);
    final next = ref.read(mapBaseModeProvider) == PoianaMapBaseMode.vector
        ? PoianaMapBaseMode.satellite
        : PoianaMapBaseMode.vector;
    notifier.setMode(next);
    final l10n = ref.read(l10nProvider);
    _showSnack(
      next == PoianaMapBaseMode.satellite
          ? l10n.mapBaseSatelliteTooltip
          : l10n.mapBaseVectorTooltip,
    );
  }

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

  void _focusSelection(PoianaMapSelection sel, PoianaSkiMapData data) {
    focusPoianaMapSelection(
      mapController: _mapController,
      selection: sel,
      data: data,
    );
  }

  void _selectMapFeature(PoianaMapSelection? sel) {
    ref.read(selectedMapFeatureProvider.notifier).state = sel;
    if (sel == null) return;
    if (!_showPistesLayer && sel.kind != PoianaSelectionKind.landmark) {
      setState(() => _showPistesLayer = true);
    }
    final data = ref.read(poianaSkiMapDataProvider).valueOrNull;
    if (data != null) {
      _focusSelection(sel, data);
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    AppSnackBar.instance.showInfo(msg);
  }

  void _focusRequestedTrack(String focusId, List<GpxTrack> savedTracks) {
    ref.read(trackingControllerProvider.notifier).requestMapFocusTrack(null);
    final match = savedTracks.where((t) => t.id == focusId).firstOrNull;
    if (match == null) return;
    setState(() => _highlightedTrackId = match.id);
    final pts = GpxLogic.decodePolyline(match.simplifiedPolyline);
    if (pts.isNotEmpty) {
      final mid = pts[pts.length ~/ 2];
      _centerMap(LatLng(mid.lat, mid.lng), zoom: 14.3);
    }
  }

  Future<void> _openTrimForDraft(GpxDraftForTrim draft) => openMapTrimForDraft(
        context: context,
        ref: ref,
        draft: draft,
        onCenterMap: _centerMap,
        onTrackHighlighted: (id) => setState(() => _highlightedTrackId = id),
        onSnack: _showSnack,
      );

  Future<void> _onToggleGpxRecording() => handleMapToggleGpxRecording(
        context: context,
        ref: ref,
        onCenterMap: _centerMap,
        onTrackHighlighted: (id) => setState(() => _highlightedTrackId = id),
        onSnack: _showSnack,
      );

  Future<void> _onCenterGps() => handleMapCenterGps(
        context: context,
        ref: ref,
        onCenterMap: _centerMap,
      );

  Future<void> _onToggleLocationShare() => handleMapToggleLocationShare(
        context: context,
        ref: ref,
      );

  @override
  Widget build(BuildContext context) {
    final l10n = ref.watch(l10nProvider);
    final bundle = ref.watch(activeCampBundleProvider).valueOrNull;
    final user = ref.watch(currentUserProvider).valueOrNull;
    final tracking = ref.watch(trackingControllerProvider);
    final tileProvider = ref.watch(mapTileProviderProvider);
    final baseMode = ref.watch(mapBaseModeProvider);
    final skiData = ref.watch(poianaSkiMapDataProvider).valueOrNull ??
        const PoianaSkiMapData();
    final selectedFeature = ref.watch(selectedMapFeatureProvider);
    final liftCatalog = ref.watch(poianaLiftsStatusProvider);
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

    // Auto-center the map once when the user's real GPS position arrives or when
    // a track focus is requested from Settings -> My GPX Tracks.
    ref.listen<TrackingState>(trackingControllerProvider, (prev, next) {
      if (prev?.currentPosition == null && next.currentPosition != null) {
        _centerMap(
          LatLng(next.currentPosition!.lat, next.currentPosition!.lng),
          zoom: 15.0,
        );
      }
      final focusId = next.pendingMapFocusTrackId;
      if (focusId != null && focusId != prev?.pendingMapFocusTrackId) {
        _focusRequestedTrack(focusId, savedTracks);
      }
    });

    if (tracking.pendingMapFocusTrackId != null) {
      final focusId = tracking.pendingMapFocusTrackId!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focusRequestedTrack(focusId, savedTracks);
      });
    }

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
          PoianaMapCanvas(
            mapController: _mapController,
            initialCenter: _poianaCenter,
            initialRotation: _kPostavaruUpRotation,
            currentZoom: _currentZoom,
            baseMode: baseMode,
            postavaruUp: _postavaruUp,
            showPistesLayer: _showPistesLayer,
            tileProvider: tileProvider,
            polylines: polylines,
            markers: markers,
            onZoomChanged: (qZoom) {
              if (mounted && (qZoom - _currentZoom).abs() >= 0.25) {
                setState(() => _currentZoom = qZoom);
              }
            },
            onSelectFeature: _selectMapFeature,
          ),
          MapTopStatusOverlay(
            tracking: tracking,
            statusText: statusText,
            selectedFeatureLabel:
                resolvePoianaSelectionLabel(selectedFeature, skiData),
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
            onOpenSkiExplorer: () => showPoianaSkiExplorerSheet(
              context: context,
              data: skiData,
              liftCatalog: liftCatalog,
              currentSelection: selectedFeature,
              l10n: l10n,
              onSelected: _selectMapFeature,
            ),
            onClearSelectedFeature: selectedFeature != null
                ? () => _selectMapFeature(null)
                : null,
            onOpenRecoveredDraft: _openTrimForDraft,
            onOpenBatterySettings: () => ref
                .read(trackingControllerProvider.notifier)
                .openBatteryOptimizationSettings(),
            onDismissBatteryTip: () => ref
                .read(trackingControllerProvider.notifier)
                .dismissBatteryOptimizationTip(),
          ),
          MapControlsColumn(
            baseMode: baseMode,
            postavaruUp: _postavaruUp,
            showPistesLayer: _showPistesLayer,
            hasCurrentPosition: tracking.currentPosition != null,
            savedTracksCount: savedTracks.length + tracking.pendingDrafts.length,
            hasHighlightedTrack: _highlightedTrackId != null,
            surfaceCardColor: surfaceCardColor,
            borderColor: borderColor,
            l10n: l10n,
            onToggleBaseMode: _toggleBaseMode,
            onToggleOrientation: _toggleOrientation,
            onTogglePistes: () =>
                setState(() => _showPistesLayer = !_showPistesLayer),
            onCenterGps: _onCenterGps,
            onOpenGpxTracks: () => openMapGpxTracksSheet(
              context: context,
              ref: ref,
              savedTracks: savedTracks,
              contextTitle: contextTitle,
              hasCamp: hasCamp,
              campId: bundle?.camp.id,
              currentUserUid: user?.uid,
              canManageCamp: hasCamp &&
                  (user.isAdmin || bundle.camp.managerIds.contains(user.uid)),
              highlightedTrackId: _highlightedTrackId,
              onCenterMap: _centerMap,
              onTrackHighlighted: (id) {
                if (mounted) setState(() => _highlightedTrackId = id);
              },
              onSnack: _showSnack,
              onOpenDraft: _openTrimForDraft,
            ),
          ),
          if (selectedFeature != null)
            PoianaSelectedFeatureCard(
              data: skiData,
              selection: selectedFeature,
              liftCatalog: liftCatalog,
              surfaceCardColor: surfaceCardColor,
              borderColor: borderColor,
              l10n: l10n,
              onFocus: () => _focusSelection(selectedFeature, skiData),
              onClear: () => _selectMapFeature(null),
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
