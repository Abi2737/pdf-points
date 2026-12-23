import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/logic/camp_logic.dart';
import '../../../domain/logic/excel_camp_parser.dart';
import '../../../domain/models/camp_models.dart';

/// Reusable multi-file `.xlsx` camp importer dialog (accessible to Admin & Camp Managers).
Future<void> showImportExcelCampsDialog(
  BuildContext context,
  WidgetRef ref, {
  required AppUser creator,
}) async {
  final l10n = ref.read(l10nProvider);
  bool shiftTo2027 = true;
  bool emptyCamp = true;
  bool showPreviewCodes = false;
  bool importing = false;
  final rawFiles = <({String name, List<int> bytes})>[];
  List<ParsedExcelCamp> parsedCamps = const [];
  List<String> parseErrors = const [];

  void reparse() {
    final nextCamps = <ParsedExcelCamp>[];
    final nextErrors = <String>[];
    for (final f in rawFiles) {
      try {
        nextCamps.add(ExcelCampParser.parse(
          bytes: f.bytes is Uint8List
              ? f.bytes as Uint8List
              : Uint8List.fromList(f.bytes),
          fileName: f.name,
          targetYear: shiftTo2027 ? 2027 : null,
          importExistingPoints: !emptyCamp,
        ));
      } catch (e) {
        nextErrors.add('${f.name}: $e');
      }
    }
    parsedCamps = nextCamps;
    parseErrors = nextErrors;
  }

  await showDialog<void>(
    context: context,
    barrierDismissible: !importing,
    builder: (dCtx) {
      return StatefulBuilder(
        builder: (dCtx, setDialogState) {
          return AlertDialog(
            title: Text(l10n.importExcelTitle),
            content: SizedBox(
              width: 440,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.importExcelDescription,
                      style: Theme.of(dCtx).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 10),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      controlAffinity: ListTileControlAffinity.leading,
                      value: shiftTo2027,
                      onChanged: importing
                          ? null
                          : (v) {
                              setDialogState(() {
                                shiftTo2027 = v ?? true;
                                reparse();
                              });
                            },
                      title: Text(
                        l10n.importExcelShift2027,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      controlAffinity: ListTileControlAffinity.leading,
                      value: emptyCamp,
                      onChanged: importing
                          ? null
                          : (v) {
                              setDialogState(() {
                                emptyCamp = v ?? true;
                                reparse();
                              });
                            },
                      title: Text(
                        l10n.importExcelEmptyCamp,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      key: const Key('pick_excel_files_btn'),
                      onPressed: importing
                          ? null
                          : () async {
                              final result = await FilePicker.pickFiles(
                                allowMultiple: true,
                                type: FileType.custom,
                                allowedExtensions: const ['xlsx'],
                                withData: true,
                              );
                              if (result == null) return;
                              setDialogState(() {
                                rawFiles.clear();
                                for (final file in result.files) {
                                  if (file.bytes != null) {
                                    rawFiles.add((
                                      name: file.name,
                                      bytes: file.bytes!,
                                    ));
                                  }
                                }
                                reparse();
                              });
                            },
                      icon: const Icon(Icons.upload_file_rounded),
                      label: Text(
                        rawFiles.isEmpty
                            ? l10n.importExcelChooseFiles
                            : l10n.importExcelChangeFiles(rawFiles.length),
                      ),
                    ),
                    if (parsedCamps.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      ...parsedCamps.map((pc) {
                        final expDate =
                            CampLogic.formatDateDots(pc.inviteExpiresAt);
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color:
                                AppTheme.sprucePrimary.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppTheme.sprucePrimary
                                  .withValues(alpha: 0.25),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                pc.camp.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13.5,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                l10n.importExcelSummaryCounts(
                                  pc.studentCount,
                                  pc.cards.length,
                                  pc.liftEvents.length,
                                ),
                                style: const TextStyle(fontSize: 12),
                              ),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      l10n.importExcelCodeExpires(
                                        showPreviewCodes
                                            ? pc.camp.joinCode
                                            : '••••••••',
                                        expDate,
                                      ),
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.sprucePrimary,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    key: const Key(
                                      'toggle_import_excel_codes_visibility',
                                    ),
                                    visualDensity: VisualDensity.compact,
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(
                                      minWidth: 28,
                                      minHeight: 28,
                                    ),
                                    tooltip: showPreviewCodes
                                        ? l10n.hideCodeTooltip
                                        : l10n.showCodeTooltip,
                                    icon: Icon(
                                      showPreviewCodes
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined,
                                      size: 16,
                                      color: AppTheme.sprucePrimary,
                                    ),
                                    onPressed: () {
                                      setDialogState(() {
                                        showPreviewCodes = !showPreviewCodes;
                                      });
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                    if (parseErrors.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      ...parseErrors.map(
                        (err) => Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            err,
                            style: const TextStyle(
                              color: AppTheme.crimson,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: importing ? null : () => Navigator.of(dCtx).pop(),
                child: Text(l10n.cancel),
              ),
              FilledButton.icon(
                key: const Key('confirm_import_excel_btn'),
                onPressed: (importing || parsedCamps.isEmpty)
                    ? null
                    : () async {
                        setDialogState(() => importing = true);
                        try {
                          final repo = ref.read(campRepositoryProvider);
                          for (final pc in parsedCamps) {
                            await repo.importExcelCamp(
                              parsed: pc,
                              adminUser: creator,
                            );
                          }
                          if (dCtx.mounted) Navigator.of(dCtx).pop();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                behavior: SnackBarBehavior.floating,
                                duration: const Duration(seconds: 5),
                                content: Text(
                                  l10n.importExcelSuccessSnack(
                                    parsedCamps.length,
                                  ),
                                ),
                              ),
                            );
                            context.go('/camps');
                          }
                        } catch (e) {
                          setDialogState(() {
                            importing = false;
                            parseErrors = [...parseErrors, '$e'];
                          });
                        }
                      },
                icon: importing
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.cloud_upload_rounded),
                label: Text(l10n.importCountBtn(parsedCamps.length)),
              ),
            ],
          );
        },
      );
    },
  );
}
