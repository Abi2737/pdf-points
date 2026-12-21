import '../../core/constants/poiana_constants.dart';
import '../../core/l10n/app_strings.dart';
import '../models/camp_models.dart';
import '../models/lift_models.dart';

/// Pure business logic for the mobile instructor app (zero Firebase or Flutter UI deps).
class CampLogic {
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
    final isRo = lang == AppLang.ro;
    final dayEvents = liftEvents.where((e) => !e.deleted && e.day == day).toList();
    bool isRecordedByMe(LiftEvent e) =>
        e.recordedByUid == instructor.id ||
        (instructor.linkedUserId != null &&
            e.recordedByUid == instructor.linkedUserId);

    final myDayEvents = dayEvents.where(isRecordedByMe).toList();
    final allPtsMap = pointsByPersonForDay(liftEvents: dayEvents, day: day);
    final myPtsMap = pointsByPersonForDay(liftEvents: myDayEvents, day: day);

    final buf = StringBuffer();
    buf.writeln('${camp.name} — ${instructor.firstName} ($day)');
    buf.writeln('');

    int myCardTotalPts = 0;
    for (final s in groupStudents) {
      final myPts = myPtsMap[s.id] ?? 0;
      final allPts = allPtsMap[s.id] ?? 0;
      myCardTotalPts += myPts;
      final ronLifts = myDayEvents
          .where((e) => e.personId == s.id && e.pricingMode == LiftPricingMode.directRon)
          .toList();
      final ronSuffix = _formatRonSuffix(ronLifts, isRo);
      final splitNote = allPts != myPts
          ? ' (${isRo ? 'total zi' : 'day total'}: $allPts ${isRo ? 'pct' : 'pts'})'
          : '';
      buf.writeln('${s.fullName}: $myPts ${isRo ? 'pct' : 'pts'}$ronSuffix$splitNote');
    }

    final instrPts = myPtsMap[instructor.id] ?? allPtsMap[instructor.id] ?? 0;
    myCardTotalPts += instrPts;
    buf.writeln(
      '${instructor.fullName} (Instructor): $instrPts ${isRo ? 'pct' : 'pts'}',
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
      buf.writeln(
        isRo
            ? 'Alți participanți / mutați (pe cartela mea):'
            : 'Guests / transferred students (on my card):',
      );
      for (final entry in otherEventsByPerson.entries) {
        final person = peopleById[entry.key];
        final pts = entry.value
            .where((e) => e.pricingMode == LiftPricingMode.points)
            .fold<int>(0, (s, e) => s + e.points);
        myCardTotalPts += pts;
        final ronLifts = entry.value
            .where((e) => e.pricingMode == LiftPricingMode.directRon)
            .toList();
        final ronSuffix = _formatRonSuffix(ronLifts, isRo);
        final grp =
            person?.currentGroupName != null ? ' (${person!.currentGroupName})' : '';
        buf.writeln(
          '• ${person?.fullName ?? entry.key}$grp: $pts ${isRo ? 'pct' : 'pts'}$ronSuffix',
        );
      }
    }

    buf.writeln('');
    buf.writeln('Total: $myCardTotalPts ${isRo ? 'pct' : 'pts'}');
    return buf.toString().trimRight();
  }

  static String _formatRonSuffix(List<LiftEvent> ronLifts, bool isRo) {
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
        '${direct.toStringAsFixed(0)} RON ${isRo ? 'plătit direct' : 'paid directly'}',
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
}

enum CampTimeState { live, upcoming, past }

