import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_points/domain/logic/excel_camp_parser.dart';
import 'package:pdf_points/domain/logic/excel_cell_helpers.dart';
import 'package:pdf_points/domain/models/camp_models.dart';
import 'package:pdf_points/domain/models/lift_models.dart';
import 'package:spreadsheet_decoder/spreadsheet_decoder.dart';

/// Builds a minimal valid uncompressed (STORE) ZIP archive in pure Dart so
/// tests have zero dependency on transitive packages.
Uint8List _buildStoreZip(Map<String, String> textEntries) {
  final localHeaders = BytesBuilder();
  final centralDir = BytesBuilder();
  var entryCount = 0;

  for (final entry in textEntries.entries) {
    final nameBytes = utf8.encode(entry.key);
    final dataBytes = utf8.encode(entry.value);
    final crc = _crc32(dataBytes);
    final localOffset = localHeaders.length;

    // Local file header (30 bytes + filename + data)
    final lfh = ByteData(30)
      ..setUint32(0, 0x04034b50, Endian.little)
      ..setUint16(4, 20, Endian.little) // version needed
      ..setUint16(6, 0, Endian.little) // flags
      ..setUint16(8, 0, Endian.little) // compression = STORE
      ..setUint16(10, 0, Endian.little) // mod time
      ..setUint16(12, 0, Endian.little) // mod date
      ..setUint32(14, crc, Endian.little)
      ..setUint32(18, dataBytes.length, Endian.little)
      ..setUint32(22, dataBytes.length, Endian.little)
      ..setUint16(26, nameBytes.length, Endian.little)
      ..setUint16(28, 0, Endian.little);
    localHeaders
      ..add(lfh.buffer.asUint8List())
      ..add(nameBytes)
      ..add(dataBytes);

    // Central directory header (46 bytes + filename)
    final cdh = ByteData(46)
      ..setUint32(0, 0x02014b50, Endian.little)
      ..setUint16(4, 20, Endian.little) // version made by
      ..setUint16(6, 20, Endian.little) // version needed
      ..setUint16(8, 0, Endian.little) // flags
      ..setUint16(10, 0, Endian.little) // compression = STORE
      ..setUint16(12, 0, Endian.little) // mod time
      ..setUint16(14, 0, Endian.little) // mod date
      ..setUint32(16, crc, Endian.little)
      ..setUint32(20, dataBytes.length, Endian.little)
      ..setUint32(24, dataBytes.length, Endian.little)
      ..setUint16(28, nameBytes.length, Endian.little)
      ..setUint16(30, 0, Endian.little)
      ..setUint16(32, 0, Endian.little)
      ..setUint16(34, 0, Endian.little)
      ..setUint16(36, 0, Endian.little)
      ..setUint32(38, 0, Endian.little)
      ..setUint32(42, localOffset, Endian.little);
    centralDir
      ..add(cdh.buffer.asUint8List())
      ..add(nameBytes);
    entryCount++;
  }

  final cdOffset = localHeaders.length;
  final cdBytes = centralDir.toBytes();

  // End of central directory record (22 bytes)
  final eocd = ByteData(22)
    ..setUint32(0, 0x06054b50, Endian.little)
    ..setUint16(4, 0, Endian.little)
    ..setUint16(6, 0, Endian.little)
    ..setUint16(8, entryCount, Endian.little)
    ..setUint16(10, entryCount, Endian.little)
    ..setUint32(12, cdBytes.length, Endian.little)
    ..setUint32(16, cdOffset, Endian.little)
    ..setUint16(20, 0, Endian.little);

  final out = BytesBuilder()
    ..add(localHeaders.toBytes())
    ..add(cdBytes)
    ..add(eocd.buffer.asUint8List());
  return out.toBytes();
}

int _crc32(List<int> bytes) {
  var crc = 0xFFFFFFFF;
  for (final b in bytes) {
    crc ^= b;
    for (var i = 0; i < 8; i++) {
      crc = (crc & 1) != 0 ? (crc >>> 1) ^ 0xEDB88320 : (crc >>> 1);
    }
  }
  return (~crc) & 0xFFFFFFFF;
}

String _colLetter(int colIndex) {
  var n = colIndex + 1;
  final buf = StringBuffer();
  while (n > 0) {
    final rem = (n - 1) % 26;
    buf.write(String.fromCharCode(65 + rem));
    n = (n - 1) ~/ 26;
  }
  return buf.toString().split('').reversed.join();
}

String _xmlEscape(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&apos;');

/// Builds a minimal valid `.xlsx` workbook from `sheetName -> rows`.
/// Each row is a map of `colIndex (0-based) -> value (String | num)`.
Uint8List _buildXlsxBytes(Map<String, Map<int, Map<int, Object>>> sheets) {
  final sharedStrings = <String>[];
  final sharedIndex = <String, int>{};

  int internString(String s) {
    return sharedIndex.putIfAbsent(s, () {
      sharedStrings.add(s);
      return sharedStrings.length - 1;
    });
  }

  final sheetNames = sheets.keys.toList();
  final entries = <String, String>{};

  final contentTypes = StringBuffer()
    ..write('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>')
    ..write(
      '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">',
    )
    ..write(
      '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>',
    )
    ..write('<Default Extension="xml" ContentType="application/xml"/>')
    ..write(
      '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>',
    )
    ..write(
      '<Override PartName="/xl/sharedStrings.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sharedStrings+xml"/>',
    );

  final workbookSheets = StringBuffer();
  final workbookRels = StringBuffer()
    ..write('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>')
    ..write(
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">',
    );

  for (var i = 0; i < sheetNames.length; i++) {
    final idx = i + 1;
    final name = sheetNames[i];
    final rowsMap = sheets[name]!;

    contentTypes.write(
      '<Override PartName="/xl/worksheets/sheet$idx.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>',
    );
    workbookSheets.write(
      '<sheet name="${_xmlEscape(name)}" sheetId="$idx" r:id="rId$idx"/>',
    );
    workbookRels.write(
      '<Relationship Id="rId$idx" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet$idx.xml"/>',
    );

    final sortedRowKeys = rowsMap.keys.toList()..sort();
    final sheetXml = StringBuffer()
      ..write('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>')
      ..write(
        '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><sheetData>',
      );
    for (final rIdx in sortedRowKeys) {
      final colsMap = rowsMap[rIdx]!;
      final sortedColKeys = colsMap.keys.toList()..sort();
      sheetXml.write('<row r="${rIdx + 1}">');
      for (final cIdx in sortedColKeys) {
        final ref = '${_colLetter(cIdx)}${rIdx + 1}';
        final val = colsMap[cIdx]!;
        if (val is num) {
          sheetXml.write('<c r="$ref"><v>$val</v></c>');
        } else {
          final si = internString(val.toString());
          sheetXml.write('<c r="$ref" t="s"><v>$si</v></c>');
        }
      }
      sheetXml.write('</row>');
    }
    sheetXml.write('</sheetData></worksheet>');
    entries['xl/worksheets/sheet$idx.xml'] = sheetXml.toString();
  }

  final ssRelId = sheetNames.length + 1;
  workbookRels
    ..write(
      '<Relationship Id="rId$ssRelId" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/sharedStrings" Target="sharedStrings.xml"/>',
    )
    ..write('</Relationships>');
  contentTypes.write('</Types>');

  final ssXml = StringBuffer()
    ..write('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>')
    ..write(
      '<sst xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" count="${sharedStrings.length}" uniqueCount="${sharedStrings.length}">',
    );
  for (final s in sharedStrings) {
    ssXml.write('<si><t>${_xmlEscape(s)}</t></si>');
  }
  ssXml.write('</sst>');

  entries['[Content_Types].xml'] = contentTypes.toString();
  entries['_rels/.rels'] =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>'
      '</Relationships>';
  entries['xl/workbook.xml'] =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
      'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
      '<sheets>$workbookSheets</sheets></workbook>';
  entries['xl/_rels/workbook.xml.rels'] = workbookRels.toString();
  entries['xl/sharedStrings.xml'] = ssXml.toString();

  return _buildStoreZip(entries);
}

void main() {
  group('ExcelCellHelpers pure helpers', () {
    test('parseDayHeader handles Excel serial dates, ISO, DD.MM.YYYY, and RO/EN months', () {
      // Excel serial date (45325 = 2024-02-03, 45671 = 2025-01-14)
      expect(ExcelCellHelpers.parseDayHeader(45325, 2026), '2024-02-03');
      expect(ExcelCellHelpers.parseDayHeader(45671.0, 2026), '2025-01-14');
      expect(ExcelCellHelpers.parseDayHeader(120, 2026), isNull);
      expect(ExcelCellHelpers.parseDayHeader(80000, 2026), isNull);

      // ISO date & ISO timestamp
      expect(ExcelCellHelpers.parseDayHeader('2026-01-14', 2025), '2026-01-14');
      expect(
        ExcelCellHelpers.parseDayHeader('2026-02-09T09:00:00Z', 2025),
        '2026-02-09',
      );

      // DD.MM.YYYY
      expect(ExcelCellHelpers.parseDayHeader('4.1.2026', 2025), '2026-01-04');
      expect(ExcelCellHelpers.parseDayHeader('15.02.2026', 2025), '2026-02-15');

      // Romanian & English month strings
      expect(ExcelCellHelpers.parseDayHeader('14 Ian', 2026), '2026-01-14');
      expect(ExcelCellHelpers.parseDayHeader('04-Jan', 2026), '2026-01-04');
      expect(ExcelCellHelpers.parseDayHeader('15_Feb', 2026), '2026-02-15');
      expect(ExcelCellHelpers.parseDayHeader('5 Mai', 2026), '2026-05-05');
      expect(ExcelCellHelpers.parseDayHeader('12 Iun', 2026), '2026-06-12');
      expect(ExcelCellHelpers.parseDayHeader('20 Iul', 2026), '2026-07-20');
      expect(ExcelCellHelpers.parseDayHeader('01 Dec', 2026), '2026-12-01');

      // Invalid / empty inputs
      expect(ExcelCellHelpers.parseDayHeader(null, 2026), isNull);
      expect(ExcelCellHelpers.parseDayHeader('   ', 2026), isNull);
      expect(ExcelCellHelpers.parseDayHeader('Total', 2026), isNull);
      expect(ExcelCellHelpers.parseDayHeader('15 Xyz', 2026), isNull);
    });

    test('fmtIsoDate and shiftIsoDayToYear clamp invalid days including leap years', () {
      expect(ExcelCellHelpers.fmtIsoDate(2024, 2, 29), '2024-02-29');
      expect(ExcelCellHelpers.fmtIsoDate(2025, 2, 29), '2025-02-28');
      expect(ExcelCellHelpers.fmtIsoDate(2027, 13, 40), '2027-12-31');

      expect(
        ExcelCellHelpers.shiftIsoDayToYear('2024-02-29', 2027),
        '2027-02-28',
      );
      expect(
        ExcelCellHelpers.shiftIsoDayToYear('2025-01-14', 2027),
        '2027-01-14',
      );
      expect(
        ExcelCellHelpers.shiftIsoDayToYear('invalid-date', 2027),
        'invalid-date',
      );
    });

    test('inferCampType classifies kids, touring, snowboard, adolescents, and default adultSki', () {
      expect(
        ExcelCellHelpers.inferCampType('Poiana 1', PricingCategory.child),
        CampType.kids,
      );
      expect(
        ExcelCellHelpers.inferCampType('Tabara Copii 2', PricingCategory.adult),
        CampType.kids,
      );
      expect(
        ExcelCellHelpers.inferCampType('Kids Camp Poiana', PricingCategory.adult),
        CampType.kids,
      );
      expect(
        ExcelCellHelpers.inferCampType('Ski de tura Bucegi', PricingCategory.adult),
        CampType.skiTouring,
      );
      expect(
        ExcelCellHelpers.inferCampType('Ski Tour Sinaia', PricingCategory.adult),
        CampType.skiTouring,
      );
      expect(
        ExcelCellHelpers.inferCampType('Snowboard Adulti', PricingCategory.adult),
        CampType.adultSnowboard,
      );
      expect(
        ExcelCellHelpers.inferCampType('SB Poiana', PricingCategory.adult),
        CampType.adultSnowboard,
      );
      expect(
        ExcelCellHelpers.inferCampType('Tabara Adolescenti', PricingCategory.adult),
        CampType.adolescents,
      );
      expect(
        ExcelCellHelpers.inferCampType('Schi Adulti 1', PricingCategory.adult),
        CampType.adultSki,
      );
    });

    test('slugify transliterates Romanian diacritics and handles edge cases', () {
      expect(
        ExcelCellHelpers.slugify('Schi Adulți — Poiana Brașov 2027!'),
        'schi-adulti-poiana-brasov-2027',
      );
      expect(ExcelCellHelpers.slugify('ĂÂÎȘŞȚŢ'), 'aaisstt');
      expect(ExcelCellHelpers.slugify('---   !!! ---'), 'tabara');
    });

    test('computeInviteExpiresAt uses last ski day + 1 day UTC when in future, else now + 14 days', () {
      final futureExpiry = ExcelCellHelpers.computeInviteExpiresAt([
        '2035-01-16',
        '2035-01-14',
        '2035-01-17',
      ]);
      expect(futureExpiry, DateTime.utc(2035, 1, 18, 23, 59, 59));

      final before = DateTime.now().toUtc().add(const Duration(days: 13));
      final after = DateTime.now().toUtc().add(const Duration(days: 15));
      final pastExpiry = ExcelCellHelpers.computeInviteExpiresAt(['2020-01-10']);
      expect(pastExpiry.isAfter(before), isTrue);
      expect(pastExpiry.isBefore(after), isTrue);

      final emptyExpiry = ExcelCellHelpers.computeInviteExpiresAt(const []);
      expect(emptyExpiry.isAfter(before), isTrue);
      expect(emptyExpiry.isBefore(after), isTrue);
    });

    test('cellText, cellNumber, findCell, and extractExcelPassword handle bounds and commas', () {
      final bytes = _buildXlsxBytes({
        'Data': {
          0: {0: 'Title', 1: 'Meta'},
          2: {1: 'Password', 2: 'Poiana Țară!'},
          3: {0: '12,5', 1: 42, 2: 'not-a-number'},
        },
      });
      final table = SpreadsheetDecoder.decodeBytes(bytes, update: false)
          .tables['Data']!;

      expect(ExcelCellHelpers.cellText(table, 0, 1), 'Meta');
      expect(ExcelCellHelpers.cellText(table, -1, 0), '');
      expect(ExcelCellHelpers.cellText(table, 99, 0), '');
      expect(ExcelCellHelpers.cellText(table, 0, 99), '');

      expect(ExcelCellHelpers.cellNumber(table, 3, 0), 12.5);
      expect(ExcelCellHelpers.cellNumber(table, 3, 1), 42.0);
      expect(ExcelCellHelpers.cellNumber(table, 3, 2), 0.0);
      expect(ExcelCellHelpers.cellNumber(table, 99, 0), 0.0);

      expect(ExcelCellHelpers.extractExcelPassword(table), 'poiana-tara');
      expect(ExcelCellHelpers.extractExcelPassword(null), isNull);
    });
  });

  group('ExcelCampParser.parse end-to-end .xlsx decoding', () {
    Uint8List buildFullCampWorkbook({
      String title = 'Schi Adulți 1 — Poiana 2025',
      String dataPassword = 'poianapass',
      String tipTabara = 'A',
      double fixedAdult = 6.5,
      double fixedChild = 4.0,
    }) {
      return _buildXlsxBytes({
        'Points': {
          0: {1: title},
          2: {
            0: 'Group',
            1: 'Last Name',
            2: 'First Name',
            3: '14 Ian',
            4: 45672, // 2025-01-15
            5: '16.01.2025',
            6: 'Total',
            7: 'Deposit',
            8: 'Comment',
            9: 'Phone',
            10: 'Email',
          },
          3: {
            0: 'Alex',
            1: 'Popescu',
            2: 'Andrei',
            3: 18,
            4: 24,
            5: 0,
            6: 42,
            7: 400,
            8: 'Intermediar',
            9: '0722111222',
            10: 'andrei@example.com',
          },
          4: {
            0: 'Elena',
            1: 'Ionescu',
            2: 'Maria',
            3: 12,
            4: 0,
            5: 30,
            6: 42,
            7: 350,
            8: '',
            9: '0722333444',
            10: 'maria@example.com',
          },
          5: {1: 'Total', 2: '', 6: 84},
          7: {1: 'Ski & SB Instructors'},
          8: {1: 'Munteanu', 2: 'Alex', 3: 36, 4: 18},
          9: {1: 'Radu', 2: 'Elena', 3: 0, 4: 24},
          12: {1: 'Tip tabara', 2: tipTabara},
          13: {1: 'Price per point fixed (Adults)', 2: fixedAdult},
          14: {1: 'Price per point fixed (Children)', 2: fixedChild},
          // SkiCards inventory block (rows 20..50, cols 14..26)
          22: {15: 'Serial nr.'},
          23: {14: 'A', 15: '1640-1', 16: 40, 18: 'Alex Munteanu'},
          24: {14: 'C', 15: '6090-8', 16: 12, 18: 'Elena Radu'},
          25: {14: 'X', 15: 'IGNORED-1', 16: 99, 18: 'Skip'},
        },
        'Data': {
          1: {1: 'Password', 2: dataPassword},
        },
      });
    }

    test('parses camp metadata, shifted ski days, students, instructors, pricing, and ski cards', () {
      final bytes = buildFullCampWorkbook();
      final parsed = ExcelCampParser.parse(
        bytes: bytes,
        fileName: 'poiana_2025.xlsx',
        targetYear: 2027,
        importExistingPoints: false,
      );

      expect(parsed.sourceFileName, 'poiana_2025.xlsx');
      expect(parsed.camp.name, 'Schi Adulți 1 — Poiana 2027');
      expect(parsed.camp.id, 'camp-schi-adulti-1-poiana-2027');
      expect(parsed.camp.joinCode, 'poianapass-2027');
      expect(parsed.camp.campType, CampType.adultSki);
      expect(parsed.camp.pricingCategory, PricingCategory.adult);
      expect(parsed.camp.skiDays, ['2027-01-14', '2027-01-15', '2027-01-16']);
      expect(parsed.camp.pricing.fixedPointPriceAdult, 6.5);
      expect(parsed.camp.pricing.fixedPointPriceChild, 4.0);

      expect(parsed.studentCount, 2);
      expect(parsed.instructorCount, 2);

      final andrei = parsed.participants.firstWhere((p) => p.id == 'p-001');
      expect(andrei.firstName, 'Andrei');
      expect(andrei.lastName, 'Popescu');
      expect(andrei.deposit, 400);
      expect(andrei.comment, 'Intermediar');
      expect(andrei.phone, '0722111222');
      expect(andrei.email, 'andrei@example.com');
      // Group assignment is intentionally omitted when importExistingPoints is false
      expect(andrei.currentGroupName, isNull);

      final alexInstr = parsed.participants.firstWhere((p) => p.id == 'i-01');
      expect(alexInstr.isInstructor, isTrue);
      expect(alexInstr.firstName, 'Alex');
      expect(alexInstr.lastName, 'Munteanu');
      expect(alexInstr.sortOrder, 1001);

      expect(parsed.liftEvents, isEmpty);

      expect(parsed.cards.length, 2);
      expect(parsed.cards[0].serialNumber, '1640-1');
      expect(parsed.cards[0].cardType, PricingCategory.adult);
      expect(parsed.cards[0].pointsBeforeCamp, 40);
      expect(parsed.cards[0].assignedInstructorName, 'Alex Munteanu');
      expect(parsed.cards[1].serialNumber, '6090-8');
      expect(parsed.cards[1].cardType, PricingCategory.child);
      expect(parsed.cards[1].pointsBeforeCamp, 12);
    });

    test('imports existing daily points and group names when importExistingPoints is true', () {
      final bytes = buildFullCampWorkbook(
        title: 'Copii 1 Poiana',
        dataPassword: 'pdfiarna', // default password falls back to slug
        tipTabara: 'C',
      );
      final parsed = ExcelCampParser.parse(
        bytes: bytes,
        fileName: 'copii.xlsx',
        targetYear: 2027,
        importExistingPoints: true,
      );

      expect(parsed.camp.name, 'Copii 1 Poiana - 2027');
      expect(parsed.camp.joinCode, 'copii-1-poiana-2027');
      expect(parsed.camp.campType, CampType.kids);
      expect(parsed.camp.pricingCategory, PricingCategory.child);

      final andrei = parsed.participants.firstWhere((p) => p.id == 'p-001');
      expect(andrei.currentGroupName, 'Alex');

      // 2 events for Andrei (18, 24) + 2 for Maria (12, 30) + 2 for Alex (36, 18) + 1 for Elena (24) = 7
      expect(parsed.liftEvents.length, 7);
      final studentEvents =
          parsed.liftEvents.where((e) => !e.personIsInstructor).toList();
      final instrEvents =
          parsed.liftEvents.where((e) => e.personIsInstructor).toList();
      expect(studentEvents.length, 4);
      expect(instrEvents.length, 3);
      expect(
        studentEvents.every(
          (e) =>
              e.cardType == PricingCategory.child &&
              e.source == LiftEventSource.excelImport,
        ),
        isTrue,
      );
      expect(
        instrEvents.every((e) => e.cardType == PricingCategory.adult),
        isTrue,
      );
    });

    test('preserves original year when targetYear is null', () {
      final bytes = buildFullCampWorkbook(title: 'Schi Adulti 2025');
      final parsed = ExcelCampParser.parse(
        bytes: bytes,
        fileName: 'adulti.xlsx',
        targetYear: null,
      );
      expect(parsed.camp.name, 'Schi Adulti 2025');
      expect(parsed.camp.skiDays, ['2025-01-14', '2025-01-15', '2025-01-16']);
      expect(parsed.camp.joinCode, 'poianapass-2025');
    });

    test('throws FormatException when Points sheet or required headers are missing', () {
      final noPoints = _buildXlsxBytes({
        'Other': {
          0: {0: 'Hello'},
        },
      });
      expect(
        () => ExcelCampParser.parse(bytes: noPoints, fileName: 'bad.xlsx'),
        throwsFormatException,
      );

      final noNameCols = _buildXlsxBytes({
        'Points': {
          0: {1: 'Camp 2026'},
          2: {0: 'Group', 1: 'Total'},
        },
      });
      expect(
        () => ExcelCampParser.parse(bytes: noNameCols, fileName: 'noname.xlsx'),
        throwsFormatException,
      );

      final noTotalCol = _buildXlsxBytes({
        'Points': {
          0: {1: 'Camp 2026'},
          2: {1: 'Last Name', 2: 'First Name', 3: '14 Ian'},
        },
      });
      expect(
        () => ExcelCampParser.parse(bytes: noTotalCol, fileName: 'nototal.xlsx'),
        throwsFormatException,
      );
    });
  });
}
