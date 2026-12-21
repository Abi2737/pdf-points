import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

import '../../core/constants/poiana_constants.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_modal.dart';
import '../../domain/logic/excel_camp_parser.dart';
import '../../domain/models/camp_models.dart';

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

String _fmtIsoDate(DateTime dt) =>
    '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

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
  final priceAdultCtrl = TextEditingController(text: '6.00');
  final priceChildCtrl = TextEditingController(text: '3.50');

  CampType campType = CampType.adultSki;
  final now = DateTime.now();
  final startDefault = DateTime(now.year, now.month, now.day).add(const Duration(days: 1));
  final skiDays = List.generate(
    4,
    (i) => _fmtIsoDate(startDefault.add(Duration(days: i))),
  );
  DateTime inviteExpiry = DateTime.utc(
    startDefault.year,
    startDefault.month,
    startDefault.day + 4,
    23,
    59,
    59,
  );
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
                skiDays.isNotEmpty;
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
                          final adultPrice = double.tryParse(
                                priceAdultCtrl.text.trim().replaceAll(',', '.'),
                              ) ??
                              6.0;
                          final childPrice = double.tryParse(
                                priceChildCtrl.text.trim().replaceAll(',', '.'),
                              ) ??
                              3.5;

                          final sortedDays = [...skiDays]..sort();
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
                            skiDays: sortedDays,
                            lifts: kPoianaDefaultLifts,
                            pricing: CampPricingConfig(
                              fixedPointPriceAdult: adultPrice,
                              fixedPointPriceChild: childPrice,
                            ),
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
                  DropdownButtonFormField<CampType>(
                    initialValue: campType,
                    decoration: InputDecoration(
                      labelText: s.isRo ? 'Tip tabără' : 'Camp type',
                    ),
                    items: CampType.values
                        .map(
                          (t) => DropdownMenuItem(
                            value: t,
                            child: Text(campTypeDisplayLabel(t, s.isRo)),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        campType = v;
                        tickNotifier.value++;
                      }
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
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Text(
                        s.isRo ? 'Zile de schi' : 'Ski days',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Spacer(),
                      TextButton.icon(
                        onPressed: () async {
                          final initial = skiDays.isNotEmpty
                              ? (DateTime.tryParse(skiDays.last) ?? DateTime.now())
                                  .add(const Duration(days: 1))
                              : DateTime.now();
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: initial,
                            firstDate: DateTime(2024),
                            lastDate: DateTime(2032),
                          );
                          if (picked != null) {
                            final iso = _fmtIsoDate(picked);
                            if (!skiDays.contains(iso)) {
                              skiDays.add(iso);
                              skiDays.sort();
                              final lastDt = DateTime.tryParse(skiDays.last);
                              if (lastDt != null) {
                                inviteExpiry = DateTime.utc(
                                  lastDt.year,
                                  lastDt.month,
                                  lastDt.day + 1,
                                  23,
                                  59,
                                  59,
                                );
                              }
                              tickNotifier.value++;
                            }
                          }
                        },
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: Text(s.isRo ? 'Adaugă zi' : 'Add day'),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: skiDays
                        .map(
                          (d) => InputChip(
                            label: Text(d, style: const TextStyle(fontSize: 12.5)),
                            onDeleted: skiDays.length > 1
                                ? () {
                                    skiDays.remove(d);
                                    tickNotifier.value++;
                                  }
                                : null,
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 8),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.event_available_rounded),
                    title: Text(
                      s.isRo ? 'Expirare cod invitație' : 'Invite code expiration',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(_fmtIsoDate(inviteExpiry.toLocal())),
                    trailing: TextButton(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: inviteExpiry.toLocal(),
                          firstDate: DateTime(2024),
                          lastDate: DateTime(2032),
                        );
                        if (picked != null) {
                          inviteExpiry = DateTime.utc(
                            picked.year,
                            picked.month,
                            picked.day,
                            23,
                            59,
                            59,
                          );
                          tickNotifier.value++;
                        }
                      },
                      child: Text(s.isRo ? 'Schimbă' : 'Change'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: priceAdultCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: s.isRo
                                ? 'Preț/pct Adulți (RON)'
                                : 'Adult price/pt (RON)',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: priceChildCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: s.isRo
                                ? 'Preț/pct Copii (RON)'
                                : 'Child price/pt (RON)',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    ],
  );

  nameCtrl.dispose();
  codeCtrl.dispose();
  priceAdultCtrl.dispose();
  priceChildCtrl.dispose();
  savingNotifier.dispose();
  tickNotifier.dispose();
}
