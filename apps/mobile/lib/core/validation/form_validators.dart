import 'dart:convert';
import 'dart:ui';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';

/// Automatically capitalizes the first letter of each word (and hyphenated segment).
/// Retained for opt-in fields where title-case formatting is explicitly desired.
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
      return newValue;
    }
    return newValue;
  }
}

/// Pure, reusable form validators and normalizers for instructor accounts & profiles.
/// All localized validation messages come directly from Flutter `gen-l10n` (`.arb`).
class FormValidators {
  FormValidators._();

  static final RegExp _allowedNameChars = RegExp(
    r"^[\p{L}\s\-']+$",
    unicode: true,
  );
  static final RegExp _emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');
  static final RegExp _allowedPhoneChars = RegExp(r'^\+?[\d\s\-().]+$');

  static AppLocalizations _l10n(bool isRo) =>
      lookupAppLocalizations(Locale(isRo ? 'ro' : 'en'));

  /// Trims and collapses repeated whitespace without altering letter casing.
  static String normalizeName(String raw) =>
      raw.trim().replaceAll(RegExp(r'\s+'), ' ');

  /// Trims and ensures each word / hyphenated part starts with an uppercase letter.
  static String capitalizeName(String raw) {
    final trimmed = normalizeName(raw);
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

  /// Converts Romanian & international phone formats into canonical E.164 (`+407xxxxxxxx`)
  /// so `0722 123 456`, `+40 722 123 456`, `0040722123456`, and `0722-123-456` all match!
  static String canonicalizePhone(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';

    final digits = trimmed.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return '';

    if (trimmed.startsWith('00')) {
      return '+${digits.substring(2)}';
    }
    if (trimmed.startsWith('+')) {
      return '+$digits';
    }
    if (digits.length == 10 && digits.startsWith('0')) {
      return '+40${digits.substring(1)}';
    }
    if (digits.length == 9 && digits.startsWith('7')) {
      return '+40$digits';
    }
    if (digits.length == 11 && digits.startsWith('40')) {
      return '+$digits';
    }
    return '+$digits';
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
  /// - no mandatory capitalization requirement (keyboard defaults via TextCapitalization.words)
  static String? validatePersonName(
    String? value, {
    required bool isRo,
    required bool isFirstName,
    AppLocalizations? l10n,
  }) {
    final loc = l10n ?? _l10n(isRo);
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return isFirstName ? loc.valEnterFirstName : loc.valEnterLastName;
    }
    if (trimmed.length < 2) {
      return loc.valMin2Letters;
    }
    if (!_allowedNameChars.hasMatch(trimmed)) {
      return loc.valLettersOnly;
    }
    return null;
  }

  /// Validates Romanian & international phone numbers.
  static String? validatePhone(
    String? value, {
    required bool isRo,
    bool required = true,
    AppLocalizations? l10n,
  }) {
    final loc = l10n ?? _l10n(isRo);
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      if (!required) return null;
      return loc.valPhoneRequired;
    }
    if (!_allowedPhoneChars.hasMatch(trimmed)) {
      return loc.valPhoneInvalid;
    }
    final openParens = '('.allMatches(trimmed).length;
    final closeParens = ')'.allMatches(trimmed).length;
    if (openParens != closeParens) {
      return loc.valPhoneInvalid;
    }
    final digits = trimmed.replaceAll(RegExp(r'\D'), '');
    if (trimmed.startsWith('+40') || trimmed.startsWith('0040')) {
      final expectedDigits = trimmed.startsWith('0040') ? 13 : 11;
      if (digits.length != expectedDigits) {
        return loc.valPhoneInvalidRo40;
      }
      return null;
    }
    if (digits.startsWith('07') && !trimmed.startsWith('+')) {
      if (digits.length != 10) {
        return loc.valPhoneInvalidRo10;
      }
      return null;
    }
    if (digits.length < 8) {
      return loc.valPhoneTooShort;
    }
    if (digits.length > 15) {
      return loc.valPhoneTooLong;
    }
    return null;
  }

  /// Validates email address with proper domain & TLD check.
  static String? validateEmail(
    String? value, {
    required bool isRo,
    AppLocalizations? l10n,
  }) {
    final loc = l10n ?? _l10n(isRo);
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return loc.valEmailRequired;
    }
    if (!_emailRegex.hasMatch(trimmed)) {
      return loc.valEmailInvalid;
    }
    return null;
  }

  /// Validates the unified Login field accepting either an Email address or a Phone number.
  static String? validateLoginIdentifier(
    String? value, {
    required bool isRo,
    AppLocalizations? l10n,
  }) {
    final loc = l10n ?? _l10n(isRo);
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return loc.valLoginIdRequired;
    }
    if (looksLikePhone(trimmed)) {
      return validatePhone(trimmed, isRo: isRo, required: true, l10n: loc);
    }
    return validateEmail(trimmed, isRo: isRo, l10n: loc);
  }

  /// Validates minimum password length.
  static String? validatePassword(
    String? value, {
    required bool isRo,
    AppLocalizations? l10n,
  }) {
    final loc = l10n ?? _l10n(isRo);
    final text = value ?? '';
    if (text.isEmpty) {
      return loc.valPasswordRequired;
    }
    if (text.length < 6) {
      return loc.valPasswordMin6;
    }
    return null;
  }

  static final RegExp _campInviteCodeRegex = RegExp(r'^[a-z0-9_-]+$');

  /// Normalizes a camp invite code (trimmed lowercase).
  static String normalizeCampInviteCode(String raw) => raw.trim().toLowerCase();

  /// Validates a camp invite code used as a Firestore `campInvites/{code}` doc ID:
  /// 3–32 chars, strictly ASCII letters (`a-z`), digits (`0-9`), `-`, or `_`
  /// (no spaces, diacritics, or `/`).
  static String? validateCampInviteCode(
    String? value, {
    required bool isRo,
    AppLocalizations? l10n,
  }) {
    final loc = l10n ?? _l10n(isRo);
    final normalized = normalizeCampInviteCode(value ?? '');
    if (normalized.isEmpty) {
      return loc.inviteCodeErrEmpty;
    }
    if (normalized.length < 3 || normalized.length > 32) {
      return loc.inviteCodeErrLength;
    }
    if (!_campInviteCodeRegex.hasMatch(normalized)) {
      return loc.inviteCodeErrChars;
    }
    return null;
  }
}
