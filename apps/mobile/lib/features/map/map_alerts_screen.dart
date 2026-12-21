import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

import '../../core/constants/poiana_constants.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/providers/app_providers.dart';
import '../../core/providers/tracking_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_modal.dart';
import '../../core/utils/gpx_platform_helper.dart';
import '../../domain/logic/gpx_logic.dart';
import '../../domain/models/camp_models.dart';
import '../../domain/models/tracking_models.dart';
import '../../domain/repositories/camp_repository.dart';
import 'gpx_trim_sheet.dart';

/// Unified full-screen "Hartă & GPX" tab:
/// - Interactive OpenStreetMap + toggleable OpenSnowMap Pistes overlay (Poiana Brașov runs & lifts)
/// - Live GPX polyline + today's/selected saved GPX tracks
/// - Compact circular instructor pins (3-min refresh, 30s in 20-min Search Boost)
/// - Compact floating Alert button (2-page WoltModalSheet with Participant Picker [own group first] + 1-tap WhatsApp)
/// - GPX History & Strava .gpx export WoltModalSheet
class MapAlertsScreen extends ConsumerStatefulWidget {
  const MapAlertsScreen({super.key});

  @override
  ConsumerState<MapAlertsScreen> createState() => _MapAlertsScreenState();
}

class _MapAlertsScreenState extends ConsumerState<MapAlertsScreen> {
  static const _uuid = Uuid();
  static const _poianaCenter = LatLng(kPoianaGeofenceLat, kPoianaGeofenceLng);

  final MapController _mapController = MapController();
  bool _showPistesLayer = true;
  String? _highlightedTrackId;

  Color _alertColor(AlertType type) {
    switch (type) {
      case AlertType.emergency:
        return AppTheme.crimson;
      case AlertType.lostParticipant:
        return AppTheme.amber;
      case AlertType.lowPoints:
      case AlertType.meetup:
        return AppTheme.sprucePrimary;
    }
  }

  IconData _alertIcon(AlertType type) {
    switch (type) {
      case AlertType.emergency:
        return Icons.emergency_rounded;
      case AlertType.lostParticipant:
        return Icons.person_search_rounded;
      case AlertType.lowPoints:
        return Icons.credit_card_off_rounded;
      case AlertType.meetup:
        return Icons.place_rounded;
    }
  }

  String _alertLabel(AlertType type, AppStrings s) {
    switch (type) {
      case AlertType.lostParticipant:
        return s.alertLost;
      case AlertType.emergency:
        return s.alertEmergency;
      case AlertType.meetup:
        return s.alertMeetup;
      case AlertType.lowPoints:
        return s.alertLowPoints;
    }
  }

  String _initials(String fullName) {
    final parts = fullName.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  String _firstName(String fullName) {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    return parts.isNotEmpty ? parts.first : fullName;
  }

  String _relativeMinutes(String iso, AppStrings s) {
    final dt = DateTime.tryParse(iso);
    if (dt == null) return '';
    final diff = DateTime.now().toUtc().difference(dt.toUtc());
    final mins = diff.inMinutes;
    if (mins < 1) return s.isRo ? 'acum' : 'now';
    if (mins < 60) return '${mins}m';
    final hrs = diff.inHours;
    return '${hrs}h';
  }

  void _centerMap(LatLng target, {double zoom = 14.4}) {
    try {
      _mapController.move(target, zoom);
    } catch (_) {
      // Safe guard if map hasn't finished initial layout in tests
    }
  }

  Future<void> _shareAlertOnWhatsApp({
    required CampAlert alert,
    required CampBundle bundle,
    required AppStrings s,
  }) async {
    Participant? participant;
    if (alert.participantId != null) {
      for (final p in bundle.participants) {
        if (p.id == alert.participantId) {
          participant = p;
          break;
        }
      }
    }
    final text = GpxLogic.formatAlertWhatsAppMessage(
      alert: alert,
      participant: participant,
      campName: bundle.camp.name,
      lang: s.lang,
    );
    try {
      await Share.share(text);
    } catch (_) {
      // Headless test environments have no platform share handler
    }
  }

  Future<void> _exportTrackGpx({
    required GpxTrack track,
    required String campName,
    String? prebuiltXml,
    bool preferDirectDownload = false,
  }) async {
    final xml = prebuiltXml ?? _rebuildXmlFromTrack(track, campName);
    final fileName =
        '${track.day}_${track.groupName ?? track.instructorName}_${track.id}.gpx'
            .replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');

    if (preferDirectDownload) {
      final downloaded = downloadGpxInBrowser(
        filename: fileName,
        xmlContent: xml,
      );
      if (downloaded) {
        final s = ref.read(stringsProvider);
        _showSnack(
          s.isRo
              ? 'Fișier descărcat: $fileName (încarcă-l direct în Strava).'
              : 'Downloaded: $fileName (ready for Strava upload).',
        );
        return;
      }
    }

    try {
      await Share.shareXFiles(
        [
          XFile.fromData(
            Uint8List.fromList(utf8.encode(xml)),
            name: fileName,
            mimeType: 'application/gpx+xml',
          ),
        ],
        subject: 'GPX Strava — $campName (${track.day})',
        text:
            '${track.groupName ?? track.instructorName} · ${track.stats.distanceKm} km · ${track.stats.verticalDropM.toInt()}m↓',
      );
    } catch (_) {
      final downloaded = downloadGpxInBrowser(
        filename: fileName,
        xmlContent: xml,
      );
      if (!downloaded) {
        try {
          await Share.share(xml, subject: fileName);
        } catch (_) {}
      }
    }
  }

  String _rebuildXmlFromTrack(GpxTrack track, String campName) {
    final coords = GpxLogic.decodePolyline(track.simplifiedPolyline);
    final start = DateTime.tryParse(track.startedAt) ?? DateTime.now().toUtc();
    final points = <GpxPoint>[];
    for (int i = 0; i < coords.length; i++) {
      points.add(
        GpxPoint(
          lat: coords[i].lat,
          lng: coords[i].lng,
          altitudeM: 0,
          timestamp: start.add(Duration(seconds: i * 45)),
        ),
      );
    }
    return GpxLogic.buildGpxXml(
      trackName:
          '$campName · ${track.groupName ?? track.instructorName} (${track.day})',
      points: points,
    );
  }

  Future<void> _openTrimForDraft(GpxDraftForTrim draft) async {
    final bundle = ref.read(activeCampBundleProvider).valueOrNull;
    final user = ref.read(currentUserProvider).valueOrNull;
    final day = bundle != null
        ? ref.read(effectiveSkiDayProvider)
        : DateTime.now().toIso8601String().substring(0, 10);
    final s = ref.read(stringsProvider);
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();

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
      s.isRo
          ? 'GPX salvat: ${saved.track.stats.distanceKm} km · ${saved.track.stats.verticalDropM.toInt()}m↓'
          : 'GPX saved: ${saved.track.stats.distanceKm} km · ${saved.track.stats.verticalDropM.toInt()}m↓',
    );
  }

  Future<void> _showLocationPermissionSheet({
    required GpsErrorKind? errorKind,
    required Future<void> Function() onRetry,
    bool allowDemoSimulate = false,
  }) async {
    final s = ref.read(stringsProvider);
    final isDemo = ref.read(isDemoModeProvider);
    final isIos = defaultTargetPlatform == TargetPlatform.iOS;

    String title;
    String subtitle;
    switch (errorKind) {
      case GpsErrorKind.serviceDisabled:
        title = s.isRo ? 'GPS dezactivat' : 'Location services off';
        subtitle = s.isRo
            ? 'Activează serviciul de localizare (GPS) al telefonului pentru a înregistra traseul.'
            : 'Enable device Location Services (GPS) to record your track.';
      case GpsErrorKind.signalUnavailable:
        title = s.isRo ? 'Semnal GPS indisponibil' : 'GPS signal unavailable';
        subtitle = s.isRo
            ? 'Nu am primit încă o coordonată GPS. Încearcă afară sau lângă o fereastră și verifică dacă Location este pornit.'
            : 'Could not get a GPS fix yet. Try outdoors or near a window and check that Location is enabled.';
      case GpsErrorKind.permissionDenied:
        title = s.isRo ? 'Permisiune GPS necesară' : 'Location permission needed';
        subtitle = s.isRo
            ? 'Permite accesul la locație ca să putem înregistra traseul tău GPX real.'
            : 'Allow location access so we can record your real GPX track.';
      case GpsErrorKind.permissionBlocked:
      case null:
        title = s.isRo ? 'Acces la locație blocat' : 'Location access blocked';
        subtitle = s.isRo
            ? 'Accesul la GPS a fost blocat anterior pentru această aplicație / pagină.'
            : 'Location access was previously blocked for this app / site.';
    }

    final pwaSteps = isIos
        ? (s.isRo
            ? '1. Deschide Settings → Privacy & Security → Location Services → Safari Websites → While Using.\n2. Revino în PdF Points și apasă „Reîncearcă GPS”.'
            : '1. Open Settings → Privacy & Security → Location Services → Safari Websites → While Using.\n2. Return to PdF Points and tap "Retry GPS".')
        : (s.isRo
            ? '1. Ține apăsat pe iconița PdF Points de pe ecran (sau apasă iconița de lângă bara de adresă în Chrome) → App info / Site settings → Permissions → Location → Allow.\n2. Revino aici și apasă „Reîncearcă GPS”.'
            : '1. Long-press the PdF Points app icon (or tap the icon next to the URL bar in Chrome) → App info / Site settings → Permissions → Location → Allow.\n2. Return here and tap "Retry GPS".');

    await WoltModalSheet.show<void>(
      context: context,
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
                                s.isRo
                                    ? 'Cum activezi în PWA (browserul nu permite deschiderea automată a Setărilor):'
                                    : 'How to enable in PWA (browsers block opening OS Settings directly):',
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
                    label: Text(
                      s.isRo ? 'Deschide Setările' : 'Open Settings',
                    ),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    key: const Key('retry_gps_btn'),
                    onPressed: () async {
                      Navigator.of(sheetCtx).pop();
                      await onRetry();
                    },
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(s.isRo ? 'Reîncearcă GPS' : 'Retry GPS'),
                  ),
                ] else ...[
                  FilledButton.icon(
                    key: const Key('retry_gps_btn'),
                    onPressed: () async {
                      Navigator.of(sheetCtx).pop();
                      await onRetry();
                    },
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(s.isRo ? 'Reîncearcă GPS' : 'Retry GPS'),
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
                    label: Text(
                      s.isRo
                          ? 'Testează cu traseu Demo simulat'
                          : 'Test with simulated Demo track',
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _onToggleGpxRecording() async {
    final s = ref.read(stringsProvider);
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
        await _showLocationPermissionSheet(
          errorKind: after.gpsErrorKind,
          allowDemoSimulate: true,
          onRetry: _onToggleGpxRecording,
        );
      } else {
        _showSnack(
          s.isRo
              ? 'GPS real pornit — traseul se salvează local la fiecare punct.'
              : 'Real GPS started — track auto-saves locally on every point.',
        );
      }
      return;
    }

    final draft = await ctrl.stopRecordingForReview();
    if (!mounted) return;
    if (draft == null) {
      _showSnack(
        s.isRo
            ? 'Traseu prea scurt (minim 2 puncte GPS). Mișcă-te câțiva metri și încearcă din nou.'
            : 'Track too short (minimum 2 GPS points). Move a few meters and try again.',
      );
      return;
    }
    await _openTrimForDraft(draft);
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 84),
        content: Text(msg),
      ),
    );
  }

  /// Opens compact detail modal for a tapped instructor pin.
  Future<void> _openInstructorPinSheet(
    LiveLocation loc,
    CampBundle bundle,
    AppStrings s,
  ) async {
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
                      _MetaChip(
                        icon: Icons.groups_rounded,
                        label: '${s.isRo ? 'Grupa' : 'Group'} ${loc.groupName}',
                      ),
                    _MetaChip(
                      icon: Icons.schedule_rounded,
                      label: _relativeMinutes(loc.updatedAt, s),
                    ),
                    if (loc.altitudeMeters != null)
                      _MetaChip(
                        icon: Icons.terrain_rounded,
                        label: '${loc.altitudeMeters!.round()} m',
                      ),
                    if (loc.batteryPercent != null)
                      _MetaChip(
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
                          '${s.isRo ? 'Ultima instalație' : 'Last lift'}: ${loc.lastLiftName}',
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
                          _centerMap(LatLng(loc.lat, loc.lng), zoom: 15.2);
                        },
                        icon: const Icon(Icons.center_focus_strong_rounded, size: 18),
                        label: Text(s.isRo ? 'Centrează' : 'Center'),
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
                          label: Text(s.isRo ? 'Sună' : 'Call'),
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

  /// Opens compact detail modal for a tapped alert pin on the map.
  Future<void> _openAlertDetailSheet(
    CampAlert alert,
    CampBundle bundle,
    AppStrings s,
  ) async {
    final color = _alertColor(alert.type);
    await WoltModalSheet.show<void>(
      context: context,
      modalTypeBuilder: appModalTypeBuilder,
      pageListBuilder: (sheetCtx) => [
        WoltModalSheetPage(
          hasSabGradient: false,
          topBarTitle: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(_alertIcon(alert.type), color: color, size: 20),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  _alertLabel(alert.type, s),
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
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
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${alert.createdByName} · ${_relativeMinutes(alert.createdAt, s)}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Theme.of(sheetCtx).colorScheme.onSurfaceVariant,
                  ),
                ),
                if (alert.participantName != null &&
                    alert.participantName!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.person_rounded, size: 16, color: color),
                        const SizedBox(width: 6),
                        Text(
                          alert.participantName!,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: color,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (alert.message.trim().isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(alert.message, style: const TextStyle(fontSize: 15)),
                ],
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          await ref.read(campRepositoryProvider).resolveAlert(
                                campId: bundle.camp.id,
                                alertId: alert.id,
                              );
                          if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                        },
                        icon: const Icon(Icons.check_circle_outline, size: 18),
                        label: Text(s.resolve),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () async {
                          Navigator.of(sheetCtx).pop();
                          await _shareAlertOnWhatsApp(
                            alert: alert,
                            bundle: bundle,
                            s: s,
                          );
                        },
                        icon: const Icon(Icons.share_rounded, size: 18),
                        label: const Text('WhatsApp'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Opens compact 2-page WoltModalSheet for Alerts + Participant Picker (own group FIRST) + WhatsApp.
  Future<void> _openAlertsComposerSheet(
    CampBundle bundle,
    AppUser user,
    AppStrings s,
  ) async {
    final pageIndexNotifier = ValueNotifier<int>(0);
    AlertType selectedType = AlertType.lostParticipant;
    Participant? selectedParticipant;
    String searchQuery = '';
    String note = '';

    final myGroup = bundle.groups
        .where((g) => g.instructorUid == user.uid)
        .firstOrNull;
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
      required bool alsoShareWhatsApp,
    }) async {
      final pos = ref.read(trackingControllerProvider).currentPosition;
      final lat = pos?.lat ?? kPoianaGeofenceLat;
      final lng = pos?.lng ?? kPoianaGeofenceLng;

      final defaultMsg = _defaultAlertMessage(selectedType, selectedParticipant, s);
      final finalMsg = note.trim().isEmpty ? defaultMsg : note.trim();

      final alert = CampAlert(
        id: 'al-${_uuid.v4().substring(0, 8)}',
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

      await ref.read(campRepositoryProvider).addAlert(
            campId: bundle.camp.id,
            alert: alert,
          );

      if (sheetCtx.mounted) {
        Navigator.of(sheetCtx).pop();
      }
      _centerMap(LatLng(lat, lng), zoom: 14.8);

      // Automatically activate 20-min Search Boost in background for lost student or emergency
      if (selectedType == AlertType.lostParticipant ||
          selectedType == AlertType.emergency) {
        unawaited(
          ref.read(trackingControllerProvider.notifier).activateSearchBoost(),
        );
      }

      if (alsoShareWhatsApp) {
        await _shareAlertOnWhatsApp(alert: alert, bundle: bundle, s: s);
      } else {
        _showSnack(
          s.isRo
              ? 'Pin alertă adăugat pe hartă.'
              : 'Alert pin added to the map.',
        );
      }
    }

    await WoltModalSheet.show<void>(
      context: context,
      pageIndexNotifier: pageIndexNotifier,
      modalTypeBuilder: appModalTypeBuilder,
      onModalDismissedWithBarrierTap: () => Navigator.of(context).pop(),
      pageListBuilder: (sheetCtx) {
        final theme = Theme.of(sheetCtx);
        return [
          // PAGE 0: Active alerts (compact) + 4 compact alert types + 20-min Search Boost toggle
          WoltModalSheetPage(
            hasSabGradient: false,
            topBarTitle: Text(
              s.isRo ? 'Alerte & Coordonare' : 'Alerts & Coordination',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            isTopBarLayerAlwaysVisible: true,
            trailingNavBarWidget: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.of(sheetCtx).pop(),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (openAlerts.isNotEmpty) ...[
                    Text(
                      '${s.activeAlerts} (${openAlerts.length})',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...openAlerts.map((a) {
                      final col = _alertColor(a.type);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: col.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: col.withValues(alpha: 0.3)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(_alertIcon(a.type), color: col, size: 18),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      a.participantName != null
                                          ? '${_alertLabel(a.type, s)} · ${a.participantName}'
                                          : '${_alertLabel(a.type, s)} · ${a.createdByName}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                  if (a.lat != null && a.lng != null)
                                    IconButton(
                                      tooltip: s.isRo ? 'Arată pe hartă' : 'Show on map',
                                      visualDensity: VisualDensity.compact,
                                      icon: const Icon(Icons.my_location_rounded, size: 18),
                                      onPressed: () {
                                        Navigator.of(sheetCtx).pop();
                                        _centerMap(LatLng(a.lat!, a.lng!), zoom: 15.2);
                                      },
                                    ),
                                  IconButton(
                                    tooltip: 'WhatsApp',
                                    visualDensity: VisualDensity.compact,
                                    icon: const Icon(Icons.share_rounded, size: 18),
                                    onPressed: () => _shareAlertOnWhatsApp(
                                      alert: a,
                                      bundle: bundle,
                                      s: s,
                                    ),
                                  ),
                                  TextButton(
                                    key: Key('resolve_alert_${a.id}'),
                                    style: TextButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                      padding: const EdgeInsets.symmetric(horizontal: 8),
                                    ),
                                    onPressed: () async {
                                      await ref.read(campRepositoryProvider).resolveAlert(
                                            campId: bundle.camp.id,
                                            alertId: a.id,
                                          );
                                      if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                                    },
                                    child: Text(s.resolve),
                                  ),
                                ],
                              ),
                              if (a.message.trim().isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 2, left: 24),
                                  child: Text(
                                    a.message,
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    }),
                    const Divider(height: 20),
                  ],
                  Text(
                    s.isRo
                        ? 'Trimite pin pe hartă + mesaj WhatsApp'
                        : 'Drop map pin + WhatsApp message',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _CompactAlertRow(
                    key: const Key('alert_type_lost'),
                    icon: Icons.person_search_rounded,
                    color: AppTheme.amber,
                    title: s.alertLost,
                    subtitle: s.isRo
                        ? 'Alege elevul din grupă + trimite locația pe WhatsApp'
                        : 'Pick student from group + share pin on WhatsApp',
                    onTap: () {
                      selectedType = AlertType.lostParticipant;
                      selectedParticipant = null;
                      searchQuery = '';
                      note = '';
                      pageIndexNotifier.value = 1;
                    },
                  ),
                  const SizedBox(height: 8),
                  _CompactAlertRow(
                    key: const Key('alert_type_emergency'),
                    icon: Icons.emergency_rounded,
                    color: AppTheme.crimson,
                    title: s.alertEmergency,
                    subtitle: s.isRo
                        ? 'Alege participantul + coordonate GPS pentru ajutor rapid'
                        : 'Pick participant + GPS coordinates for fast help',
                    onTap: () {
                      selectedType = AlertType.emergency;
                      selectedParticipant = null;
                      searchQuery = '';
                      note = '';
                      pageIndexNotifier.value = 1;
                    },
                  ),
                  const SizedBox(height: 8),
                  _CompactAlertRow(
                    key: const Key('alert_type_meetup'),
                    icon: Icons.place_rounded,
                    color: AppTheme.sprucePrimary,
                    title: s.alertMeetup,
                    subtitle: s.isRo
                        ? 'Pin de întâlnire pentru colegi (ex. prânz / regrupare)'
                        : 'Meetup pin for instructors (e.g. lunch / regroup)',
                    onTap: () {
                      selectedType = AlertType.meetup;
                      selectedParticipant = null;
                      searchQuery = '';
                      note = '';
                      pageIndexNotifier.value = 1;
                    },
                  ),
                  const SizedBox(height: 8),
                  _CompactAlertRow(
                    key: const Key('alert_type_low_points'),
                    icon: Icons.credit_card_off_rounded,
                    color: AppTheme.sprucePrimary,
                    title: s.alertLowPoints,
                    subtitle: s.isRo
                        ? 'Anunță colegii din apropiere că ai nevoie de puncte'
                        : 'Let nearby instructors know you need points',
                    onTap: () {
                      selectedType = AlertType.lowPoints;
                      selectedParticipant = null;
                      searchQuery = '';
                      note = '';
                      pageIndexNotifier.value = 1;
                    },
                  ),
                  const SizedBox(height: 12),
                  // Compact Search Boost toggle (20 min at 30s refresh)
                  Material(
                    color: tracking.isSearchBoostActive
                        ? AppTheme.amber.withValues(alpha: 0.14)
                        : AppTheme.sprucePrimary.withValues(alpha: 0.06),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: tracking.isSearchBoostActive
                            ? AppTheme.amber.withValues(alpha: 0.45)
                            : AppTheme.sprucePrimary.withValues(alpha: 0.18),
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      dense: true,
                      leading: Icon(
                        Icons.radar_rounded,
                        color: tracking.isSearchBoostActive
                            ? AppTheme.amber
                            : AppTheme.sprucePrimary,
                      ),
                      title: Text(
                        tracking.isSearchBoostActive
                            ? (s.isRo ? 'Mod Caută activ (refresh 30s)' : 'Search Boost active (30s)')
                            : (s.isRo ? 'Activează Mod Caută (20 min · 30s)' : 'Enable Search Boost (20 min · 30s)'),
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                      ),
                      subtitle: Text(
                        s.isRo
                            ? 'Actualizează pinul mai des; revine automat la 3 min.'
                            : 'Updates pin faster; auto-reverts to 3 min.',
                        style: const TextStyle(fontSize: 11.5),
                      ),
                      trailing: Text(
                        tracking.isSearchBoostActive
                            ? (s.isRo ? 'Oprește' : 'Stop')
                            : (s.isRo ? 'Pornește' : 'Start'),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: tracking.isSearchBoostActive
                              ? AppTheme.amber
                              : AppTheme.sprucePrimary,
                        ),
                      ),
                      onTap: () async {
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
                ],
              ),
            ),
          ),

          // PAGE 1: Participant Picker (own group FIRST!) + optional note + Pin / WhatsApp actions
          WoltModalSheetPage(
            hasSabGradient: false,
            leadingNavBarWidget: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => pageIndexNotifier.value = 0,
            ),
            topBarTitle: StatefulBuilder(
              builder: (_, __) => Text(
                _alertLabel(selectedType, s),
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
            ),
            isTopBarLayerAlwaysVisible: true,
            trailingNavBarWidget: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.of(sheetCtx).pop(),
            ),
            child: StatefulBuilder(
              builder: (ctx, setModalState) {
                final needsParticipant = selectedType == AlertType.lostParticipant ||
                    selectedType == AlertType.emergency;
                final q = searchQuery.trim().toLowerCase();
                final filteredMy = myStudents
                    .where((p) => q.isEmpty || p.fullName.toLowerCase().contains(q))
                    .toList();
                final filteredOther = otherStudents
                    .where((p) =>
                        q.isEmpty ||
                        p.fullName.toLowerCase().contains(q) ||
                        (p.currentGroupName?.toLowerCase().contains(q) ?? false))
                    .toList();

                final canSubmit = !needsParticipant || selectedParticipant != null;
                final accent = _alertColor(selectedType);

                return Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (needsParticipant) ...[
                        TextFormField(
                          key: const Key('alert_participant_search'),
                          initialValue: searchQuery,
                          onChanged: (v) => setModalState(() => searchQuery = v),
                          decoration: InputDecoration(
                            prefixIcon: const Icon(Icons.search, size: 20),
                            hintText: s.isRo
                                ? 'Caută elev (ai tăi sunt primii)...'
                                : 'Search student (your group first)...',
                            isDense: true,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 260),
                          child: SingleChildScrollView(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (filteredMy.isNotEmpty) ...[
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 6),
                                    child: Text(
                                      s.isRo
                                          ? 'Grupa mea (${myGroup?.name ?? ''})'
                                          : 'My group (${myGroup?.name ?? ''})',
                                      style: theme.textTheme.labelMedium?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        color: AppTheme.sprucePrimary,
                                      ),
                                    ),
                                  ),
                                  ...filteredMy.map((p) => _AlertStudentOption(
                                        key: Key('alert_student_${p.id}'),
                                        participant: p,
                                        selected: selectedParticipant?.id == p.id,
                                        accent: accent,
                                        isOwnGroup: true,
                                        onTap: () => setModalState(
                                            () => selectedParticipant = p),
                                      )),
                                ],
                                if (filteredOther.isNotEmpty) ...[
                                  Padding(
                                    padding: const EdgeInsets.only(top: 10, bottom: 6),
                                    child: Text(
                                      s.isRo
                                          ? 'Alți participanți din tabără'
                                          : 'Other camp participants',
                                      style: theme.textTheme.labelMedium?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        color: theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                  ...filteredOther.map((p) => _AlertStudentOption(
                                        key: Key('alert_student_${p.id}'),
                                        participant: p,
                                        selected: selectedParticipant?.id == p.id,
                                        accent: accent,
                                        isOwnGroup: false,
                                        onTap: () => setModalState(
                                            () => selectedParticipant = p),
                                      )),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      TextFormField(
                        key: const Key('alert_note_input'),
                        initialValue: note,
                        maxLines: 2,
                        onChanged: (v) => note = v,
                        decoration: InputDecoration(
                          labelText: s.isRo ? 'Detalii scurte (opțional)' : 'Short details (optional)',
                          hintText: _defaultAlertMessage(
                            selectedType,
                            selectedParticipant,
                            s,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              key: const Key('submit_alert_pin_only_btn'),
                              onPressed: canSubmit
                                  ? () => submitAlert(
                                        sheetCtx,
                                        alsoShareWhatsApp: false,
                                      )
                                  : null,
                              icon: const Icon(Icons.push_pin_outlined, size: 18),
                              label: Text(
                                s.isRo ? 'Doar pin' : 'Pin only',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: FilledButton.icon(
                              key: const Key('submit_alert_whatsapp_btn'),
                              style: FilledButton.styleFrom(
                                backgroundColor: selectedType == AlertType.emergency
                                    ? AppTheme.crimson
                                    : AppTheme.sprucePrimary,
                              ),
                              onPressed: canSubmit
                                  ? () => submitAlert(
                                        sheetCtx,
                                        alsoShareWhatsApp: true,
                                      )
                                  : null,
                              icon: const Icon(Icons.share_rounded, size: 18),
                              label: Text(
                                s.isRo ? 'Pin + WhatsApp' : 'Pin + WhatsApp',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ];
      },
    );
  }

  String _defaultAlertMessage(
    AlertType type,
    Participant? participant,
    AppStrings s,
  ) {
    switch (type) {
      case AlertType.lostParticipant:
        final who = participant?.fullName ?? (s.isRo ? 'un participant' : 'a student');
        return s.isRo
            ? 'Caut pe $who — mă poate ajuta cineva în zona pârtiei?'
            : 'Looking for $who — anyone nearby on the slope?';
      case AlertType.emergency:
        final who = participant?.fullName ?? (s.isRo ? 'un participant' : 'a student');
        return s.isRo
            ? 'Urgență / accidentare ($who) — am nevoie de ajutor la locația din pin!'
            : 'Emergency / injury ($who) — need help at the pinned location!';
      case AlertType.meetup:
        return s.isRo
            ? 'Ne vedem la locația din pin!'
            : 'Meet at the pinned location!';
      case AlertType.lowPoints:
        return s.isRo
            ? 'Am rămas fără puncte pe cartelă — cine e aproape de turnicheți?'
            : 'Out of card points — anyone near the lift gates?';
    }
  }

  /// Opens GPX Tracks history & Strava .gpx export modal (camp tracks or solo personal tracks).
  Future<void> _openGpxTracksSheet(
    List<GpxTrack> sourceTracks,
    String contextTitle,
    AppStrings s,
  ) async {
    final tracks = List<GpxTrack>.from(sourceTracks)
      ..sort((a, b) => b.uploadedAt.compareTo(a.uploadedAt));

    await WoltModalSheet.show<void>(
      context: context,
      modalTypeBuilder: appModalTypeBuilder,
      pageListBuilder: (sheetCtx) => [
        WoltModalSheetPage(
          hasSabGradient: false,
          topBarTitle: Text(
            '${s.tabGpx} (${tracks.length})',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          isTopBarLayerAlwaysVisible: true,
          trailingNavBarWidget: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(sheetCtx).pop(),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
            child: tracks.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      s.isRo
                          ? 'Niciun traseu GPX salvat încă. Apasă „Rec GPX” pe hartă pentru a înregistra tura.'
                          : 'No GPX tracks saved yet. Tap "Rec GPX" on the map to record a run.',
                      textAlign: TextAlign.center,
                    ),
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: tracks.map((t) {
                      final isHighlighted = _highlightedTrackId == t.id;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isHighlighted
                                ? AppTheme.sprucePrimary.withValues(alpha: 0.08)
                                : Theme.of(sheetCtx).cardTheme.color,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isHighlighted
                                  ? AppTheme.sprucePrimary
                                  : const Color(0xFFD5E0E5),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.route_rounded,
                                    color: AppTheme.sprucePrimary,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      '${t.groupName ?? t.instructorName} · ${t.day}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                  if (t.associatedParticipantIds.isNotEmpty)
                                    Text(
                                      '${t.associatedParticipantIds.length} ${s.isRo ? 'elevi' : 'students'}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Theme.of(sheetCtx)
                                            .colorScheme
                                            .onSurfaceVariant,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  _MetaChip(
                                    icon: Icons.straighten_rounded,
                                    label: '${t.stats.distanceKm} km',
                                  ),
                                  _MetaChip(
                                    icon: Icons.south_east_rounded,
                                    label: '${t.stats.verticalDropM.toInt()} m↓',
                                  ),
                                  _MetaChip(
                                    icon: Icons.speed_rounded,
                                    label: '${t.stats.maxSpeedKmh} km/h',
                                  ),
                                  _MetaChip(
                                    icon: Icons.timer_outlined,
                                    label: '${t.stats.durationMinutes} min',
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        minimumSize: const Size(0, 40),
                                      ),
                                      onPressed: () {
                                        setState(() => _highlightedTrackId = t.id);
                                        final pts = GpxLogic.decodePolyline(
                                            t.simplifiedPolyline);
                                        Navigator.of(sheetCtx).pop();
                                        if (pts.isNotEmpty) {
                                          final mid = pts[pts.length ~/ 2];
                                          _centerMap(
                                            LatLng(mid.lat, mid.lng),
                                            zoom: 14.1,
                                          );
                                        }
                                      },
                                      icon: const Icon(Icons.map_outlined, size: 16),
                                      label: Text(
                                        s.isRo ? 'Vezi pe hartă' : 'Show on map',
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: FilledButton.icon(
                                      style: FilledButton.styleFrom(
                                        minimumSize: const Size(0, 40),
                                      ),
                                      onPressed: () => _exportTrackGpx(
                                        track: t,
                                        campName: contextTitle,
                                      ),
                                      icon: const Icon(Icons.ios_share_rounded, size: 16),
                                      label: const Text('Strava .gpx'),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  IconButton.outlined(
                                    tooltip: s.isRo ? 'Descarcă .gpx' : 'Download .gpx',
                                    onPressed: () => _exportTrackGpx(
                                      track: t,
                                      campName: contextTitle,
                                      preferDirectDownload: true,
                                    ),
                                    icon: const Icon(Icons.download_rounded, size: 18),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final bundle = ref.watch(activeCampBundleProvider).valueOrNull;
    final user = ref.watch(currentUserProvider).valueOrNull;
    final tracking = ref.watch(trackingControllerProvider);
    final tileProvider = ref.watch(mapTileProviderProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final hasCamp = bundle != null && user != null;

    final savedTracks = hasCamp
        ? bundle.gpxTracks
        : tracking.personalGpxTracks;
    final contextTitle = hasCamp ? bundle.camp.name : 'PdF Points Solo';

    final openAlerts = hasCamp
        ? bundle.alerts.where((a) => a.status == 'open').toList()
        : const <CampAlert>[];
    final otherInstructors = hasCamp
        ? bundle.liveLocations
            .where((l) => l.instructorUid != user.uid)
            .toList()
        : const <LiveLocation>[];

    // Build polylines: saved camp/solo tracks + active live recording track
    final polylines = <Polyline>[];
    for (final track in savedTracks) {
      final decoded = GpxLogic.decodePolyline(track.simplifiedPolyline);
      if (decoded.length < 2) continue;
      final isSelected = _highlightedTrackId == track.id ||
          (_highlightedTrackId == null && track == savedTracks.first);
      polylines.add(
        Polyline(
          points: decoded.map((c) => LatLng(c.lat, c.lng)).toList(),
          strokeWidth: isSelected ? 4.5 : 2.8,
          color: isSelected
              ? AppTheme.sprucePrimary
              : AppTheme.sprucePrimary.withValues(alpha: 0.45),
          borderStrokeWidth: isSelected ? 1.8 : 0,
          borderColor: Colors.white,
        ),
      );
    }

    if (tracking.activeTrackPoints.length >= 2) {
      polylines.add(
        Polyline(
          points: tracking.activeTrackPoints
              .map((p) => LatLng(p.lat, p.lng))
              .toList(),
          strokeWidth: 5.0,
          color: AppTheme.crimson,
          borderStrokeWidth: 2.0,
          borderColor: Colors.white,
        ),
      );
    }

    // Build markers: compact instructor pins + my live dot + alert pins
    final markers = <Marker>[];

    for (final loc in otherInstructors) {
      final age = _relativeMinutes(loc.updatedAt, s);
      markers.add(
        Marker(
          point: LatLng(loc.lat, loc.lng),
          width: 92,
          height: 58,
          alignment: Alignment.center,
          child: GestureDetector(
            key: Key('instructor_pin_${loc.instructorUid}'),
            onTap: hasCamp ? () => _openInstructorPinSheet(loc, bundle, s) : null,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppTheme.sprucePrimary,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2.2),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x38000000),
                        blurRadius: 5,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    _initials(loc.instructorName),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.94),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppTheme.sprucePrimary.withValues(alpha: 0.35),
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x22000000),
                        blurRadius: 3,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                  child: Text(
                    age.isEmpty
                        ? _firstName(loc.instructorName)
                        : '${_firstName(loc.instructorName)} · $age',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.inkDark,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (tracking.currentPosition != null) {
      markers.add(
        Marker(
          point: LatLng(
            tracking.currentPosition!.lat,
            tracking.currentPosition!.lng,
          ),
          width: 28,
          height: 28,
          child: Container(
            decoration: BoxDecoration(
              color: tracking.isRecordingGpx
                  ? AppTheme.crimson
                  : AppTheme.sprucePrimary,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x44000000),
                  blurRadius: 6,
                ),
              ],
            ),
          ),
        ),
      );
    }

    for (final alert in openAlerts) {
      if (alert.lat == null || alert.lng == null) continue;
      final col = _alertColor(alert.type);
      markers.add(
        Marker(
          point: LatLng(alert.lat!, alert.lng!),
          width: 34,
          height: 34,
          child: GestureDetector(
            key: Key('alert_pin_${alert.id}'),
            onTap: hasCamp ? () => _openAlertDetailSheet(alert, bundle, s) : null,
            child: Container(
              decoration: BoxDecoration(
                color: col,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2.2),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x40000000),
                    blurRadius: 5,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(_alertIcon(alert.type), color: Colors.white, size: 17),
            ),
          ),
        ),
      );
    }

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
        isDark ? const Color(0xEB172427) : Colors.white.withValues(alpha: 0.95);
    final borderColor =
        isDark ? const Color(0xFF283D42) : const Color(0xFFD5E0E5);

    final liveStats = tracking.liveStats;
    final String statusText;
    if (tracking.isRecordingGpx) {
      statusText =
          'GPX · ${liveStats.distanceKm.toStringAsFixed(2)} km · ${tracking.activeTrackPoints.length} pct';
    } else if (!hasCamp) {
      statusText = s.isRo
          ? 'Mod Solo · ${savedTracks.length} trasee GPX'
          : 'Solo Mode · ${savedTracks.length} GPX tracks';
    } else if (tracking.isSearchBoostActive) {
      statusText = s.isRo ? 'Mod Caută · 30s' : 'Search Boost · 30s';
    } else if (tracking.isSharingLocation) {
      statusText = s.isRo ? 'Pin activ · 3 min' : 'Pin live · 3 min';
    } else {
      statusText = s.isRo
          ? 'Poiana · ${otherInstructors.length} instructori'
          : 'Poiana · ${otherInstructors.length} instructors';
    }

    return Scaffold(
      body: Stack(
        children: [
          // 1. Full-screen interactive FlutterMap (OSM + OpenSnowMap Pistes)
          FlutterMap(
            mapController: _mapController,
            options: const MapOptions(
              initialCenter: _poianaCenter,
              initialZoom: 13.6,
              minZoom: 11,
              maxZoom: 18,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'ro.pdfcamps.pdfpoints',
                tileProvider: tileProvider,
              ),
              if (_showPistesLayer)
                TileLayer(
                  urlTemplate:
                      'https://tiles.opensnowmap.org/pistes/{z}/{x}/{y}.png',
                  userAgentPackageName: 'ro.pdfcamps.pdfpoints',
                  tileProvider: tileProvider,
                ),
              if (polylines.isNotEmpty) PolylineLayer(polylines: polylines),
              if (markers.isNotEmpty) MarkerLayer(markers: markers),
            ],
          ),

          // 2. Top-left compact live status pill + PWA Wake Lock hint + Recovered Draft banner
          Positioned(
            top: 0,
            left: 12,
            right: 68,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      onTap: () {
                        final cur = tracking.currentPosition;
                        if (cur != null) {
                          _centerMap(LatLng(cur.lat, cur.lng), zoom: 15.0);
                        } else {
                          _centerMap(_poianaCenter, zoom: 13.6);
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: surfaceCardColor,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: borderColor),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x1E000000),
                              blurRadius: 8,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 9,
                              height: 9,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: tracking.isRecordingGpx
                                    ? AppTheme.crimson
                                    : (tracking.isSearchBoostActive
                                        ? AppTheme.amber
                                        : AppTheme.sprucePrimary),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                statusText,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                            if (tracking.isSimulatedDemo) ...[
                              const SizedBox(width: 6),
                              const Text(
                                'DEMO',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.sprucePrimary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    if (kIsWeb && tracking.isRecordingGpx) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: surfaceCardColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: borderColor),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.screen_lock_portrait_outlined,
                              size: 13,
                              color: AppTheme.sprucePrimary,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                s.isRo
                                    ? 'PWA: ține ecranul aprins · auto-salvare activă'
                                    : 'PWA: keep screen awake · auto-saving locally',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (!tracking.isRecordingGpx &&
                        tracking.recoveredDraft != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        key: const Key('recovered_gpx_banner'),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: surfaceCardColor,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppTheme.sprucePrimary.withValues(alpha: 0.5),
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x1E000000),
                              blurRadius: 8,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.restore_rounded,
                              size: 18,
                              color: AppTheme.sprucePrimary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                s.isRo
                                    ? 'Traseu GPX recuperat (${tracking.recoveredDraft!.points.length} pct)'
                                    : 'Recovered GPX (${tracking.recoveredDraft!.points.length} pts)',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            TextButton(
                              key: const Key('open_recovered_gpx_btn'),
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 8),
                              ),
                              onPressed: () =>
                                  _openTrimForDraft(tracking.recoveredDraft!),
                              child: Text(
                                s.isRo ? 'Trim & Salvează' : 'Trim & Save',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),

          // 3. Top-right compact map tools (Pistes overlay, Center on Real GPS, GPX Tracks History)
          Positioned(
            top: 0,
            right: 12,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Column(
                  children: [
                    _MapIconFab(
                      key: const Key('toggle_pistes_btn'),
                      tooltip: s.isRo ? 'Pârtii OpenSnowMap' : 'OpenSnowMap Pistes',
                      icon: Icons.downhill_skiing_rounded,
                      active: _showPistesLayer,
                      surfaceColor: surfaceCardColor,
                      borderColor: borderColor,
                      onTap: () =>
                          setState(() => _showPistesLayer = !_showPistesLayer),
                    ),
                    const SizedBox(height: 8),
                    _MapIconFab(
                      key: const Key('center_map_btn'),
                      tooltip: s.isRo ? 'Locația mea (GPS)' : 'My location (GPS)',
                      icon: Icons.my_location_rounded,
                      active: tracking.currentPosition != null,
                      surfaceColor: surfaceCardColor,
                      borderColor: borderColor,
                      onTap: () async {
                        final cur = tracking.currentPosition;
                        if (cur != null) {
                          _centerMap(LatLng(cur.lat, cur.lng), zoom: 15.2);
                          return;
                        }
                        final fetched = await ref
                            .read(trackingControllerProvider.notifier)
                            .fetchCurrentRealLocation();
                        if (!mounted) return;
                        if (fetched != null) {
                          _centerMap(
                            LatLng(fetched.lat, fetched.lng),
                            zoom: 15.2,
                          );
                        } else {
                          final err =
                              ref.read(trackingControllerProvider).gpsErrorKind;
                          await _showLocationPermissionSheet(
                            errorKind: err,
                            onRetry: () async {
                              final again = await ref
                                  .read(trackingControllerProvider.notifier)
                                  .fetchCurrentRealLocation();
                              if (again != null && mounted) {
                                _centerMap(
                                  LatLng(again.lat, again.lng),
                                  zoom: 15.2,
                                );
                              }
                            },
                          );
                        }
                      },
                    ),
                    const SizedBox(height: 8),
                    _MapIconFab(
                      key: const Key('open_gpx_tracks_btn'),
                      tooltip: s.tabGpx,
                      icon: Icons.route_rounded,
                      badgeCount: savedTracks.length,
                      active: _highlightedTrackId != null,
                      surfaceColor: surfaceCardColor,
                      borderColor: borderColor,
                      onTap: () => _openGpxTracksSheet(savedTracks, contextTitle, s),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 4. Compact floating bottom control dock (Rec GPX | Pin 3m | Compact Alert button)
          Positioned(
            left: 14,
            right: 14,
            bottom: AppTheme.floatingDockClearance + 2,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                  decoration: BoxDecoration(
                    color: surfaceCardColor,
                    borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                    border: Border.all(color: borderColor),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x26000000),
                        blurRadius: 16,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      // Rec / Stop GPX
                      Expanded(
                        flex: 5,
                        child: FilledButton.icon(
                          key: const Key('toggle_gpx_record_btn'),
                          style: FilledButton.styleFrom(
                            backgroundColor: tracking.isRecordingGpx
                                ? AppTheme.crimson
                                : AppTheme.sprucePrimary,
                            minimumSize: const Size(0, 44),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: _onToggleGpxRecording,
                          icon: Icon(
                            tracking.isRecordingGpx
                                ? Icons.stop_rounded
                                : Icons.fiber_manual_record_rounded,
                            size: 18,
                          ),
                          label: Text(
                            tracking.isRecordingGpx
                                ? (s.isRo ? 'Stop GPX' : 'Stop GPX')
                                : (s.isRo ? 'Rec GPX' : 'Rec GPX'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13.5),
                          ),
                        ),
                      ),
                      if (hasCamp) ...[
                        const SizedBox(width: 8),
                        // Battery-smart 3-min Location Share toggle
                        Expanded(
                          flex: 4,
                          child: OutlinedButton.icon(
                            key: const Key('toggle_location_share_btn'),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 44),
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              backgroundColor: tracking.isSharingLocation
                                  ? AppTheme.sprucePrimary.withValues(alpha: 0.12)
                                  : null,
                              side: BorderSide(
                                color: tracking.isSearchBoostActive
                                    ? AppTheme.amber
                                    : AppTheme.sprucePrimary.withValues(
                                        alpha: tracking.isSharingLocation ? 0.8 : 0.35,
                                      ),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () async {
                              final ok = await ref
                                  .read(trackingControllerProvider.notifier)
                                  .toggleLocationSharing();
                              if (!ok && mounted) {
                                final err = ref
                                    .read(trackingControllerProvider)
                                    .gpsErrorKind;
                                await _showLocationPermissionSheet(
                                  errorKind: err,
                                  onRetry: () async {
                                    await ref
                                        .read(trackingControllerProvider.notifier)
                                        .toggleLocationSharing();
                                  },
                                );
                              }
                            },
                            icon: Icon(
                              tracking.isSharingLocation
                                  ? Icons.share_location_rounded
                                  : Icons.location_off_outlined,
                              size: 18,
                              color: tracking.isSearchBoostActive
                                  ? AppTheme.amber
                                  : AppTheme.sprucePrimary,
                            ),
                            label: Text(
                              tracking.isSearchBoostActive
                                  ? '30s'
                                  : (tracking.isSharingLocation
                                      ? (s.isRo ? 'Pin 3m' : 'Pin 3m')
                                      : (s.isRo ? 'Locație' : 'Pin')),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: tracking.isSearchBoostActive
                                    ? AppTheme.amber
                                    : AppTheme.sprucePrimary,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Compact Alert Icon Button (replaces old giant 4-tile grid!)
                        Tooltip(
                          message: s.sendAlert,
                          child: InkWell(
                            key: const Key('open_alerts_sheet_btn'),
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => _openAlertsComposerSheet(bundle, user, s),
                            child: Container(
                              width: 46,
                              height: 44,
                              decoration: BoxDecoration(
                                color: openAlerts.isNotEmpty
                                    ? AppTheme.amber.withValues(alpha: 0.14)
                                    : AppTheme.sprucePrimary.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: openAlerts.isNotEmpty
                                      ? AppTheme.amber.withValues(alpha: 0.55)
                                      : AppTheme.sprucePrimary.withValues(alpha: 0.25),
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Badge(
                                isLabelVisible: openAlerts.isNotEmpty,
                                backgroundColor: AppTheme.crimson,
                                label: Text('${openAlerts.length}'),
                                child: Icon(
                                  Icons.campaign_rounded,
                                  size: 22,
                                  color: openAlerts.isNotEmpty
                                      ? AppTheme.amber
                                      : AppTheme.sprucePrimary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MapIconFab extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final bool active;
  final int badgeCount;
  final Color surfaceColor;
  final Color borderColor;
  final VoidCallback onTap;

  const _MapIconFab({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.active,
    this.badgeCount = 0,
    required this.surfaceColor,
    required this.borderColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: active ? AppTheme.sprucePrimary : surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: active ? AppTheme.sprucePrimary : borderColor,
          ),
        ),
        elevation: 2,
        shadowColor: const Color(0x28000000),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 42,
            height: 42,
            child: Center(
              child: Badge(
                isLabelVisible: badgeCount > 0,
                backgroundColor:
                    active ? Colors.white : AppTheme.sprucePrimary,
                textColor: active ? AppTheme.sprucePrimary : Colors.white,
                label: Text('$badgeCount'),
                child: Icon(
                  icon,
                  size: 20,
                  color: active ? Colors.white : AppTheme.sprucePrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MetaChip({required this.icon, required this.label});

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

class _CompactAlertRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _CompactAlertRow({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: 0.07),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: color.withValues(alpha: 0.25)),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        dense: true,
        onTap: onTap,
        leading: CircleAvatar(
          radius: 17,
          backgroundColor: color.withValues(alpha: 0.16),
          child: Icon(icon, color: color, size: 18),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
        ),
        subtitle: Text(
          subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12),
        ),
        trailing: const Icon(Icons.chevron_right_rounded, size: 20),
      ),
    );
  }
}

class _AlertStudentOption extends StatelessWidget {
  final Participant participant;
  final bool selected;
  final Color accent;
  final bool isOwnGroup;
  final VoidCallback onTap;

  const _AlertStudentOption({
    super.key,
    required this.participant,
    required this.selected,
    required this.accent,
    required this.isOwnGroup,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: selected
            ? accent.withValues(alpha: 0.12)
            : Theme.of(context).cardTheme.color,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(
            color: selected ? accent : const Color(0xFFD5E0E5),
            width: selected ? 1.6 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          dense: true,
          visualDensity: VisualDensity.compact,
          onTap: onTap,
          leading: Icon(
            selected ? Icons.radio_button_checked : Icons.radio_button_off,
            color: selected ? accent : AppTheme.sprucePrimary,
            size: 20,
          ),
          title: Text(
            participant.fullName,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          ),
          subtitle: !isOwnGroup && participant.currentGroupName != null
              ? Text(
                  participant.currentGroupName!,
                  style: const TextStyle(fontSize: 11.5),
                )
              : (participant.phone != null && participant.phone!.isNotEmpty
                  ? Text(
                      participant.phone!,
                      style: const TextStyle(fontSize: 11.5),
                    )
                  : null),
        ),
      ),
    );
  }
}
