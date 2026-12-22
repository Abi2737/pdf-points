import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';

/// Automatically capitalizes the first letter of each word (and hyphenated segment)
/// as the user types — essential on Flutter Web PWA where browser keyboards often
/// ignore `TextCapitalization.words`.
class CapitalizeWordsInputFormatter extends TextInputFormatter {
  const CapitalizeWordsInputFormatter();

  static final RegExp _letterRegex = RegExp(r'\p{L}', unicode: true);

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    if (text.isEmpty) return newValue;

    final buffer = StringBuffer();
    var capitalizeNext = true;
    for (var i = 0; i < text.length; i++) {
      final ch = text[i];
      if (capitalizeNext && _letterRegex.hasMatch(ch)) {
        buffer.write(ch.toUpperCase());
        capitalizeNext = false;
      } else {
        buffer.write(ch);
        if (ch == ' ' || ch == '-' || ch == "'") {
          capitalizeNext = true;
        } else {
          capitalizeNext = false;
        }
      }
    }

    final formatted = buffer.toString();
    if (formatted == text) return newValue;

    return TextEditingValue(
      text: formatted,
      selection: newValue.selection,
      composing: newValue.composing,
    );
  }
}

/// Automatically capitalizes the first letter of the input (e.g. camp names
/// like "Ski de Tură - 2027") while leaving subsequent words untouched so
/// prepositions ("de", "cu") stay lowercase.
class CapitalizeFirstLetterInputFormatter extends TextInputFormatter {
  const CapitalizeFirstLetterInputFormatter();

  static final RegExp _letterRegex = RegExp(r'\p{L}', unicode: true);

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    if (text.isEmpty) return newValue;

    for (var i = 0; i < text.length; i++) {
      final ch = text[i];
      if (ch == ' ') continue;
      if (_letterRegex.hasMatch(ch)) {
        final upper = ch.toUpperCase();
        if (upper == ch) return newValue;
        final formatted =
            '${text.substring(0, i)}$upper${text.substring(i + 1)}';
        return TextEditingValue(
          text: formatted,
          selection: newValue.selection,
          composing: newValue.composing,
        );
      }
      // First non-space character is not a letter (e.g. digit) -> leave as-is
      return newValue;
    }
    return newValue;
  }
}

/// Pure, reusable form validators and normalizers for instructor accounts & profiles.
class FormValidators {
  FormValidators._();

  static final RegExp _allowedNameChars = RegExp(
    r"^[\p{L}\s\-']+$",
    unicode: true,
  );
  static final RegExp _startsWithUpper = RegExp(r'^\p{Lu}', unicode: true);
  static final RegExp _emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');
  static final RegExp _allowedPhoneChars = RegExp(r'^\+?[\d\s\-().]+$');

  /// Trims and ensures each word / hyphenated part starts with an uppercase letter.
  static String capitalizeName(String raw) {
    final trimmed = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (trimmed.isEmpty) return '';
    final buffer = StringBuffer();
    var capitalizeNext = true;
    for (var i = 0; i < trimmed.length; i++) {
      final ch = trimmed[i];
      if (capitalizeNext && RegExp(r'\p{L}', unicode: true).hasMatch(ch)) {
        buffer.write(ch.toUpperCase());
        capitalizeNext = false;
      } else {
        buffer.write(ch);
        capitalizeNext = (ch == ' ' || ch == '-' || ch == "'");
      }
    }
    return buffer.toString();
  }

  /// Normalizes a phone number string for clean display/storage.
  static String normalizePhone(String raw) {
    return raw.trim().replaceAll(RegExp(r'\s+'), ' ');
  }

  /// Converts a phone number into a canonical E.164-like key so Romanian and
  /// international variants (`0722 123 456`, `+40 722-123-456`, `0040722123456`)
  /// all resolve to the exact same identifier (`+40722123456`).
  static String canonicalizePhone(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    final hasPlus = trimmed.startsWith('+');
    var digits = trimmed.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return '';

    if (hasPlus) {
      return '+$digits';
    }
    if (digits.startsWith('00') && digits.length > 4) {
      return '+${digits.substring(2)}';
    }
    // Romanian mobile: 07xxxxxxxx -> +407xxxxxxxx
    if (digits.startsWith('07') && digits.length == 10) {
      return '+4$digits';
    }
    // Romanian mobile without leading +: 407xxxxxxxx -> +407xxxxxxxx
    if (digits.startsWith('407') && digits.length == 11) {
      return '+$digits';
    }
    return digits;
  }

  /// Returns a SHA-256 hex digest of [canonicalizePhone(raw)] for privacy-preserving
  /// `phoneLookup/{hash}` Firestore keys (prevents raw phone enumeration).
  static String hashCanonicalPhone(String raw) {
    final canonical = canonicalizePhone(raw);
    if (canonical.isEmpty) return '';
    return sha256.convert(utf8.encode(canonical)).toString();
  }

  /// Heuristic for login identifier field: returns true when input looks like a phone number
  /// (starts with `+` or a digit and contains no `@`).
  static bool looksLikePhone(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty || trimmed.contains('@')) return false;
    return RegExp(r'^[\+\d]').hasMatch(trimmed);
  }

  /// Validates First Name / Last Name:
  /// - required, min 2 letters
  /// - letters, spaces, hyphens, apostrophes only (no digits like "Test1")
  /// - every word / hyphenated part must start with an uppercase letter
  static String? validatePersonName(
    String? value, {
    required bool isRo,
    required bool isFirstName,
  }) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      if (isFirstName) {
        return isRo ? 'Introdu prenumele' : 'Enter first name';
      }
      return isRo ? 'Introdu numele' : 'Enter last name';
    }
    if (trimmed.length < 2) {
      return isRo ? 'Minim 2 litere' : 'At least 2 letters';
    }
    if (!_allowedNameChars.hasMatch(trimmed)) {
      return isRo
          ? 'Doar litere, fără cifre'
          : 'Letters only, no digits';
    }
    final segments = trimmed
        .split(RegExp(r"[\s\-']+"))
        .where((s) => s.isNotEmpty);
    for (final seg in segments) {
      if (!_startsWithUpper.hasMatch(seg)) {
        return isRo
            ? 'Trebuie să înceapă cu literă mare'
            : 'Must start with a capital letter';
      }
    }
    return null;
  }

  /// Validates Romanian & international phone numbers.
  static String? validatePhone(
    String? value, {
    required bool isRo,
    bool required = true,
  }) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      if (!required) return null;
      return isRo
          ? 'Numărul de telefon este obligatoriu'
          : 'Phone number is required';
    }
    if (!_allowedPhoneChars.hasMatch(trimmed)) {
      return isRo
          ? 'Format invalid (ex. 0722 123 456)'
          : 'Invalid phone format (e.g. +40 722 123 456)';
    }
    final openParens = '('.allMatches(trimmed).length;
    final closeParens = ')'.allMatches(trimmed).length;
    if (openParens != closeParens) {
      return isRo
          ? 'Format invalid (ex. 0722 123 456)'
          : 'Invalid phone format (e.g. +40 722 123 456)';
    }
    final digits = trimmed.replaceAll(RegExp(r'\D'), '');
    if (trimmed.startsWith('+40') || trimmed.startsWith('0040')) {
      final expectedDigits = trimmed.startsWith('0040') ? 13 : 11;
      if (digits.length != expectedDigits) {
        return isRo
            ? 'Format +40 invalid (9 cifre după +40)'
            : 'Invalid +40 number (9 digits after +40)';
      }
      return null;
    }
    if (digits.startsWith('07') && !trimmed.startsWith('+')) {
      if (digits.length != 10) {
        return isRo
            ? 'Numărul trebuie să aibă 10 cifre (07xx xxx xxx)'
            : 'RO mobile number must have 10 digits';
      }
      return null;
    }
    if (digits.length < 8) {
      return isRo
          ? 'Prea scurt (minim 8 cifre)'
          : 'Too short (min. 8 digits)';
    }
    if (digits.length > 15) {
      return isRo
          ? 'Prea lung (maxim 15 cifre)'
          : 'Too long (max. 15 digits)';
    }
    return null;
  }

  /// Validates email address with proper domain & TLD check.
  static String? validateEmail(String? value, {required bool isRo}) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return isRo ? 'Introdu adresa de email' : 'Enter your email address';
    }
    if (!_emailRegex.hasMatch(trimmed)) {
      return isRo
          ? 'Email invalid (ex. nume@domeniu.ro)'
          : 'Invalid email (e.g. name@domain.com)';
    }
    return null;
  }

  /// Validates the unified Login field accepting either an Email address or a Phone number.
  static String? validateLoginIdentifier(String? value, {required bool isRo}) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return isRo
          ? 'Introdu emailul sau numărul de telefon'
          : 'Enter your email or phone number';
    }
    if (looksLikePhone(trimmed)) {
      return validatePhone(trimmed, isRo: isRo, required: true);
    }
    return validateEmail(trimmed, isRo: isRo);
  }

  /// Validates minimum password length.
  static String? validatePassword(String? value, {required bool isRo}) {
    final text = value ?? '';
    if (text.isEmpty) {
      return isRo ? 'Introdu parola' : 'Enter your password';
    }
    if (text.length < 6) {
      return isRo ? 'Minim 6 caractere' : 'At least 6 characters';
    }
    return null;
  }
}
