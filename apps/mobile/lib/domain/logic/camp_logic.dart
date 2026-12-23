import 'dart:ui';

import '../../core/constants/poiana_constants.dart';
import '../../core/l10n/app_strings.dart';
import '../../l10n/generated/app_localizations.dart';
import '../models/camp_models.dart';
import '../models/lift_models.dart';

/// Pure business logic for the mobile instructor app (zero Firebase or Flutter UI deps).
class CampLogic {
  static AppLocalizations _l10n(AppLang lang) =>
      lookupAppLocalizations(Locale(lang == AppLang.en ? 'en' : 'ro'));

  /// Computes live estimated remaining points for each physical card.
  static List<CardBalanceInfo> computeCardBalances({
    required List<SkiCard> cards,
    required List<LiftEvent> liftEvents,
    int lowThreshold = kLowCardPointsThreshold,
  }) {
    final usedByCard = <String, int>{};
    for (final ev in liftEvents) {
      if (ev.deleted || ev.pricingMode != LiftPricingMode.points) continue;
      final cid = ev.cardId;
      if (cid != null) {
        usedByCard[cid] = (usedByCard[cid] ?? 0) + ev.points;
      }
    }

    return cards.map((card) {
      final used = usedByCard[card.id] ?? 0;
      final remaining = card.pointsBeforeCamp + card.pointsLoadedInCamp - used;
      return CardBalanceInfo(
        card: card,
        pointsUsedTracked: used,
        estimatedRemaining: remaining,
        isLow: remaining <= lowThreshold,
      );
    }).toList();
  }

  /// Automatically picks the best card for [person] (Adult for instructors, Child/Adult for students)
  /// unless [explicitCardOverrideId] is provided.
  static ({String? cardId, PricingCategory cardType}) resolveCardForPerson({
    required Participant person,
    required Camp camp,
    required List<CardBalanceInfo> instructorCards,
    required List<SkiCard> allCampCards,
    String? explicitCardOverrideId,
  }) {
    final neededType = person.effectiveCategory(camp.pricingCategory);

    if (explicitCardOverrideId != null && explicitCardOverrideId.isNotEmpty) {
      for (final card in allCampCards) {
        if (card.id == explicitCardOverrideId) {
          return (cardId: card.id, cardType: card.cardType);
        }
      }
    }

    // Prefer an instructor card of the right type with positive balance
    for (final info in instructorCards) {
      if (info.card.cardType == neededType && info.estimatedRemaining > 0) {
        return (cardId: info.card.id, cardType: neededType);
      }
    }
    for (final info in instructorCards) {
      if (info.card.cardType == neededType) {
        return (cardId: info.card.id, cardType: neededType);
      }
    }
    return (cardId: null, cardType: neededType);
  }

  /// Returns participant full names who already have an identical lift within [window] (default 3 min).
  static List<String> findRecentDuplicateNames({
    required List<LiftEvent> existingEvents,
    required List<Participant> allParticipants,
    required List<String> candidatePersonIds,
    required String liftName,
    required DateTime now,
    Duration window = kDuplicateLiftWindow,
  }) {
    final normalizedLift = liftName.trim().toLowerCase();
    final peopleById = {for (final p in allParticipants) p.id: p};
    final result = <String>[];

    for (final pid in candidatePersonIds) {
      final hasDup = existingEvents.any((ev) {
        if (ev.deleted || ev.personId != pid) return false;
        if (ev.liftName.trim().toLowerCase() != normalizedLift) return false;
        final evTime = DateTime.tryParse(ev.timestamp);
        if (evTime == null) return false;
        return now.difference(evTime).abs() <= window;
      });
      if (hasDup) {
        final person = peopleById[pid];
        result.add(person?.fullName ?? pid);
      }
    }

    return result;
  }

  /// Sums points for each person on [day] (excluding deleted & direct RON lifts).
  static Map<String, int> pointsByPersonForDay({
    required List<LiftEvent> liftEvents,
    required String day,
  }) {
    final map = <String, int>{};
    for (final ev in liftEvents) {
      if (ev.deleted || ev.day != day || ev.pricingMode != LiftPricingMode.points) {
        continue;
      }
      map[ev.personId] = (map[ev.personId] ?? 0) + ev.points;
    }
    return map;
  }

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
    required AppLang lang,
  }) {
    final l10n = _l10n(lang);
    final dayEvents = liftEvents.where((e) => !e.deleted && e.day == day).toList();
    bool isRecordedByMe(LiftEvent e) =>
        e.recordedByUid == instructor.id ||
        (instructor.linkedUserId != null &&
            e.recordedByUid == instructor.linkedUserId);

    final myDayEvents = dayEvents.where(isRecordedByMe).toList();
    final allPtsMap = pointsByPersonForDay(liftEvents: dayEvents, day: day);
    final myPtsMap = pointsByPersonForDay(liftEvents: myDayEvents, day: day);

    final buf = StringBuffer();
    buf.writeln('${camp.name} — ${instructor.firstName} (${formatIsoDateDisplay(day)})');
    buf.writeln('');

    int myCardTotalPts = 0;
    for (final s in groupStudents) {
      final myPts = myPtsMap[s.id] ?? 0;
      final allPts = allPtsMap[s.id] ?? 0;
      myCardTotalPts += myPts;
      final ronLifts = myDayEvents
          .where((e) => e.personId == s.id && e.pricingMode == LiftPricingMode.directRon)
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

    // Include guest lifts & students transferred away mid-day whose morning lifts were on my card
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
        final grp =
            person?.currentGroupName != null ? ' (${person!.currentGroupName})' : '';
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

  /// Classifies a camp relative to [now] (defaults to local current date):
  /// - `past`: archived OR last ski day is strictly before today
  /// - `live`: today is between `firstSkiDay - 1 day` (arrival eve) and `lastSkiDay`
  /// - `upcoming`: starts after tomorrow (or has no skiDays configured yet)
  static CampTimeState classifyCampTime(Camp camp, {DateTime? now}) {
    if (camp.status == CampStatus.archived) return CampTimeState.past;
    if (camp.skiDays.isEmpty) return CampTimeState.upcoming;

    final sorted = [...camp.skiDays]..sort();
    final first = DateTime.tryParse(sorted.first);
    final last = DateTime.tryParse(sorted.last);
    if (first == null || last == null) return CampTimeState.upcoming;

    final refNow = now ?? DateTime.now();
    final today = DateTime(refNow.year, refNow.month, refNow.day);
    final liveStart = DateTime(first.year, first.month, first.day)
        .subtract(const Duration(days: 1));
    final lastDay = DateTime(last.year, last.month, last.day);

    if (today.isAfter(lastDay)) return CampTimeState.past;
    if (!today.isBefore(liveStart) && !today.isAfter(lastDay)) {
      return CampTimeState.live;
    }
    return CampTimeState.upcoming;
  }

  /// Sorts camps cleanly: LIVE first, then upcoming (earliest start first), then past (most recent first).
  static List<Camp> sortCampsForDisplay(List<Camp> camps, {DateTime? now}) {
    int rank(Camp c) {
      switch (classifyCampTime(c, now: now)) {
        case CampTimeState.live:
          return 0;
        case CampTimeState.upcoming:
          return 1;
        case CampTimeState.past:
          return 2;
      }
    }

    String firstDayKey(Camp c) {
      if (c.skiDays.isEmpty) return '9999-99-99';
      final s = [...c.skiDays]..sort();
      return s.first;
    }

    final copy = [...camps];
    copy.sort((a, b) {
      final ra = rank(a);
      final rb = rank(b);
      if (ra != rb) return ra.compareTo(rb);
      final ka = firstDayKey(a);
      final kb = firstDayKey(b);
      // Past camps sorted newest first; live & upcoming sorted earliest first
      return ra == 2 ? kb.compareTo(ka) : ka.compareTo(kb);
    });
    return copy;
  }

  /// Resolves the camp to open automatically in "Grupa Mea" on app startup:
  /// 1. Any currently LIVE camp (if multiple live, prefer [savedCampId] if among them)
  /// 2. Otherwise [savedCampId] if it exists in [camps] and is NOT past
  /// 3. Otherwise null (so the app opens on the "Tabere" tab)
  static String? resolveAutoActiveCampId(
    List<Camp> camps, {
    String? savedCampId,
    DateTime? now,
  }) {
    if (camps.isEmpty) return null;

    final liveCamps = camps
        .where((c) => classifyCampTime(c, now: now) == CampTimeState.live)
        .toList();
    if (liveCamps.isNotEmpty) {
      if (savedCampId != null && liveCamps.any((c) => c.id == savedCampId)) {
        return savedCampId;
      }
      return liveCamps.first.id;
    }

    if (savedCampId != null) {
      for (final c in camps) {
        if (c.id == savedCampId &&
            classifyCampTime(c, now: now) != CampTimeState.past) {
          return c.id;
        }
      }
    }

    return null;
  }

  /// Default camp duration in calendar days matching v1 (`kCampDaysLength = 5`:
  /// arrival evening on day 1 + 4 ski days through day 5).
  static const int defaultCampDaysLength = 5;

  /// Formats a [DateTime] as `YYYY-MM-DD` (storage/API ISO key).
  static String formatIsoDate(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  /// Formats a [DateTime] in Romanian/app-wide display format `dd.MM.yyyy`.
  static String formatDateDots(DateTime dt) {
    final dd = dt.day.toString().padLeft(2, '0');
    final mm = dt.month.toString().padLeft(2, '0');
    final yyyy = dt.year.toString().padLeft(4, '0');
    return '$dd.$mm.$yyyy';
  }

  /// Converts an ISO date (`YYYY-MM-DD` or ISO timestamp) to `dd.MM.yyyy`.
  static String formatIsoDateDisplay(String iso) {
    final trimmed = iso.trim();
    if (trimmed.length >= 10) {
      final parts = trimmed.substring(0, 10).split('-');
      if (parts.length == 3 &&
          parts[0].length == 4 &&
          parts[1].length == 2 &&
          parts[2].length == 2) {
        return '${parts[2]}.${parts[1]}.${parts[0]}';
      }
    }
    final dt = DateTime.tryParse(trimmed);
    if (dt != null) return formatDateDots(dt);
    return iso;
  }

  /// Converts an ISO date (`YYYY-MM-DD`) to compact `dd.MM` for day tabs and summaries.
  static String formatShortDayMonth(String iso) {
    final trimmed = iso.trim();
    if (trimmed.length >= 10) {
      final parts = trimmed.substring(0, 10).split('-');
      if (parts.length == 3 && parts[1].length == 2 && parts[2].length == 2) {
        return '${parts[2]}.${parts[1]}';
      }
    }
    return iso;
  }

  /// Formats the full camp calendar period (arrival eve through final ski day)
  /// as `dd.MM.yyyy → dd.MM.yyyy`.
  static String formatCampPeriod(List<String> skiDays) {
    if (skiDays.isEmpty) return '';
    final range = extractCampDateRange(skiDays);
    return '${formatDateDots(range.startDate)} → ${formatDateDots(range.endDate)}';
  }

  /// Formats a date with localized weekday and `dd.MM.yyyy` (e.g. `Mie 23.12.2026` / `Wed 23.12.2026`).
  static String formatCampDate(DateTime dt, AppLang lang) {
    final l10n = _l10n(lang);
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
    return '$weekdayLabel ${formatDateDots(dt)}';
  }

  /// Default `(startDate, endDate)` for a new camp matching v1:
  /// `startDate = today`, `endDate = startDate + 4 days` (5 calendar days / 4 ski days).
  static ({DateTime startDate, DateTime endDate}) defaultNewCampDateRange({
    DateTime? now,
  }) {
    final ref = now ?? DateTime.now();
    final start = DateTime(ref.year, ref.month, ref.day);
    return (startDate: start, endDate: computeEndDateForStart(start));
  }

  /// Computes the default end date when the user changes start date (v1 rule: +4 days).
  static DateTime computeEndDateForStart(DateTime startDate) {
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    return start.add(const Duration(days: defaultCampDaysLength - 1));
  }

  /// Converts camp `(startDate, endDate)` to `skiDays` using v1 semantics:
  /// - Multi-day camp (`endDate > startDate`): `startDate` is arrival evening,
  ///   so skiing runs from `startDate + 1 day` through `endDate` inclusive.
  /// - Single-day camp (`endDate <= startDate`): returns `[startDate]`.
  static List<String> buildSkiDaysFromRange(
    DateTime startDate,
    DateTime endDate,
  ) {
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final end = DateTime(endDate.year, endDate.month, endDate.day);
    if (!end.isAfter(start)) {
      return [formatIsoDate(start)];
    }
    final days = <String>[];
    var cursor = start.add(const Duration(days: 1));
    while (!cursor.isAfter(end)) {
      days.add(formatIsoDate(cursor));
      cursor = cursor.add(const Duration(days: 1));
    }
    return days;
  }

  /// Inverse of [buildSkiDaysFromRange] for editing existing camps:
  /// returns `startDate = firstSkiDay - 1 day` (arrival eve) and `endDate = lastSkiDay`.
  static ({DateTime startDate, DateTime endDate}) extractCampDateRange(
    List<String> skiDays, {
    DateTime? now,
  }) {
    if (skiDays.isEmpty) return defaultNewCampDateRange(now: now);
    final sorted = [...skiDays]..sort();
    final first = DateTime.tryParse(sorted.first);
    final last = DateTime.tryParse(sorted.last);
    if (first == null || last == null) {
      return defaultNewCampDateRange(now: now);
    }
    final firstNorm = DateTime(first.year, first.month, first.day);
    final lastNorm = DateTime(last.year, last.month, last.day);
    return (
      startDate: firstNorm.subtract(const Duration(days: 1)),
      endDate: lastNorm,
    );
  }

  /// Auto-computes invite code expiration (`lastSkiDay + 1 day` at 23:59:59 UTC).
  static DateTime defaultInviteExpiry(List<String> skiDays, {DateTime? now}) {
    if (skiDays.isNotEmpty) {
      final sorted = [...skiDays]..sort();
      final last = DateTime.tryParse(sorted.last);
      if (last != null) {
        return DateTime.utc(last.year, last.month, last.day + 1, 23, 59, 59);
      }
    }
    final ref = (now ?? DateTime.now()).toUtc();
    return DateTime.utc(ref.year, ref.month, ref.day + 14, 23, 59, 59);
  }
}

enum CampTimeState { live, upcoming, past }


