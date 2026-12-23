import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_points/core/validation/form_validators.dart';

void main() {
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
        FormValidators.validatePersonName('Andrei', isRo: true, isFirstName: true),
        isNull,
      );
      expect(
        FormValidators.validatePersonName('Ana-Maria', isRo: true, isFirstName: true),
        isNull,
      );
      expect(
        FormValidators.validatePersonName('Ștefan', isRo: true, isFirstName: true),
        isNull,
      );
      expect(
        FormValidators.validatePersonName('andrei', isRo: true, isFirstName: true),
        isNull,
      );
      expect(
        FormValidators.validatePersonName('Test1', isRo: true, isFirstName: true),
        isNotNull,
      );
      expect(
        FormValidators.validatePersonName('A', isRo: true, isFirstName: true),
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
        expect(FormValidators.validatePhone(v, isRo: true), isNull);
      }
    });

    test('rejects invalid phone numbers and accepts international E.164', () {
      expect(FormValidators.validatePhone('', isRo: true), isNotNull);
      expect(FormValidators.validatePhone('0722123', isRo: true), isNotNull);
      expect(FormValidators.validatePhone('0722abc456', isRo: true), isNotNull);
      expect(FormValidators.validatePhone('(085468545', isRo: true), isNotNull);
      expect(FormValidators.validatePhone('+44 7911 123456', isRo: false), isNull);
    });

    test('validateLoginIdentifier validates both Email and Phone cleanly', () {
      expect(
        FormValidators.validateLoginIdentifier('instructor@pdf.ro', isRo: true),
        isNull,
      );
      expect(
        FormValidators.validateLoginIdentifier('0722 123 456', isRo: true),
        isNull,
      );
      expect(
        FormValidators.validateLoginIdentifier('+40722123456', isRo: true),
        isNull,
      );
      expect(
        FormValidators.validateLoginIdentifier('bad@email', isRo: true),
        isNotNull,
      );
      expect(
        FormValidators.validateLoginIdentifier('07123', isRo: true),
        isNotNull,
      );
    });

    test('validatePassword shows concise min-length message without remaining count', () {
      expect(FormValidators.validatePassword('123', isRo: true), 'Minim 6 caractere');
      expect(FormValidators.validatePassword('123', isRo: false), 'At least 6 characters');
      expect(FormValidators.validatePassword('123456', isRo: true), isNull);
    });

    test('validateCampInviteCode enforces 3-32 safe ASCII chars (no spaces, slashes, or accents)', () {
      expect(FormValidators.validateCampInviteCode('pdf2027', isRo: true), isNull);
      expect(FormValidators.validateCampInviteCode('Poiana_Camp-2027', isRo: false), isNull);
      expect(FormValidators.normalizeCampInviteCode('  Poiana-2027 '), 'poiana-2027');
      expect(FormValidators.validateCampInviteCode('', isRo: true), isNotNull);
      expect(FormValidators.validateCampInviteCode('ab', isRo: true), isNotNull);
      expect(FormValidators.validateCampInviteCode('a' * 33, isRo: true), isNotNull);
      expect(FormValidators.validateCampInviteCode('test cu spatii', isRo: true), isNotNull);
      expect(FormValidators.validateCampInviteCode('camp/2027', isRo: true), isNotNull);
      expect(FormValidators.validateCampInviteCode('tabără2027', isRo: true), isNotNull);
    });
  });
}
