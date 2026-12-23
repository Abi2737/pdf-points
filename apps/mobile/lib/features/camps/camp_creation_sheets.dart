import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

import '../../core/constants/poiana_constants.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/alpine_dropdown_field.dart';
import '../../core/ui/app_modal.dart';
import '../../core/validation/form_validators.dart';
import '../../domain/logic/camp_logic.dart';
import '../../domain/logic/excel_camp_parser.dart';
import '../../domain/models/camp_models.dart';
import '../../l10n/generated/app_localizations.dart';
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

String campTypeDisplayLabel(CampType type, AppLocalizations l10n) {
  switch (type) {
    case CampType.adultSki:
      return l10n.campTypeAdultSki;
    case CampType.adultSnowboard:
      return l10n.campTypeSnowboard;
    case CampType.adultMixed:
      return l10n.campTypeAdultMixed;
    case CampType.adolescents:
      return l10n.campTypeAdolescents;
    case CampType.kids:
      return l10n.campTypeKids;
    case CampType.skiTouring:
      return l10n.campTypeSkiTouring;
  }
}

/// Reusable multi-file `.xlsx` camp importer dialog (accessible to Admin & Camp Managers).
Future<void> showImportExcelCampsDialog(
  BuildContext context,
  WidgetRef ref, {
  required AppUser creator,
}) async {
  final s = ref.read(stringsProvider);
  final l10n = s.l10n;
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

/// Reusable WoltModalSheet to manually create a new camp (Admin & Camp Managers).
Future<void> showCreateCampManuallySheet(
  BuildContext context,
  WidgetRef ref, {
  required AppUser creator,
}) async {
  final s = ref.read(stringsProvider);
  final l10n = s.l10n;
  final nameCtrl = TextEditingController();
  final codeCtrl = TextEditingController();

  CampType campType = CampType.adultSki;
  final defaultRange = CampLogic.defaultNewCampDateRange();
  DateTime startDate = defaultRange.startDate;
  DateTime endDate = defaultRange.endDate;
  bool allowDirectInstructorJoin = false;
  bool obscureCode = true;
  bool codeTouched = false;
  String? saveError;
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
        hasSabGradient: false,
        topBarTitle: Text(
          l10n.createNewCampTitle,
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
            final codeErr = FormValidators.validateCampInviteCode(
              codeCtrl.text,
              isRo: s.lang == AppLang.ro,
              l10n: l10n,
            );
            final canCreate = !saving &&
                nameCtrl.text.trim().isNotEmpty &&
                codeErr == null &&
                !startDate.isAfter(endDate);
            return AppModalFooterBar(
              child: FilledButton.icon(
                key: const Key('confirm_create_manual_camp_btn'),
                onPressed: !canCreate
                    ? null
                    : () async {
                        final code = FormValidators.normalizeCampInviteCode(
                          codeCtrl.text,
                        );
                        final validationErr =
                            FormValidators.validateCampInviteCode(
                          code,
                          isRo: s.lang == AppLang.ro,
                          l10n: l10n,
                        );
                        if (validationErr != null) {
                          saveError = validationErr;
                          tickNotifier.value++;
                          return;
                        }
                        saveError = null;
                        savingNotifier.value = true;
                        tickNotifier.value++;
                        try {
                          final name = nameCtrl.text.trim();
                          final slug = _slugify(name);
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
                            allowDirectInstructorJoin:
                                allowDirectInstructorJoin,
                          );

                          await ref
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
                                content: Text(l10n.campCreatedHiddenSnack),
                              ),
                            );
                          }
                        } catch (e) {
                          saveError = e.toString().replaceFirst(
                                'FormatException: ',
                                '',
                              );
                          tickNotifier.value++;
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
                label: Text(l10n.createCampBtn),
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
              final showCodeError = codeTouched || codeCtrl.text.isNotEmpty;
              final codeErr = showCodeError
                  ? FormValidators.validateCampInviteCode(
                      codeCtrl.text,
                      isRo: s.lang == AppLang.ro,
                      l10n: l10n,
                    )
                  : null;
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 108),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (saveError != null) ...[
                      Container(
                        key: const Key('create_camp_error_banner'),
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.crimson.withValues(alpha: 0.10),
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusSmall),
                          border: Border.all(
                            color: AppTheme.crimson.withValues(alpha: 0.40),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.error_outline_rounded,
                              size: 18,
                              color: AppTheme.crimson,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                saveError!,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.crimson,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    TextField(
                      key: const Key('create_camp_name_input'),
                      controller: nameCtrl,
                      autofocus: true,
                      textCapitalization: TextCapitalization.sentences,
                      inputFormatters: const [
                        CapitalizeFirstLetterInputFormatter(),
                      ],
                      onChanged: (v) {
                        saveError = null;
                        if (!codeTouched) {
                          final suggested = _slugify(v);
                          codeCtrl.text = suggested.length > 32
                              ? suggested.substring(0, 32)
                              : suggested;
                        }
                        tickNotifier.value++;
                      },
                      decoration: InputDecoration(
                        labelText: l10n.campNameHintLabel,
                      ),
                    ),
                    const SizedBox(height: 12),
                    AlpineDropdownField<CampType>(
                      key: const Key('create_camp_type_dropdown'),
                      value: campType,
                      labelText: l10n.campTypeLabel,
                      items: buildCampTypeDropdownItems(
                        l10n: l10n,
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
                      obscureText: obscureCode,
                      enableSuggestions: false,
                      autocorrect: false,
                      maxLength: 32,
                      onChanged: (_) {
                        codeTouched = true;
                        saveError = null;
                        tickNotifier.value++;
                      },
                      decoration: InputDecoration(
                        labelText: l10n.instructorInviteCodeLabel,
                        helperText: l10n.inviteCodeHelperHint,
                        helperMaxLines: 2,
                        errorText: codeErr,
                        errorMaxLines: 2,
                        prefixIcon: const Icon(Icons.key_rounded),
                        suffixIcon: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              key: const Key(
                                'toggle_create_camp_code_visibility',
                              ),
                              tooltip: obscureCode
                                  ? l10n.showCodeTooltip
                                  : l10n.hideCodeTooltip,
                              icon: Icon(
                                obscureCode
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                size: 20,
                                color: AppTheme.mutedText(ctx),
                              ),
                              onPressed: () {
                                obscureCode = !obscureCode;
                                tickNotifier.value++;
                              },
                            ),
                            if (codeCtrl.text.isNotEmpty)
                              IconButton(
                                key: const Key('clear_create_camp_code_btn'),
                                tooltip: l10n.clear,
                                icon: Icon(
                                  Icons.cancel_rounded,
                                  size: 19,
                                  color: AppTheme.mutedText(ctx),
                                ),
                                onPressed: () {
                                  codeCtrl.clear();
                                  codeTouched = true;
                                  saveError = null;
                                  tickNotifier.value++;
                                },
                              ),
                          ],
                        ),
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
                    const SizedBox(height: 12),
                    Container(
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: Theme.of(ctx).brightness == Brightness.dark
                            ? AppTheme.darkSurfaceAlt
                            : AppTheme.snowCanvas,
                        borderRadius:
                            BorderRadius.circular(AppTheme.radiusSmall),
                        border: Border.all(
                          color: AppTheme.subtleBorder(ctx),
                        ),
                      ),
                      child: Material(
                        type: MaterialType.transparency,
                        child: SwitchListTile(
                          key: const Key('create_camp_direct_join_switch'),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 2,
                          ),
                          value: allowDirectInstructorJoin,
                          onChanged: (v) {
                            allowDirectInstructorJoin = v;
                            tickNotifier.value++;
                          },
                          title: Text(
                            l10n.directJoinToggleTitle,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: Text(
                            l10n.directJoinToggleSubtitle,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: AppTheme.mutedText(ctx),
                            ),
                          ),
                        ),
                      ),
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
