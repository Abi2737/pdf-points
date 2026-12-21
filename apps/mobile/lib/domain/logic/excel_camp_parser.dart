import 'dart:typed_data';

import 'package:spreadsheet_decoder/spreadsheet_decoder.dart';

import '../../core/constants/poiana_constants.dart';
import '../models/camp_models.dart';
import '../models/lift_models.dart';

class ParsedExcelCamp {
  final String sourceFileName;
  final Camp camp;
  final DateTime inviteExpiresAt;
  final List<Participant> participants;
  final List<SkiCard> cards;
  final List<LiftEvent> liftEvents;

  const ParsedExcelCamp({
    required this.sourceFileName,
    required this.camp,
    required this.inviteExpiresAt,
    required this.participants,
    required this.cards,
    required this.liftEvents,
  });

  int get studentCount => participants.where((p) => !p.isInstructor).length;
  int get instructorCount => participants.where((p) => p.isInstructor).length;
}

/// Pure-Dart parser for official PdF Points `.xlsx` camp spreadsheets.
/// Runs 100% locally in the browser/device so participant data goes straight to private Firestore.
class ExcelCampParser {
  static const Map<String, int> _monthMap = {
    'jan': 1,
    'ian': 1,
    'feb': 2,
    'mar': 3,
    'apr': 4,
    'may': 5,
    'mai': 5,
    'jun': 6,
    'iun': 6,
    'jul': 7,
    'iul': 7,
    'aug': 8,
    'sep': 9,
    'oct': 10,
    'nov': 11,
    'dec': 12,
  };

  static String _cellText(SpreadsheetTable table, int row, int col) {
    if (row < 0 || row >= table.maxRows) return '';
    final r = table.rows[row];
    if (col < 0 || col >= r.length) return '';
    final v = r[col];
    if (v == null) return '';
    return v.toString().trim();
  }

  static double _cellNumber(SpreadsheetTable table, int row, int col) {
    if (row < 0 || row >= table.maxRows) return 0;
    final r = table.rows[row];
    if (col < 0 || col >= r.length) return 0;
    final v = r[col];
    if (v == null) return 0;
    if (v is num) return v.toDouble();
    final cleaned = v.toString().replaceAll(',', '.').trim();
    return double.tryParse(cleaned) ?? 0;
  }

  static ({int row, int col})? _findCell(
    SpreadsheetTable table,
    bool Function(String text) matcher, {
    int startRow = 0,
    int? endRow,
    int startCol = 0,
    int endCol = 30,
  }) {
    final maxR = (endRow != null && endRow < table.maxRows)
        ? endRow
        : table.maxRows - 1;
    for (int r = startRow; r <= maxR; r++) {
      final row = table.rows[r];
      final maxC = endCol < row.length ? endCol : row.length - 1;
      for (int c = startCol; c <= maxC; c++) {
        final txt = row[c]?.toString().trim() ?? '';
        if (txt.isNotEmpty && matcher(txt)) {
          return (row: r, col: c);
        }
      }
    }
    return null;
  }

  static String? _parseDayHeader(dynamic raw, int fallbackYear) {
    if (raw == null) return null;

    // Excel serial date number (e.g. 45325 = 2024-02-03)
    if (raw is num && raw > 35000 && raw < 70000) {
      final epoch = DateTime.utc(1899, 12, 30);
      final dt = epoch.add(Duration(days: raw.round()));
      return _fmtIsoDate(dt.year, dt.month, dt.day);
    }

    final s = raw.toString().trim();
    if (s.isEmpty) return null;

    // ISO YYYY-MM-DD or YYYY-MM-DDTHH:mm...
    final isoMatch = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(s);
    if (isoMatch != null) {
      return '${isoMatch.group(1)}-${isoMatch.group(2)}-${isoMatch.group(3)}';
    }

    // DD.MM.YYYY
    final dotMatch = RegExp(r'^(\d{1,2})\.(\d{1,2})\.(\d{4})$').firstMatch(s);
    if (dotMatch != null) {
      return _fmtIsoDate(
        int.parse(dotMatch.group(3)!),
        int.parse(dotMatch.group(2)!),
        int.parse(dotMatch.group(1)!),
      );
    }

    // DD-Mon or DD_Mon (e.g. 04-Jan, 14_Feb)
    final dmMatch = RegExp(r'^(\d{1,2})[-_\s]([a-zA-Z]{3,})').firstMatch(s);
    if (dmMatch != null) {
      final day = int.parse(dmMatch.group(1)!);
      final mon = _monthMap[dmMatch.group(2)!.substring(0, 3).toLowerCase()];
      if (mon != null && day >= 1 && day <= 31) {
        return _fmtIsoDate(fallbackYear, mon, day);
      }
    }

    return null;
  }

  static String _fmtIsoDate(int year, int month, int day) {
    final safeMonth = month.clamp(1, 12);
    final maxDay = DateTime.utc(year, safeMonth + 1, 0).day;
    final safeDay = day.clamp(1, maxDay);
    return '${year.toString().padLeft(4, '0')}-${safeMonth.toString().padLeft(2, '0')}-${safeDay.toString().padLeft(2, '0')}';
  }

  static String _shiftIsoDayToYear(String isoDay, int targetYear) {
    final parts = isoDay.split('-');
    if (parts.length != 3) return isoDay;
    final month = int.tryParse(parts[1]) ?? 1;
    final day = int.tryParse(parts[2]) ?? 1;
    return _fmtIsoDate(targetYear, month, day);
  }

  static CampType _inferCampType(String name, PricingCategory pricingCategory) {
    final lower = name.toLowerCase();
    if (pricingCategory == PricingCategory.child ||
        lower.contains('copii') ||
        lower.contains('kids')) {
      return CampType.kids;
    }
    if (lower.contains('tura') || lower.contains('tour')) {
      return CampType.skiTouring;
    }
    if (lower.contains('snowboard') || lower.contains('sb')) {
      return CampType.adultSnowboard;
    }
    if (lower.contains('adolescent')) {
      return CampType.adolescents;
    }
    return CampType.adultSki;
  }

  static String _slugify(String input) {
    const replacements = {
      'ă': 'a',
      'â': 'a',
      'î': 'i',
      'ș': 's',
      'ş': 's',
      'ț': 't',
      'ţ': 't',
    };
    var out = input.toLowerCase();
    replacements.forEach((k, v) => out = out.replaceAll(k, v));
    out = out.replaceAll(RegExp(r'[^a-z0-9]+'), '-');
    out = out.replaceAll(RegExp(r'^-+|-+$'), '');
    return out.isEmpty ? 'tabara' : out;
  }

  static ParsedExcelCamp parse({
    required Uint8List bytes,
    required String fileName,
    int? targetYear = 2027,
    bool importExistingPoints = false,
  }) {
    final decoder = SpreadsheetDecoder.decodeBytes(bytes, update: false);
    final pointsSheet = decoder.tables['Points'];
    if (pointsSheet == null) {
      throw FormatException(
        'Fișierul "$fileName" nu conține sheet-ul "Points".',
      );
    }

    final rawCampName = _cellText(pointsSheet, 0, 1);
    final baseName = rawCampName.isNotEmpty
        ? rawCampName
        : fileName.replaceAll(RegExp(r'\.xlsx?$', caseSensitive: false), '');

    final yearMatch = RegExp(r'\b(20\d{2})\b').firstMatch(baseName);
    final originalYear = yearMatch != null
        ? int.parse(yearMatch.group(1)!)
        : DateTime.now().year;
    final effectiveYear = targetYear ?? originalYear;

    final campName = targetYear != null
        ? (yearMatch != null
            ? baseName.replaceAll(RegExp(r'\b20\d{2}\b'), '$targetYear')
            : '$baseName - $targetYear')
        : baseName;

    // Optional password from Data sheet
    String? excelPassword;
    final dataSheet = decoder.tables['Data'];
    if (dataSheet != null) {
      final pwCell = _findCell(
        dataSheet,
        (t) => t.toLowerCase() == 'password',
        startRow: 0,
        endRow: 10,
        startCol: 0,
        endCol: 10,
      );
      if (pwCell != null) {
        final cand = _cellText(dataSheet, pwCell.row, pwCell.col + 1);
        if (cand.isNotEmpty) excelPassword = _slugify(cand);
      }
    }

    // Locate header row (First Name / Last Name)
    final firstNameHeader = _findCell(
      pointsSheet,
      (t) => t.toLowerCase() == 'first name',
      startRow: 0,
      endRow: 15,
      startCol: 0,
      endCol: 10,
    );
    final lastNameHeader = _findCell(
      pointsSheet,
      (t) => t.toLowerCase() == 'last name',
      startRow: 0,
      endRow: 15,
      startCol: 0,
      endCol: 10,
    );
    if (firstNameHeader == null || lastNameHeader == null) {
      throw FormatException(
        'Nu am găsit coloanele "Last Name" și "First Name" în "$fileName".',
      );
    }

    final headerRow = firstNameHeader.row;
    final groupHeader = _findCell(
      pointsSheet,
      (t) => t.toLowerCase() == 'group',
      startRow: headerRow,
      endRow: headerRow,
      startCol: 0,
      endCol: 10,
    );
    final totalHeader = _findCell(
      pointsSheet,
      (t) => t.toLowerCase() == 'total',
      startRow: headerRow,
      endRow: headerRow,
      startCol: firstNameHeader.col + 1,
      endCol: 20,
    );
    final depositHeader = _findCell(
      pointsSheet,
      (t) => t.toLowerCase() == 'deposit',
      startRow: headerRow,
      endRow: headerRow,
      startCol: firstNameHeader.col + 1,
      endCol: 20,
    );
    final commentHeader = _findCell(
      pointsSheet,
      (t) =>
          t.toLowerCase().startsWith('coment') ||
          t.toLowerCase().startsWith('comment'),
      startRow: headerRow,
      endRow: headerRow,
      startCol: firstNameHeader.col + 1,
      endCol: 24,
    );
    final phoneHeader = _findCell(
      pointsSheet,
      (t) =>
          t.toLowerCase().contains('phone') ||
          t.toLowerCase().contains('telefon'),
      startRow: headerRow,
      endRow: headerRow,
      startCol: 0,
      endCol: 24,
    );
    final emailHeader = _findCell(
      pointsSheet,
      (t) => t.toLowerCase().contains('email') || t.toLowerCase().contains('e-mail'),
      startRow: headerRow,
      endRow: headerRow,
      startCol: 0,
      endCol: 24,
    );

    if (totalHeader == null) {
      throw FormatException(
        'Nu am găsit coloana "Total" în antetul tabelului din "$fileName".',
      );
    }

    // Extract ski days between First Name and Total
    final dayColumns = <({int col, String day})>[];
    for (int c = firstNameHeader.col + 1; c < totalHeader.col; c++) {
      final rawVal = pointsSheet.rows[headerRow].length > c
          ? pointsSheet.rows[headerRow][c]
          : null;
      var parsed = _parseDayHeader(rawVal, originalYear) ??
          _fmtIsoDate(originalYear, 1, c - firstNameHeader.col);
      if (targetYear != null) {
        parsed = _shiftIsoDayToYear(parsed, targetYear);
      }
      dayColumns.add((col: c, day: parsed));
    }
    final skiDays = dayColumns.map((d) => d.day).toList();

    // Locate Instructors separator row
    final instructorsRowCell = _findCell(
      pointsSheet,
      (t) {
        final l = t.toLowerCase();
        return l == 'ski & sb instructors' || l == 'ski instructors';
      },
      startRow: headerRow + 1,
      endRow: pointsSheet.maxRows - 1,
      startCol: 0,
      endCol: 5,
    );
    final participantsEndRow = instructorsRowCell != null
        ? instructorsRowCell.row - 1
        : pointsSheet.maxRows - 1;

    // Pricing category (Tip tabara) & pricing values
    PricingCategory pricingCategory = PricingCategory.adult;
    final tipLabel = _findCell(
      pointsSheet,
      (t) => t.toLowerCase().contains('tip tabara'),
      startRow: participantsEndRow,
      endRow: pointsSheet.maxRows - 1,
      startCol: 0,
      endCol: 15,
    );
    if (tipLabel != null) {
      final rawCat =
          _cellText(pointsSheet, tipLabel.row, tipLabel.col + 1).toUpperCase();
      if (rawCat == 'C') pricingCategory = PricingCategory.child;
    }

    double fixedAdult = 6.0;
    double fixedChild = 3.5;
    final fixedAdultLabel = _findCell(
      pointsSheet,
      (t) => t.toLowerCase().contains('price per point fixed (adults)'),
      startRow: participantsEndRow,
      endRow: pointsSheet.maxRows - 1,
      startCol: 0,
      endCol: 15,
    );
    if (fixedAdultLabel != null) {
      final v = _cellNumber(
        pointsSheet,
        fixedAdultLabel.row,
        fixedAdultLabel.col + 1,
      );
      if (v > 0) fixedAdult = v;
    }
    final fixedChildLabel = _findCell(
      pointsSheet,
      (t) => t.toLowerCase().contains('price per point fixed (children)'),
      startRow: participantsEndRow,
      endRow: pointsSheet.maxRows - 1,
      startCol: 0,
      endCol: 15,
    );
    if (fixedChildLabel != null) {
      final v = _cellNumber(
        pointsSheet,
        fixedChildLabel.row,
        fixedChildLabel.col + 1,
      );
      if (v > 0) fixedChild = v;
    }

    final campType = _inferCampType(campName, pricingCategory);
    final slug = _slugify(campName);
    final campId = 'camp-$slug';
    final joinCode = (excelPassword != null &&
            excelPassword.isNotEmpty &&
            excelPassword != 'pdfiarna')
        ? '$excelPassword-$effectiveYear'
        : slug;

    final nowIso = DateTime.now().toUtc().toIso8601String();
    final participants = <Participant>[];
    final liftEvents = <LiftEvent>[];

    // Parse students
    int sortOrder = 1;
    for (int r = headerRow + 1; r <= participantsEndRow; r++) {
      final lastName = _cellText(pointsSheet, r, lastNameHeader.col);
      final firstName = _cellText(pointsSheet, r, firstNameHeader.col);
      if (firstName.isEmpty && lastName.isEmpty) continue;
      final lowerCombo = '$firstName $lastName'.toLowerCase();
      if (lowerCombo.contains('total') || lowerCombo.contains('instructors')) {
        continue;
      }

      final groupName = groupHeader != null
          ? _cellText(pointsSheet, r, groupHeader.col)
          : '';
      final deposit =
          depositHeader != null ? _cellNumber(pointsSheet, r, depositHeader.col) : 0.0;
      final comment =
          commentHeader != null ? _cellText(pointsSheet, r, commentHeader.col) : '';
      final phone =
          phoneHeader != null ? _cellText(pointsSheet, r, phoneHeader.col) : '';
      final email =
          emailHeader != null ? _cellText(pointsSheet, r, emailHeader.col) : '';

      final personId = 'p-${sortOrder.toString().padLeft(3, '0')}';
      participants.add(Participant(
        id: personId,
        sortOrder: sortOrder,
        firstName: firstName,
        lastName: lastName,
        phone: phone,
        email: email,
        currentGroupName:
            importExistingPoints && groupName.isNotEmpty ? groupName : null,
        isInstructor: false,
        deposit: deposit,
        comment: comment.isNotEmpty ? comment : null,
      ));

      if (importExistingPoints) {
        for (final dc in dayColumns) {
          final pts = _cellNumber(pointsSheet, r, dc.col).round();
          if (pts > 0) {
            liftEvents.add(LiftEvent(
              id: 'imp-$personId-${dc.day}',
              day: dc.day,
              timestamp: '${dc.day}T16:00:00.000Z',
              personId: personId,
              personIsInstructor: false,
              recordedByUid: 'excel-import',
              isGuestLift: false,
              pricingMode: LiftPricingMode.points,
              liftId: 'excel-daily-import',
              liftName: 'Import Excel (total zi)',
              liftType: LiftType.other,
              locationName: kPoianaBrasovLocation,
              points: pts,
              cardType: pricingCategory,
              source: LiftEventSource.excelImport,
              createdAt: nowIso,
            ));
          }
        }
      }
      sortOrder++;
    }

    // Parse instructors underneath separator row
    if (instructorsRowCell != null) {
      int instrIdx = 1;
      final endInstr = (instructorsRowCell.row + 20) < pointsSheet.maxRows
          ? instructorsRowCell.row + 20
          : pointsSheet.maxRows - 1;
      for (int r = instructorsRowCell.row + 1; r <= endInstr; r++) {
        final lastName = _cellText(pointsSheet, r, lastNameHeader.col);
        final firstName = _cellText(pointsSheet, r, firstNameHeader.col);
        if (firstName.isEmpty && lastName.isEmpty) break;

        final instrId = 'i-${instrIdx.toString().padLeft(2, '0')}';
        participants.add(Participant(
          id: instrId,
          sortOrder: 1000 + instrIdx,
          firstName: firstName,
          lastName: lastName,
          isInstructor: true,
          deposit: 0,
        ));

        if (importExistingPoints) {
          for (final dc in dayColumns) {
            final pts = _cellNumber(pointsSheet, r, dc.col).round();
            if (pts > 0) {
              liftEvents.add(LiftEvent(
                id: 'imp-$instrId-${dc.day}',
                day: dc.day,
                timestamp: '${dc.day}T16:00:00.000Z',
                personId: instrId,
                personIsInstructor: true,
                recordedByUid: 'excel-import',
                isGuestLift: false,
                pricingMode: LiftPricingMode.points,
                liftId: 'excel-daily-import',
                liftName: 'Import Excel (total zi)',
                liftType: LiftType.other,
                locationName: kPoianaBrasovLocation,
                points: pts,
                cardType: PricingCategory.adult,
                source: LiftEventSource.excelImport,
                createdAt: nowIso,
              ));
            }
          }
        }
        instrIdx++;
      }
    }

    // Parse physical SkiCards inventory (Serial nr.)
    final cards = <SkiCard>[];
    final invHeader = _findCell(
      pointsSheet,
      (t) => t.toLowerCase() == 'serial nr.',
      startRow: 20,
      endRow: 50,
      startCol: 14,
      endCol: 26,
    );
    if (invHeader != null) {
      final endInv = (invHeader.row + 34) < pointsSheet.maxRows
          ? invHeader.row + 34
          : pointsSheet.maxRows - 1;
      for (int r = invHeader.row + 1; r <= endInv; r++) {
        final cat = _cellText(pointsSheet, r, invHeader.col - 1).toUpperCase();
        final serial = _cellText(pointsSheet, r, invHeader.col);
        if ((cat != 'A' && cat != 'C') || serial.isEmpty) continue;
        final beforePts = _cellNumber(pointsSheet, r, invHeader.col + 1).round();
        final owner = _cellText(pointsSheet, r, invHeader.col + 3);
        cards.add(SkiCard(
          id: 'card-$r',
          serialNumber: serial,
          cardType: cat == 'C' ? PricingCategory.child : PricingCategory.adult,
          assignedInstructorName: owner.isNotEmpty ? owner : null,
          pointsBeforeCamp: beforePts,
          pointsLoadedInCamp: 0,
        ));
      }
    }

    // Invite expiration: last ski day + 1 day at 23:59:59 UTC (minimum now + 14 days if dates are in the past)
    DateTime inviteExpiresAt = DateTime.now().toUtc().add(const Duration(days: 14));
    if (skiDays.isNotEmpty) {
      final sorted = [...skiDays]..sort();
      final lastDt = DateTime.tryParse('${sorted.last}T23:59:59Z');
      if (lastDt != null) {
        final candidate = lastDt.add(const Duration(days: 1));
        if (candidate.isAfter(DateTime.now().toUtc())) {
          inviteExpiresAt = candidate;
        }
      }
    }

    final camp = Camp(
      id: campId,
      name: campName,
      campCode: slug,
      joinCode: joinCode,
      campType: campType,
      pricingCategory: pricingCategory,
      skiDays: skiDays,
      lifts: kPoianaDefaultLifts,
      pricing: CampPricingConfig(
        fixedPointPriceAdult: fixedAdult,
        fixedPointPriceChild: fixedChild,
      ),
    );

    return ParsedExcelCamp(
      sourceFileName: fileName,
      camp: camp,
      inviteExpiresAt: inviteExpiresAt,
      participants: participants,
      cards: cards,
      liftEvents: liftEvents,
    );
  }
}
