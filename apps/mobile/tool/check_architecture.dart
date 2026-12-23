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

class Violation {
  final String rule;
  final String file;
  final String message;

  const Violation({
    required this.rule,
    required this.file,
    required this.message,
  });

  String get key => '$rule::$file';

  @override
  String toString() => '[$rule] $file — $message';
}

void main(List<String> args) {
  final writeBaseline = args.contains('--write-baseline');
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

    // Rule 3: Domain layer must stay pure Dart (no Flutter UI, dart:ui, Firebase, data, features, or core/l10n)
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
  }

  final baselineFile = File('tool/architecture_baseline.json');

  if (writeBaseline) {
    final keys = violations.map((v) => v.key).toSet().toList()..sort();
    baselineFile.writeAsStringSync(
      '${const JsonEncoder.withIndent('  ').convert(keys)}\n',
    );
    stdout.writeln(
      'Wrote ${keys.length} temporary baseline entries to ${baselineFile.path}.',
    );
    exit(0);
  }

  final baselineKeys = <String>{};
  if (baselineFile.existsSync()) {
    final decoded = jsonDecode(baselineFile.readAsStringSync());
    if (decoded is List) {
      baselineKeys.addAll(decoded.whereType<String>());
    }
  }

  final activeKeys = violations.map((v) => v.key).toSet();
  final newViolations =
      violations.where((v) => !baselineKeys.contains(v.key)).toList();
  final staleBaseline =
      baselineKeys.where((k) => !activeKeys.contains(k)).toList()..sort();

  if (newViolations.isEmpty && staleBaseline.isEmpty) {
    final suffix = baselineKeys.isEmpty
        ? '0 violations, 0 baseline exceptions.'
        : '0 new violations (${baselineKeys.length} tracked in temporary refactoring baseline).';
    stdout.writeln('Architecture check PASSED — $suffix');
    exit(0);
  }

  if (newViolations.isNotEmpty) {
    stderr.writeln(
      'Architecture check FAILED — ${newViolations.length} violation(s):',
    );
    for (final v in newViolations) {
      stderr.writeln('  ✗ $v');
    }
  }

  if (staleBaseline.isNotEmpty) {
    stderr.writeln(
      'Stale baseline entries detected (${staleBaseline.length}) — remove fixed items from tool/architecture_baseline.json:',
    );
    for (final k in staleBaseline) {
      stderr.writeln('  • $k');
    }
  }

  exit(1);
}
