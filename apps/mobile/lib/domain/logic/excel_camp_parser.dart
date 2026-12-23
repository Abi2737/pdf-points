import 'dart:typed_data';

import 'package:spreadsheet_decoder/spreadsheet_decoder.dart';

import '../../core/constants/poiana_constants.dart';
import '../models/camp_models.dart';
import '../models/lift_models.dart';
import 'excel_cell_helpers.dart';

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

    final rawCampName = ExcelCellHelpers.cellText(pointsSheet, 0, 1);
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
    final excelPassword =
        ExcelCellHelpers.extractExcelPassword(decoder.tables['Data']);

    // Locate header row (First Name / Last Name)
    final firstNameHeader = ExcelCellHelpers.findCell(
      pointsSheet,
      (t) => t.toLowerCase() == 'first name',
      startRow: 0,
      endRow: 15,
      startCol: 0,
      endCol: 10,
    );
    final lastNameHeader = ExcelCellHelpers.findCell(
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
    final groupHeader = ExcelCellHelpers.findCell(
      pointsSheet,
      (t) => t.toLowerCase() == 'group',
      startRow: headerRow,
      endRow: headerRow,
      startCol: 0,
      endCol: 10,
    );
    final totalHeader = ExcelCellHelpers.findCell(
      pointsSheet,
      (t) => t.toLowerCase() == 'total',
      startRow: headerRow,
      endRow: headerRow,
      startCol: firstNameHeader.col + 1,
      endCol: 20,
    );
    final depositHeader = ExcelCellHelpers.findCell(
      pointsSheet,
      (t) => t.toLowerCase() == 'deposit',
      startRow: headerRow,
      endRow: headerRow,
      startCol: firstNameHeader.col + 1,
      endCol: 20,
    );
    final commentHeader = ExcelCellHelpers.findCell(
      pointsSheet,
      (t) =>
          t.toLowerCase().startsWith('coment') ||
          t.toLowerCase().startsWith('comment'),
      startRow: headerRow,
      endRow: headerRow,
      startCol: firstNameHeader.col + 1,
      endCol: 24,
    );
    final phoneHeader = ExcelCellHelpers.findCell(
      pointsSheet,
      (t) =>
          t.toLowerCase().contains('phone') ||
          t.toLowerCase().contains('telefon'),
      startRow: headerRow,
      endRow: headerRow,
      startCol: 0,
      endCol: 24,
    );
    final emailHeader = ExcelCellHelpers.findCell(
      pointsSheet,
      (t) =>
          t.toLowerCase().contains('email') ||
          t.toLowerCase().contains('e-mail'),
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
      var parsed = ExcelCellHelpers.parseDayHeader(rawVal, originalYear) ??
          ExcelCellHelpers.fmtIsoDate(originalYear, 1, c - firstNameHeader.col);
      if (targetYear != null) {
        parsed = ExcelCellHelpers.shiftIsoDayToYear(parsed, targetYear);
      }
      dayColumns.add((col: c, day: parsed));
    }
    final skiDays = dayColumns.map((d) => d.day).toList();

    // Locate Instructors separator row
    final instructorsRowCell = ExcelCellHelpers.findCell(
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
    final pricing =
        ExcelCellHelpers.extractPricing(pointsSheet, participantsEndRow);
    final pricingCategory = pricing.pricingCategory;

    final campType = ExcelCellHelpers.inferCampType(campName, pricingCategory);
    final slug = ExcelCellHelpers.slugify(campName);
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
      final lastName =
          ExcelCellHelpers.cellText(pointsSheet, r, lastNameHeader.col);
      final firstName =
          ExcelCellHelpers.cellText(pointsSheet, r, firstNameHeader.col);
      if (firstName.isEmpty && lastName.isEmpty) continue;
      final lowerCombo = '$firstName $lastName'.toLowerCase();
      if (lowerCombo.contains('total') || lowerCombo.contains('instructors')) {
        continue;
      }

      final groupName = groupHeader != null
          ? ExcelCellHelpers.cellText(pointsSheet, r, groupHeader.col)
          : '';
      final deposit = depositHeader != null
          ? ExcelCellHelpers.cellNumber(pointsSheet, r, depositHeader.col)
          : 0.0;
      final comment = commentHeader != null
          ? ExcelCellHelpers.cellText(pointsSheet, r, commentHeader.col)
          : '';
      final phone = phoneHeader != null
          ? ExcelCellHelpers.cellText(pointsSheet, r, phoneHeader.col)
          : '';
      final email = emailHeader != null
          ? ExcelCellHelpers.cellText(pointsSheet, r, emailHeader.col)
          : '';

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
        _appendImportedPoints(
          pointsSheet: pointsSheet,
          row: r,
          dayColumns: dayColumns,
          personId: personId,
          personIsInstructor: false,
          cardType: pricingCategory,
          nowIso: nowIso,
          liftEvents: liftEvents,
        );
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
        final lastName =
            ExcelCellHelpers.cellText(pointsSheet, r, lastNameHeader.col);
        final firstName =
            ExcelCellHelpers.cellText(pointsSheet, r, firstNameHeader.col);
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
          _appendImportedPoints(
            pointsSheet: pointsSheet,
            row: r,
            dayColumns: dayColumns,
            personId: instrId,
            personIsInstructor: true,
            cardType: PricingCategory.adult,
            nowIso: nowIso,
            liftEvents: liftEvents,
          );
        }
        instrIdx++;
      }
    }

    final cards = ExcelCellHelpers.parseSkiCards(pointsSheet);
    final inviteExpiresAt = ExcelCellHelpers.computeInviteExpiresAt(skiDays);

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
        fixedPointPriceAdult: pricing.fixedAdult,
        fixedPointPriceChild: pricing.fixedChild,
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

  static void _appendImportedPoints({
    required SpreadsheetTable pointsSheet,
    required int row,
    required List<({int col, String day})> dayColumns,
    required String personId,
    required bool personIsInstructor,
    required PricingCategory cardType,
    required String nowIso,
    required List<LiftEvent> liftEvents,
  }) {
    for (final dc in dayColumns) {
      final pts = ExcelCellHelpers.cellNumber(pointsSheet, row, dc.col).round();
      if (pts > 0) {
        liftEvents.add(LiftEvent(
          id: 'imp-$personId-${dc.day}',
          day: dc.day,
          timestamp: '${dc.day}T16:00:00.000Z',
          personId: personId,
          personIsInstructor: personIsInstructor,
          recordedByUid: 'excel-import',
          isGuestLift: false,
          pricingMode: LiftPricingMode.points,
          liftId: 'excel-daily-import',
          liftName: 'Import Excel (total zi)',
          liftType: LiftType.other,
          locationName: kPoianaBrasovLocation,
          points: pts,
          cardType: cardType,
          source: LiftEventSource.excelImport,
          createdAt: nowIso,
        ));
      }
    }
  }
}
