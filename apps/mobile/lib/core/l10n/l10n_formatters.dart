import '../../domain/logic/camp_logic.dart';
import '../../domain/logic/gpx_logic.dart';
import '../../domain/models/camp_models.dart';
import '../../domain/models/lift_models.dart';
import '../../domain/models/tracking_models.dart';
import '../../l10n/generated/app_localizations.dart';

/// Localized formatting helpers kept outside `domain/` so the domain layer
/// remains 100% pure Dart (zero `dart:ui` or `AppLocalizations` imports).
class CampL10nFormatter {
  /// Formats a clean WhatsApp daily report compatible with reception's Excel workflow.
  /// Reports lifts recorded by [instructor] so physical card totals reconcile 1-to-1
  /// without double-counting when a student switches groups mid-day.
  static String formatWhatsAppDailyReport({
    required Camp camp,
    required String day,
    required Participant instructor,
    required List<Participant> groupStudents,
    required List<Participant> allParticipants,
    required List<LiftEvent> liftEvents,
    required AppLocalizations l10n,
  }) {
    final dayEvents =
        liftEvents.where((e) => !e.deleted && e.day == day).toList();
    bool isRecordedByMe(LiftEvent e) =>
        e.recordedByUid == instructor.id ||
        (instructor.linkedUserId != null &&
            e.recordedByUid == instructor.linkedUserId);

    final myDayEvents = dayEvents.where(isRecordedByMe).toList();
    final allPtsMap =
        CampLogic.pointsByPersonForDay(liftEvents: dayEvents, day: day);
    final myPtsMap =
        CampLogic.pointsByPersonForDay(liftEvents: myDayEvents, day: day);

    final buf = StringBuffer();
    buf.writeln(
      '${camp.name} — ${instructor.firstName} (${CampLogic.formatIsoDateDisplay(day)})',
    );
    buf.writeln('');

    int myCardTotalPts = 0;
    for (final s in groupStudents) {
      final myPts = myPtsMap[s.id] ?? 0;
      final allPts = allPtsMap[s.id] ?? 0;
      myCardTotalPts += myPts;
      final ronLifts = myDayEvents
          .where((e) =>
              e.personId == s.id && e.pricingMode == LiftPricingMode.directRon)
          .toList();
      final ronSuffix = _formatRonSuffix(ronLifts, l10n);
      final splitNote = allPts != myPts
          ? ' (${l10n.reportDayTotal}: $allPts ${l10n.ptsUnit})'
          : '';
      buf.writeln('${s.fullName}: $myPts ${l10n.ptsUnit}$ronSuffix$splitNote');
    }

    final instrPts = myPtsMap[instructor.id] ?? allPtsMap[instructor.id] ?? 0;
    myCardTotalPts += instrPts;
    buf.writeln(
      '${instructor.fullName} (Instructor): $instrPts ${l10n.ptsUnit}',
    );

    final studentIds = groupStudents.map((s) => s.id).toSet();
    final otherEventsByPerson = <String, List<LiftEvent>>{};
    for (final ev in myDayEvents) {
      if (!ev.personIsInstructor && !studentIds.contains(ev.personId)) {
        otherEventsByPerson.putIfAbsent(ev.personId, () => []).add(ev);
      }
    }

    if (otherEventsByPerson.isNotEmpty) {
      final peopleById = {for (final p in allParticipants) p.id: p};
      buf.writeln('');
      buf.writeln(l10n.reportGuestsHeader);
      for (final entry in otherEventsByPerson.entries) {
        final person = peopleById[entry.key];
        final pts = entry.value
            .where((e) => e.pricingMode == LiftPricingMode.points)
            .fold<int>(0, (s, e) => s + e.points);
        myCardTotalPts += pts;
        final ronLifts = entry.value
            .where((e) => e.pricingMode == LiftPricingMode.directRon)
            .toList();
        final ronSuffix = _formatRonSuffix(ronLifts, l10n);
        final grp = person?.currentGroupName != null
            ? ' (${person!.currentGroupName})'
            : '';
        buf.writeln(
          '• ${person?.fullName ?? entry.key}$grp: $pts ${l10n.ptsUnit}$ronSuffix',
        );
      }
    }

    buf.writeln('');
    buf.writeln('Total: $myCardTotalPts ${l10n.ptsUnit}');
    return buf.toString().trimRight();
  }

  static String _formatRonSuffix(
    List<LiftEvent> ronLifts,
    AppLocalizations l10n,
  ) {
    if (ronLifts.isEmpty) return '';
    final billed = ronLifts
        .where((e) => !e.paidDirectlyByParticipant)
        .fold<double>(0, (s, e) => s + e.directCostRon);
    final direct = ronLifts
        .where((e) => e.paidDirectlyByParticipant)
        .fold<double>(0, (s, e) => s + e.directCostRon);
    final parts = <String>[];
    if (billed > 0) {
      parts.add('+${billed.toStringAsFixed(0)} RON');
    }
    if (direct > 0) {
      parts.add(
        '${direct.toStringAsFixed(0)} RON ${l10n.reportPaidDirectly}',
      );
    }
    return parts.isEmpty ? '' : ' (${parts.join(', ')})';
  }

  /// Formats a date with localized weekday and `dd.MM.yyyy` (e.g. `Mie 23.12.2026` / `Wed 23.12.2026`).
  static String formatCampDate(DateTime dt, AppLocalizations l10n) {
    final days = [
      l10n.weekdayMon,
      l10n.weekdayTue,
      l10n.weekdayWed,
      l10n.weekdayThu,
      l10n.weekdayFri,
      l10n.weekdaySat,
      l10n.weekdaySun,
    ];
    final weekdayLabel = days[dt.weekday - 1];
    return '$weekdayLabel ${CampLogic.formatDateDots(dt)}';
  }
}

extension GpxActivityTypeL10n on GpxActivityType {
  String localizedLabel(AppLocalizations l10n) {
    switch (this) {
      case GpxActivityType.alpineSki:
        return l10n.gpxActivityAlpineSki;
      case GpxActivityType.snowboard:
        return l10n.gpxActivitySnowboard;
      case GpxActivityType.backcountrySki:
        return l10n.gpxActivityBackcountrySki;
      case GpxActivityType.walk:
        return l10n.gpxActivityWalk;
      case GpxActivityType.run:
        return l10n.gpxActivityRun;
      case GpxActivityType.ride:
        return l10n.gpxActivityRide;
    }
  }
}

extension GpxTrimSuggestionL10n on GpxTrimSuggestion {
  String localizedExplanation(AppLocalizations l10n) {
    switch (reason) {
      case GpxTrimReason.none:
        return '';
      case GpxTrimReason.stationaryEnd:
        return l10n.gpxTrimReasonStationaryEnd(trimmedEndMinutes);
      case GpxTrimReason.stationaryStart:
        return l10n.gpxTrimReasonStationaryStart(trimmedStartMinutes);
      case GpxTrimReason.stationaryBoth:
        return l10n.gpxTrimReasonStationaryBoth(
          trimmedStartMinutes,
          trimmedEndMinutes,
        );
      case GpxTrimReason.leftPoianaResort:
        return l10n.gpxTrimReasonLeftPoiana(trimmedEndMinutes);
      case GpxTrimReason.stationaryStartAndLeftResort:
        return l10n.gpxTrimReasonStartAndLeftPoiana(trimmedStartMinutes);
    }
  }
}

class GpxL10nFormatter {
  /// Formats a crisp WhatsApp-ready alert message with optional student info + Google Maps pin.
  static String formatAlertWhatsAppMessage({
    required CampAlert alert,
    Participant? participant,
    required String campName,
    required AppLocalizations l10n,
  }) {
    final String title = switch (alert.type) {
      AlertType.lostParticipant => l10n.alertWaTitleLost,
      AlertType.emergency => l10n.alertWaTitleEmergency,
      AlertType.lowPoints => l10n.alertWaTitleLowPoints,
      AlertType.meetup => l10n.alertWaTitleMeetup,
    };

    final buf = StringBuffer();
    buf.writeln('$title — $campName');
    buf.writeln('${l10n.alertWaInstructorLabel}: ${alert.createdByName}');
    if (alert.participantName != null &&
        alert.participantName!.trim().isNotEmpty) {
      final grp = participant?.currentGroupName != null
          ? ' (${l10n.alertWaGroupWord} ${participant!.currentGroupName})'
          : '';
      final phone = participant?.phone != null &&
              participant!.phone!.trim().isNotEmpty
          ? ' · Tel: ${participant.phone!.trim()}'
          : '';
      buf.writeln(
        '${l10n.alertWaParticipantLabel}: ${alert.participantName}$grp$phone',
      );
    }
    if (alert.message.trim().isNotEmpty) {
      buf.writeln('${l10n.alertWaDetailsLabel}: ${alert.message.trim()}');
    }
    if (alert.lat != null && alert.lng != null) {
      buf.writeln(
        '${l10n.alertWaLocationLabel}: https://maps.google.com/?q=${alert.lat!.toStringAsFixed(5)},${alert.lng!.toStringAsFixed(5)}',
      );
    }
    return buf.toString().trimRight();
  }
}
