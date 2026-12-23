import 'package:spreadsheet_decoder/spreadsheet_decoder.dart';

import '../models/camp_models.dart';
import '../models/lift_models.dart';

/// Pure-Dart spreadsheet reading, date parsing, lookup, pricing, and card
/// extraction helpers used by [ExcelCampParser].
class ExcelCellHelpers {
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

  static String cellText(SpreadsheetTable table, int row, int col) {
    if (row < 0 || row >= table.maxRows) return '';
    final r = table.rows[row];
    if (col < 0 || col >= r.length) return '';
    final v = r[col];
    if (v == null) return '';
    return v.toString().trim();
  }

  static double cellNumber(SpreadsheetTable table, int row, int col) {
    if (row < 0 || row >= table.maxRows) return 0;
    final r = table.rows[row];
    if (col < 0 || col >= r.length) return 0;
    final v = r[col];
    if (v == null) return 0;
    if (v is num) return v.toDouble();
    final cleaned = v.toString().replaceAll(',', '.').trim();
    return double.tryParse(cleaned) ?? 0;
  }

  static ({int row, int col})? findCell(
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

  static String? parseDayHeader(dynamic raw, int fallbackYear) {
    if (raw == null) return null;

    // Excel serial date number (e.g. 45325 = 2024-02-03)
    if (raw is num && raw > 35000 && raw < 70000) {
      final epoch = DateTime.utc(1899, 12, 30);
      final dt = epoch.add(Duration(days: raw.round()));
      return fmtIsoDate(dt.year, dt.month, dt.day);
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
      return fmtIsoDate(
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
        return fmtIsoDate(fallbackYear, mon, day);
      }
    }

    return null;
  }

  static String fmtIsoDate(int year, int month, int day) {
    final safeMonth = month.clamp(1, 12);
    final maxDay = DateTime.utc(year, safeMonth + 1, 0).day;
    final safeDay = day.clamp(1, maxDay);
    return '${year.toString().padLeft(4, '0')}-${safeMonth.toString().padLeft(2, '0')}-${safeDay.toString().padLeft(2, '0')}';
  }

  static String shiftIsoDayToYear(String isoDay, int targetYear) {
    final parts = isoDay.split('-');
    if (parts.length != 3) return isoDay;
    final month = int.tryParse(parts[1]) ?? 1;
    final day = int.tryParse(parts[2]) ?? 1;
    return fmtIsoDate(targetYear, month, day);
  }

  static CampType inferCampType(String name, PricingCategory pricingCategory) {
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

  static String slugify(String input) {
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

  static String? extractExcelPassword(SpreadsheetTable? dataSheet) {
    if (dataSheet == null) return null;
    final pwCell = findCell(
      dataSheet,
      (t) => t.toLowerCase() == 'password',
      startRow: 0,
      endRow: 10,
      startCol: 0,
      endCol: 10,
    );
    if (pwCell == null) return null;
    final cand = cellText(dataSheet, pwCell.row, pwCell.col + 1);
    return cand.isNotEmpty ? slugify(cand) : null;
  }

  /// Extracts pricing category (Tip tabara) & fixed point prices below the
  /// participant rows.
  static ({
    PricingCategory pricingCategory,
    double fixedAdult,
    double fixedChild,
  }) extractPricing(SpreadsheetTable pointsSheet, int startRow) {
    PricingCategory pricingCategory = PricingCategory.adult;
    final tipLabel = findCell(
      pointsSheet,
      (t) => t.toLowerCase().contains('tip tabara'),
      startRow: startRow,
      endRow: pointsSheet.maxRows - 1,
      startCol: 0,
      endCol: 15,
    );
    if (tipLabel != null) {
      final rawCat =
          cellText(pointsSheet, tipLabel.row, tipLabel.col + 1).toUpperCase();
      if (rawCat == 'C') pricingCategory = PricingCategory.child;
    }

    double fixedAdult = 6.0;
    double fixedChild = 3.5;
    final fixedAdultLabel = findCell(
      pointsSheet,
      (t) => t.toLowerCase().contains('price per point fixed (adults)'),
      startRow: startRow,
      endRow: pointsSheet.maxRows - 1,
      startCol: 0,
      endCol: 15,
    );
    if (fixedAdultLabel != null) {
      final v = cellNumber(
        pointsSheet,
        fixedAdultLabel.row,
        fixedAdultLabel.col + 1,
      );
      if (v > 0) fixedAdult = v;
    }
    final fixedChildLabel = findCell(
      pointsSheet,
      (t) => t.toLowerCase().contains('price per point fixed (children)'),
      startRow: startRow,
      endRow: pointsSheet.maxRows - 1,
      startCol: 0,
      endCol: 15,
    );
    if (fixedChildLabel != null) {
      final v = cellNumber(
        pointsSheet,
        fixedChildLabel.row,
        fixedChildLabel.col + 1,
      );
      if (v > 0) fixedChild = v;
    }

    return (
      pricingCategory: pricingCategory,
      fixedAdult: fixedAdult,
      fixedChild: fixedChild,
    );
  }

  /// Parses the physical SkiCards inventory table ("Serial nr.") from the
  /// Points sheet.
  static List<SkiCard> parseSkiCards(SpreadsheetTable pointsSheet) {
    final cards = <SkiCard>[];
    final invHeader = findCell(
      pointsSheet,
      (t) => t.toLowerCase() == 'serial nr.',
      startRow: 20,
      endRow: 50,
      startCol: 14,
      endCol: 26,
    );
    if (invHeader == null) return cards;

    final endInv = (invHeader.row + 34) < pointsSheet.maxRows
        ? invHeader.row + 34
        : pointsSheet.maxRows - 1;
    for (int r = invHeader.row + 1; r <= endInv; r++) {
      final cat = cellText(pointsSheet, r, invHeader.col - 1).toUpperCase();
      final serial = cellText(pointsSheet, r, invHeader.col);
      if ((cat != 'A' && cat != 'C') || serial.isEmpty) continue;
      final beforePts = cellNumber(pointsSheet, r, invHeader.col + 1).round();
      final owner = cellText(pointsSheet, r, invHeader.col + 3);
      cards.add(SkiCard(
        id: 'card-$r',
        serialNumber: serial,
        cardType: cat == 'C' ? PricingCategory.child : PricingCategory.adult,
        assignedInstructorName: owner.isNotEmpty ? owner : null,
        pointsBeforeCamp: beforePts,
        pointsLoadedInCamp: 0,
      ));
    }
    return cards;
  }

  /// Invite expiration: last ski day + 1 day at 23:59:59 UTC (minimum now + 14
  /// days if dates are in the past).
  static DateTime computeInviteExpiresAt(List<String> skiDays) {
    DateTime inviteExpiresAt =
        DateTime.now().toUtc().add(const Duration(days: 14));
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
    return inviteExpiresAt;
  }
}
