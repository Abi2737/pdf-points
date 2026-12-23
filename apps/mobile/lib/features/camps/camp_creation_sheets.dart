import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

import '../../core/constants/poiana_constants.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/alpine_dropdown_field.dart';
import '../../core/ui/app_modal.dart';
import '../../core/validation/form_validators.dart';
import '../../domain/logic/camp_logic.dart';
import '../../domain/logic/excel_camp_parser.dart';
import '../../domain/models/camp_models.dart';
import 'camp_date_range_section.dart';

String _slugify(String input) {
  const rep = {
    'ă': 'a',
    'â': 'a',
    'î': 'i',
    'ș': 's',
    'ş': 's',
    'ț': 't',
    'ţ': 't',
  };
  var out = input.toLowerCase();
  rep.forEach((k, v) => out = out.replaceAll(k, v));
  out = out.replaceAll(RegExp(r'[^a-z0-9]+'), '-');
  out = out.replaceAll(RegExp(r'^-+|-+$'), '');
  return out.isEmpty ? 'tabara' : out;
}

String campTypeDisplayLabel(CampType type, bool isRo) {
  switch (type) {
    case CampType.adultSki:
      return isRo ? 'Schi Adulți' : 'Adult Ski';
    case CampType.adultSnowboard:
      return 'Snowboard';
    case CampType.adultMixed:
      return isRo ? 'Schi & Snowboard' : 'Ski & Snowboard';
    case CampType.adolescents:
      return isRo ? 'Adolescenți' : 'Adolescents';
    case CampType.kids:
      return isRo ? 'Tabără Copii (A + C)' : 'Kids Camp (A + C)';
    case CampType.skiTouring:
      return isRo ? 'Ski de Tură (Multi-locație)' : 'Ski Touring (Multi-resort)';
  }
}

/// Reusable multi-file `.xlsx` camp importer dialog (accessible to Admin & Camp Managers).
Future<void> showImportExcelCampsDialog(
  BuildContext context,
  WidgetRef ref, {
  required AppUser creator,
}) async {
  final s = ref.read(stringsProvider);
  bool shiftTo2027 = true;
  bool emptyCamp = true;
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
            title: Text(
              s.isRo
                  ? 'Importă tabere din Excel (.xlsx)'
                  : 'Import Camps from Excel (.xlsx)',
            ),
            content: SizedBox(
              width: 440,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      s.isRo
                          ? 'Fișierele sunt procesate local și salvate direct în Firestore, cu tine pus automat ca responsabil de tabără și cod de invitație cu expirare.'
                          : 'Files are parsed locally and saved directly to Firestore with you automatically set as Camp Manager and an expiring invite code.',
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
                        s.isRo
                            ? 'Mută automat datele pe 2027'
                            : 'Automatically shift dates to 2027',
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
                        s.isRo
                            ? 'Tabără goală (participanți, avansuri, cartele — fără punctele vechi)'
                            : 'Empty camp (students, deposits, cards — skip old points)',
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
                            ? (s.isRo
                                ? 'Alege fișiere .xlsx (poți selecta mai multe)'
                                : 'Choose .xlsx files (multi-select)')
                            : (s.isRo
                                ? 'Schimbă fișierele (${rawFiles.length} selectate)'
                                : 'Change files (${rawFiles.length} selected)'),
                      ),
                    ),
                    if (parsedCamps.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      ...parsedCamps.map((pc) {
                        final expDate =
                            pc.inviteExpiresAt.toIso8601String().substring(0, 10);
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.sprucePrimary.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppTheme.sprucePrimary.withValues(alpha: 0.25),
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
                                s.isRo
                                    ? '${pc.studentCount} elevi · ${pc.cards.length} cartele · ${pc.liftEvents.length} urcări'
                                    : '${pc.studentCount} students · ${pc.cards.length} cards · ${pc.liftEvents.length} lifts',
                                style: const TextStyle(fontSize: 12),
                              ),
                              Text(
                                s.isRo
                                    ? 'Cod: ${pc.camp.joinCode} (expiră $expDate)'
                                    : 'Code: ${pc.camp.joinCode} (expires $expDate)',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.sprucePrimary,
                                ),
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
                child: Text(s.cancel),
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
                                  s.isRo
                                      ? 'Am importat ${parsedCamps.length} tabere în Firestore ✓'
                                      : 'Imported ${parsedCamps.length} camps into Firestore ✓',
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
                label: Text(
                  s.isRo
                      ? 'Importă (${parsedCamps.length})'
                      : 'Import (${parsedCamps.length})',
                ),
              ),
            ],
          );
        },
      );
    },
  );
}

/// Reusable WoltModalSheet to manually create a new camp (Admin & Camp Managers).
Future<void> showCreateCampManuallySheet(
  BuildContext context,
  WidgetRef ref, {
  required AppUser creator,
}) async {
  final s = ref.read(stringsProvider);
  final nameCtrl = TextEditingController();
  final codeCtrl = TextEditingController();

  CampType campType = CampType.adultSki;
  final defaultRange = CampLogic.defaultNewCampDateRange();
  DateTime startDate = defaultRange.startDate;
  DateTime endDate = defaultRange.endDate;
  bool codeTouched = false;
  final savingNotifier = ValueNotifier<bool>(false);
  final tickNotifier = ValueNotifier<int>(0);

  await WoltModalSheet.show<void>(
    context: context,
    useRootNavigator: true,
    modalTypeBuilder: appModalTypeBuilder,
    onModalDismissedWithBarrierTap: () {
      Navigator.of(context, rootNavigator: true).pop();
    },
    pageListBuilder: (modalContext) => [
      WoltModalSheetPage(
        isTopBarLayerAlwaysVisible: true,
        topBarTitle: Text(
          s.isRo ? 'Creează tabără nouă' : 'Create New Camp',
          style: Theme.of(modalContext).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        trailingNavBarWidget: IconButton(
          padding: const EdgeInsets.all(14),
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(modalContext).pop(),
        ),
        stickyActionBar: ListenableBuilder(
          listenable: Listenable.merge([savingNotifier, tickNotifier]),
          builder: (_, __) {
            final saving = savingNotifier.value;
            final canCreate = !saving &&
                nameCtrl.text.trim().isNotEmpty &&
                codeCtrl.text.trim().isNotEmpty &&
                !startDate.isAfter(endDate);
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: FilledButton.icon(
                key: const Key('confirm_create_manual_camp_btn'),
                onPressed: !canCreate
                    ? null
                    : () async {
                        savingNotifier.value = true;
                        try {
                          final name = nameCtrl.text.trim();
                          final slug = _slugify(name);
                          final code = _slugify(codeCtrl.text.trim());
                          final skiDays = CampLogic.buildSkiDaysFromRange(
                            startDate,
                            endDate,
                          );
                          final inviteExpiry = CampLogic.defaultInviteExpiry(
                            skiDays,
                          );
                          final campId =
                              'camp-$slug-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}';

                          final camp = Camp(
                            id: campId,
                            name: name,
                            campCode: slug,
                            joinCode: code,
                            campType: campType,
                            pricingCategory: campType == CampType.kids
                                ? PricingCategory.child
                                : PricingCategory.adult,
                            locationMode: campType == CampType.skiTouring
                                ? 'multi_location'
                                : 'poiana_brasov',
                            skiDays: skiDays,
                            lifts: kPoianaDefaultLifts,
                            pricing: const CampPricingConfig(),
                            instructorIds: [creator.uid],
                            managerIds: [creator.uid],
                          );

                          final created = await ref
                              .read(campRepositoryProvider)
                              .createManualCamp(
                                camp: camp,
                                inviteExpiresAt: inviteExpiry,
                                creator: creator,
                              );
                          if (modalContext.mounted) {
                            Navigator.of(modalContext).pop();
                          }
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                behavior: SnackBarBehavior.floating,
                                content: Text(
                                  s.isRo
                                      ? 'Tabără creată ✓ Cod: ${created.joinCode}'
                                      : 'Camp created ✓ Code: ${created.joinCode}',
                                ),
                              ),
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                behavior: SnackBarBehavior.floating,
                                content: Text('$e'),
                              ),
                            );
                          }
                        } finally {
                          savingNotifier.value = false;
                        }
                      },
                icon: saving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.check_rounded),
                label: Text(s.isRo ? 'Creează tabăra' : 'Create Camp'),
              ),
            );
          },
        ),
        child: ModalDisposeScope(
          onDispose: () {
            nameCtrl.dispose();
            codeCtrl.dispose();
            savingNotifier.dispose();
            tickNotifier.dispose();
          },
          child: ValueListenableBuilder<int>(
            valueListenable: tickNotifier,
            builder: (ctx, _, __) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      key: const Key('create_camp_name_input'),
                      controller: nameCtrl,
                      autofocus: true,
                      textCapitalization: TextCapitalization.sentences,
                      inputFormatters: const [
                        CapitalizeFirstLetterInputFormatter(),
                      ],
                      onChanged: (v) {
                        if (!codeTouched) {
                          codeCtrl.text = _slugify(v);
                        }
                        tickNotifier.value++;
                      },
                      decoration: InputDecoration(
                        labelText: s.isRo
                            ? 'Nume tabără (ex. Ski de Tură - 2027)'
                            : 'Camp name (e.g. Ski Touring - 2027)',
                      ),
                    ),
                    const SizedBox(height: 12),
                    AlpineDropdownField<CampType>(
                      key: const Key('create_camp_type_dropdown'),
                      value: campType,
                      labelText: s.isRo ? 'Tip tabără' : 'Camp type',
                      items: buildCampTypeDropdownItems(
                        isRo: s.isRo,
                        labelBuilder: campTypeDisplayLabel,
                      ),
                      onChanged: (v) {
                        campType = v;
                        tickNotifier.value++;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const Key('create_camp_code_input'),
                      controller: codeCtrl,
                      onChanged: (_) {
                        codeTouched = true;
                        tickNotifier.value++;
                      },
                      decoration: InputDecoration(
                        labelText: s.isRo
                            ? 'Cod invitație instructori'
                            : 'Instructor invite code',
                        prefixIcon: const Icon(Icons.key_rounded),
                        suffixIcon: codeCtrl.text.isNotEmpty
                            ? IconButton(
                                key: const Key('clear_create_camp_code_btn'),
                                tooltip: s.isRo ? 'Șterge' : 'Clear',
                                icon: Icon(
                                  Icons.cancel_rounded,
                                  size: 19,
                                  color: AppTheme.mutedText(ctx),
                                ),
                                onPressed: () {
                                  codeCtrl.clear();
                                  codeTouched = true;
                                  tickNotifier.value++;
                                },
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: 14),
                    CampDateRangeSection(
                      startDate: startDate,
                      endDate: endDate,
                      lang: s.lang,
                      onChanged: (nextStart, nextEnd) {
                        startDate = nextStart;
                        endDate = nextEnd;
                        tickNotifier.value++;
                      },
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    ],
  );
}
