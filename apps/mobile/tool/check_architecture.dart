import 'dart:convert';
import 'dart:io';

/// Automated architecture & modularity verifier for `apps/mobile`.
///
/// Run from `apps/mobile`:
///   dart run tool/check_architecture.dart
///
/// Exits with code 0 when all rules pass, or code 1 with actionable diagnostics.
const int kMaxLinesPerFile = 400;

final RegExp _generatedFilePattern = RegExp(
  r'(^lib/l10n/generated/|(\.freezed\.dart|\.g\.dart|lib/firebase_options\.dart)$)',
);

final RegExp _firebaseImportPattern = RegExp(
  r'''import\s+['"](package:firebase_|package:cloud_firestore|.*\/data\/)''',
);

final RegExp _domainForbiddenImportPattern = RegExp(
  r'''import\s+['"](package:flutter/|dart:ui|package:firebase_|package:cloud_firestore|.*\/data\/|.*\/features\/|.*\/core\/l10n\/)''',
);

final RegExp _legacyStringsPattern = RegExp(
  r'\b(stringsProvider|AppStrings)\b|app_strings\.dart',
);

final RegExp _hardcodedLangBranchPattern = RegExp(
  r'\b(isRo|AppLang\.ro|AppLang\.en)\b',
);

final RegExp _scaffoldMessengerPattern = RegExp(r'\bScaffoldMessenger\.of\(');

class Violation {
  final String rule;
  final String file;
  final String message;

  const Violation({
    required this.rule,
    required this.file,
    required this.message,
  });

  @override
  String toString() => '[$rule] $file — $message';
}

void main() {
  final libDir = Directory('lib');
  if (!libDir.existsSync()) {
    stderr.writeln(
      'Error: run this script from apps/mobile (lib/ directory not found).',
    );
    exit(2);
  }

  final violations = <Violation>[];
  final dartFiles = libDir
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));

  for (final file in dartFiles) {
    final rel = file.path.replaceAll('\\', '/');
    if (_generatedFilePattern.hasMatch(rel)) continue;

    final lines = file.readAsLinesSync();
    final content = lines.join('\n');

    // Rule 1: Maximum file length (400 lines)
    if (lines.length > kMaxLinesPerFile) {
      violations.add(
        Violation(
          rule: 'max-file-lines',
          file: rel,
          message:
              '${lines.length} lines (max $kMaxLinesPerFile). Split into cohesive widgets, sheets, or services.',
        ),
      );
    }

    // Rule 2: Features must never import data/ or Firebase packages directly
    if (rel.startsWith('lib/features/')) {
      for (int i = 0; i < lines.length; i++) {
        if (_firebaseImportPattern.hasMatch(lines[i])) {
          violations.add(
            Violation(
              rule: 'feature-layer-boundary',
              file: rel,
              message:
                  'Line ${i + 1}: feature imports data/Firebase directly (${lines[i].trim()}). Use domain repositories via Riverpod providers.',
            ),
          );
          break;
        }
      }
    }

    // Rule 3: Domain layer must stay pure Dart
    if (rel.startsWith('lib/domain/')) {
      for (int i = 0; i < lines.length; i++) {
        if (_domainForbiddenImportPattern.hasMatch(lines[i])) {
          violations.add(
            Violation(
              rule: 'domain-purity',
              file: rel,
              message:
                  'Line ${i + 1}: domain imports forbidden dependency (${lines[i].trim()}). Keep domain pure Dart.',
            ),
          );
          break;
        }
      }
    }

    // Rule 4: Unified l10n — no legacy AppStrings/stringsProvider
    if (_legacyStringsPattern.hasMatch(content)) {
      violations.add(
        Violation(
          rule: 'unified-l10n',
          file: rel,
          message:
              'Uses deprecated AppStrings / stringsProvider. Use l10nProvider (AppLocalizations + ARB files) instead.',
        ),
      );
    }

    // Rule 5: No hardcoded RO/EN branches in features/ or core/validation/
    if (rel.startsWith('lib/features/') ||
        rel.startsWith('lib/core/validation/')) {
      if (_hardcodedLangBranchPattern.hasMatch(content)) {
        violations.add(
          Violation(
            rule: 'no-hardcoded-l10n-branches',
            file: rel,
            message:
                'Contains hardcoded isRo / AppLang branch. Move strings to app_ro.arb & app_en.arb and read via l10nProvider.',
          ),
        );
      }
    }

    // Rule 6: Unified floating SnackBar (flutter_core_ui AppSnackBar)
    if (_scaffoldMessengerPattern.hasMatch(content)) {
      violations.add(
        Violation(
          rule: 'unified-snackbar',
          file: rel,
          message:
              'Uses ScaffoldMessenger.of(...). Use AppSnackBar.instance from flutter_core_ui instead.',
        ),
      );
    }
  }

  // Rule 7: No duplicate Groovy + Kotlin DSL Gradle build scripts
  for (final pair in const [
    ('android/build.gradle', 'android/build.gradle.kts'),
    ('android/app/build.gradle', 'android/app/build.gradle.kts'),
    ('android/settings.gradle', 'android/settings.gradle.kts'),
  ]) {
    if (File(pair.$1).existsSync() && File(pair.$2).existsSync()) {
      violations.add(
        Violation(
          rule: 'no-duplicate-gradle-scripts',
          file: pair.$1,
          message:
              'Both ${pair.$1} and ${pair.$2} exist. Remove the legacy Groovy file so Gradle uses Kotlin DSL.',
        ),
      );
    }
  }

  // Rule 8: Android biometrics require FlutterFragmentActivity + USE_BIOMETRIC
  final pubspecFile = File('pubspec.yaml');
  if (pubspecFile.existsSync() &&
      pubspecFile.readAsStringSync().contains('local_auth:')) {
    final androidSrcDir = Directory('android/app/src/main');
    if (androidSrcDir.existsSync()) {
      final mainActivities = androidSrcDir
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('MainActivity.kt'))
          .toList();
      for (final act in mainActivities) {
        final actSrc = act.readAsStringSync();
        if (!actSrc.contains('FlutterFragmentActivity')) {
          violations.add(
            Violation(
              rule: 'android-biometrics-fragment-activity',
              file: act.path.replaceAll('\\', '/'),
              message:
                  'local_auth requires MainActivity to extend FlutterFragmentActivity (not FlutterActivity).',
            ),
          );
        }
      }
      final manifest = File('android/app/src/main/AndroidManifest.xml');
      if (manifest.existsSync() &&
          !manifest.readAsStringSync().contains('USE_BIOMETRIC')) {
        violations.add(
          Violation(
            rule: 'android-biometrics-permission',
            file: 'android/app/src/main/AndroidManifest.xml',
            message:
                'local_auth requires android.permission.USE_BIOMETRIC in AndroidManifest.xml.',
          ),
        );
      }
    }
  }

  // Rule 9: ARB localization parity between app_ro.arb and app_en.arb
  _checkArbParity(violations);

  if (violations.isEmpty) {
    stdout.writeln(
      'Architecture check PASSED — 0 violations across ${dartFiles.length} Dart files.',
    );
    exit(0);
  }

  stderr.writeln(
    'Architecture check FAILED — ${violations.length} violation(s):',
  );
  for (final v in violations) {
    stderr.writeln('  ✗ $v');
  }
  exit(1);
}

final RegExp _icuOuterPlaceholder = RegExp(r'\{([a-zA-Z0-9_]+)(?:,|\})');
const Set<String> _icuKeywordTokens = {'other', 'zero', 'one', 'two', 'few', 'many'};

Set<String> _extractArbPlaceholders(String value) {
  final found = <String>{};
  for (final m in _icuOuterPlaceholder.allMatches(value)) {
    final name = m.group(1);
    if (name != null && !_icuKeywordTokens.contains(name)) {
      found.add(name);
    }
  }
  return found;
}

void _checkArbParity(List<Violation> violations) {
  final roFile = File('lib/l10n/app_ro.arb');
  final enFile = File('lib/l10n/app_en.arb');
  if (!roFile.existsSync() || !enFile.existsSync()) return;

  final Map<String, dynamic> roMap;
  final Map<String, dynamic> enMap;
  try {
    roMap = jsonDecode(roFile.readAsStringSync()) as Map<String, dynamic>;
    enMap = jsonDecode(enFile.readAsStringSync()) as Map<String, dynamic>;
  } catch (e) {
    violations.add(
      Violation(
        rule: 'arb-l10n-parity',
        file: 'lib/l10n/',
        message: 'Failed to parse ARB JSON: $e',
      ),
    );
    return;
  }

  final roKeys = roMap.keys.where((k) => !k.startsWith('@')).toSet();
  final enKeys = enMap.keys.where((k) => !k.startsWith('@')).toSet();

  for (final missingInEn in roKeys.difference(enKeys).toList()..sort()) {
    violations.add(
      Violation(
        rule: 'arb-l10n-parity',
        file: 'lib/l10n/app_en.arb',
        message: 'Missing key "$missingInEn" (present in app_ro.arb).',
      ),
    );
  }
  for (final missingInRo in enKeys.difference(roKeys).toList()..sort()) {
    violations.add(
      Violation(
        rule: 'arb-l10n-parity',
        file: 'lib/l10n/app_ro.arb',
        message: 'Missing key "$missingInRo" (present in app_en.arb).',
      ),
    );
  }

  for (final key in roKeys.intersection(enKeys).toList()..sort()) {
    final roVal = roMap[key];
    final enVal = enMap[key];
    if (roVal is! String || roVal.trim().isEmpty) {
      violations.add(
        Violation(
          rule: 'arb-l10n-parity',
          file: 'lib/l10n/app_ro.arb',
          message: 'Key "$key" has an empty or non-string value.',
        ),
      );
      continue;
    }
    if (enVal is! String || enVal.trim().isEmpty) {
      violations.add(
        Violation(
          rule: 'arb-l10n-parity',
          file: 'lib/l10n/app_en.arb',
          message: 'Key "$key" has an empty or non-string value.',
        ),
      );
      continue;
    }
    final roPh = _extractArbPlaceholders(roVal);
    final enPh = _extractArbPlaceholders(enVal);
    if (roPh.length != enPh.length || !roPh.containsAll(enPh)) {
      violations.add(
        Violation(
          rule: 'arb-l10n-parity',
          file: 'lib/l10n/app_ro.arb',
          message:
              'Placeholder mismatch for "$key": RO=$roPh vs EN=$enPh.',
        ),
      );
    }
  }
}
