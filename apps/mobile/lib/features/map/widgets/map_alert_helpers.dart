import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/l10n/l10n_formatters.dart';
import '../../../core/providers/tracking_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/gpx_platform_helper.dart';
import '../../../domain/logic/camp_logic.dart';
import '../../../domain/logic/gpx_logic.dart';
import '../../../domain/models/camp_models.dart';
import '../../../domain/models/tracking_models.dart';
import '../../../domain/repositories/camp_repository.dart';
import '../../../l10n/generated/app_localizations.dart';

String resolveMapStatusText({
  required TrackingState tracking,
  required bool hasCamp,
  required int savedTracksCount,
  required int otherInstructorsCount,
  required AppLocalizations l10n,
}) {
  if (tracking.isRecordingGpx) {
    final liveStats = tracking.liveStats;
    return 'GPX · ${liveStats.distanceKm.toStringAsFixed(2)} km · ${tracking.activeTrackPoints.length} ${l10n.ptsUnit}';
  }
  if (!hasCamp) return l10n.mapStatusSolo(savedTracksCount);
  if (tracking.isSearchBoostActive) return l10n.mapStatusSearchBoost;
  if (tracking.isSharingLocation) return l10n.mapStatusPinLive;
  return l10n.mapStatusPoianaInstructors(otherInstructorsCount);
}

Color mapAlertColor(AlertType type, [BuildContext? context]) {
  switch (type) {
    case AlertType.emergency:
      return AppTheme.crimson;
    case AlertType.lostParticipant:
      return AppTheme.amber;
    case AlertType.lowPoints:
    case AlertType.meetup:
      return context != null
          ? AppTheme.accentPrimary(context)
          : AppTheme.sprucePrimary;
  }
}

IconData mapAlertIcon(AlertType type) {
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

String mapAlertLabel(AlertType type, AppLocalizations l10n) {
  switch (type) {
    case AlertType.lostParticipant:
      return l10n.alertLost;
    case AlertType.emergency:
      return l10n.alertEmergency;
    case AlertType.meetup:
      return l10n.alertMeetup;
    case AlertType.lowPoints:
      return l10n.alertLowPoints;
  }
}

String mapDefaultAlertMessage(
  AlertType type,
  Participant? participant,
  AppLocalizations l10n,
) {
  switch (type) {
    case AlertType.lostParticipant:
      final who = participant?.fullName ?? l10n.aStudentFallback;
      return l10n.alertDefaultLost(who);
    case AlertType.emergency:
      final who = participant?.fullName ?? l10n.aStudentFallback;
      return l10n.alertDefaultEmergency(who);
    case AlertType.meetup:
      return l10n.alertDefaultMeetup;
    case AlertType.lowPoints:
      return l10n.alertDefaultLowPoints;
  }
}

String mapInstructorInitials(String fullName) {
  final parts =
      fullName.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}

String mapInstructorFirstName(String fullName) {
  final parts = fullName.trim().split(RegExp(r'\s+'));
  return parts.isNotEmpty ? parts.first : fullName;
}

String mapRelativeMinutes(String iso, AppLocalizations l10n) {
  final dt = DateTime.tryParse(iso);
  if (dt == null) return '';
  final diff = DateTime.now().toUtc().difference(dt.toUtc());
  final mins = diff.inMinutes;
  if (mins < 1) return l10n.timeNowShort;
  if (mins < 60) return '${mins}m';
  final hrs = diff.inHours;
  return '${hrs}h';
}

Future<void> shareMapAlertOnWhatsApp({
  required CampAlert alert,
  required CampBundle bundle,
  required AppLocalizations l10n,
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
  final text = GpxL10nFormatter.formatAlertWhatsAppMessage(
    alert: alert,
    participant: participant,
    campName: bundle.camp.name,
    l10n: l10n,
  );
  try {
    await Share.share(text);
  } catch (_) {
    // Headless test environments have no platform share handler
  }
}

String rebuildGpxXmlFromTrack(GpxTrack track, String campName) {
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
        '$campName · ${track.groupName ?? track.instructorName} (${CampLogic.formatIsoDateDisplay(track.day)})',
    points: points,
  );
}

Future<void> exportMapTrackGpx({
  required GpxTrack track,
  required String campName,
  required AppLocalizations l10n,
  required void Function(String message) onSnack,
  String? prebuiltXml,
  bool preferDirectDownload = false,
}) async {
  final xml = prebuiltXml ?? rebuildGpxXmlFromTrack(track, campName);
  final fileName =
      '${track.day}_${track.groupName ?? track.instructorName}_${track.id}.gpx'
          .replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');

  if (preferDirectDownload) {
    final downloaded = downloadGpxInBrowser(
      filename: fileName,
      xmlContent: xml,
    );
    if (downloaded) {
      onSnack(l10n.gpxDownloadedSnack(fileName));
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
      subject:
          'GPX Strava — $campName (${CampLogic.formatIsoDateDisplay(track.day)})',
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
