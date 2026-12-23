import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_points/core/l10n/app_lang.dart';
import 'package:pdf_points/core/validation/form_validators.dart';

void main() {
  final l10nRo = AppLang.ro.l10n;
  final l10nEn = AppLang.en.l10n;
  group('CapitalizeWordsInputFormatter & person name validation', () {
    test('auto-capitalizes words, hyphenated names, and Romanian diacritics', () {
      const formatter = CapitalizeWordsInputFormatter();

      TextEditingValue apply(String text) => formatter.formatEditUpdate(
            TextEditingValue.empty,
            TextEditingValue(
              text: text,
              selection: TextSelection.collapsed(offset: text.length),
            ),
          );

      expect(apply('andrei').text, 'Andrei');
      expect(apply('ana-maria').text, 'Ana-Maria');
      expect(apply('ștefan cel mare').text, 'Ștefan Cel Mare');
    });

    test('validates person names (rejects digits like Test1 and <2 chars, allows lowercase freely)', () {
      expect(
        FormValidators.validatePersonName('Andrei', l10n: l10nRo, isFirstName: true),
        isNull,
      );
      expect(
        FormValidators.validatePersonName('Ana-Maria', l10n: l10nRo, isFirstName: true),
        isNull,
      );
      expect(
        FormValidators.validatePersonName('Ștefan', l10n: l10nRo, isFirstName: true),
        isNull,
      );
      expect(
        FormValidators.validatePersonName('andrei', l10n: l10nRo, isFirstName: true),
        isNull,
      );
      expect(
        FormValidators.validatePersonName('Test1', l10n: l10nRo, isFirstName: true),
        isNotNull,
      );
      expect(
        FormValidators.validatePersonName('A', l10n: l10nRo, isFirstName: true),
        isNotNull,
      );
      expect(
        FormValidators.normalizeName('  ana   maria  '),
        'ana maria',
      );
    });
  });

  group('Phone canonicalization, hashing & login identifier validation', () {
    test('canonicalizes RO mobile variants to identical +407xxxxxxxx and SHA-256 hash', () {
      const variants = [
        '0722123456',
        '0722 123 456',
        '0722-123-456',
        '+40 722 123 456',
        '+40722123456',
        '0040722123456',
      ];
      final expectedHash = FormValidators.hashCanonicalPhone('+40722123456');
      expect(expectedHash.length, 64);

      for (final v in variants) {
        expect(FormValidators.canonicalizePhone(v), '+40722123456');
        expect(FormValidators.hashCanonicalPhone(v), expectedHash);
        expect(FormValidators.validatePhone(v, l10n: l10nRo), isNull);
      }
    });

    test('rejects invalid phone numbers and accepts international E.164 & 00-prefixed formats', () {
      expect(FormValidators.validatePhone('', l10n: l10nRo), isNotNull);
      expect(FormValidators.validatePhone('0722123', l10n: l10nRo), isNotNull);
      expect(FormValidators.validatePhone('0722abc456', l10n: l10nRo), isNotNull);
      expect(FormValidators.validatePhone('(085468545', l10n: l10nRo), isNotNull);
      expect(FormValidators.validatePhone('+40 722 12345', l10n: l10nRo), isNotNull);

      // European & global international phone formats
      const validIntl = <String, String>{
        '+44 7911 123456': '+447911123456',
        '+44 (0) 7911 123456': '+447911123456',
        '+40 (0) 722 123 456': '+40722123456',
        '0049 1512 34567890': '+49151234567890',
        '+373 69 123 456': '+37369123456',
        '+33 (0) 6 12 34 56 78': '+33612345678',
        '+39 320 123 4567': '+393201234567',
        '+1 (555) 123-4567': '+15551234567',
      };
      for (final entry in validIntl.entries) {
        expect(
          FormValidators.validatePhone(entry.key, l10n: l10nEn),
          isNull,
          reason: 'Expected ${entry.key} to be valid',
        );
        expect(FormValidators.canonicalizePhone(entry.key), entry.value);
      }
    });

    test('validateLoginIdentifier validates both Email and Phone cleanly', () {
      expect(
        FormValidators.validateLoginIdentifier('instructor@pdf.ro', l10n: l10nRo),
        isNull,
      );
      expect(
        FormValidators.validateLoginIdentifier('0722 123 456', l10n: l10nRo),
        isNull,
      );
      expect(
        FormValidators.validateLoginIdentifier('+40722123456', l10n: l10nRo),
        isNull,
      );
      expect(
        FormValidators.validateLoginIdentifier('bad@email', l10n: l10nRo),
        isNotNull,
      );
      expect(
        FormValidators.validateLoginIdentifier('07123', l10n: l10nRo),
        isNotNull,
      );
    });

    test('validatePassword shows concise min-length message without remaining count', () {
      expect(FormValidators.validatePassword('123', l10n: l10nRo), 'Minim 6 caractere');
      expect(FormValidators.validatePassword('123', l10n: l10nEn), 'At least 6 characters');
      expect(FormValidators.validatePassword('123456', l10n: l10nRo), isNull);
    });

    test('validateCampInviteCode enforces 3-32 safe ASCII chars (no spaces, slashes, or accents)', () {
      expect(FormValidators.validateCampInviteCode('pdf2027', l10n: l10nRo), isNull);
      expect(FormValidators.validateCampInviteCode('Poiana_Camp-2027', l10n: l10nEn), isNull);
      expect(FormValidators.normalizeCampInviteCode('  Poiana-2027 '), 'poiana-2027');
      expect(FormValidators.validateCampInviteCode('', l10n: l10nRo), isNotNull);
      expect(FormValidators.validateCampInviteCode('ab', l10n: l10nRo), isNotNull);
      expect(FormValidators.validateCampInviteCode('a' * 33, l10n: l10nRo), isNotNull);
      expect(FormValidators.validateCampInviteCode('test cu spatii', l10n: l10nRo), isNotNull);
      expect(FormValidators.validateCampInviteCode('camp/2027', l10n: l10nRo), isNotNull);
      expect(FormValidators.validateCampInviteCode('tabără2027', l10n: l10nRo), isNotNull);
    });
  });
}
