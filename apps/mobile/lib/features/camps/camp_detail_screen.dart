import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

import '../../core/constants/poiana_constants.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/alpine_dropdown_field.dart';
import '../../core/ui/app_avatar_image.dart';
import '../../core/ui/app_modal.dart';
import '../../core/validation/form_validators.dart';
import '../../domain/logic/camp_logic.dart';
import '../../domain/models/camp_models.dart';
import '../../l10n/generated/app_localizations.dart';
import 'account_status_badge.dart';
import 'camp_date_range_section.dart';
import 'pending_requests_widgets.dart';

class CampDetailScreen extends ConsumerStatefulWidget {
  final String campId;

  const CampDetailScreen({super.key, required this.campId});

  @override
  ConsumerState<CampDetailScreen> createState() => _CampDetailScreenState();
}

class _CampDetailScreenState extends ConsumerState<CampDetailScreen> {
  List<AppUser>? _allUsersCache;
  bool _showInviteCode = false;

  Future<void> _callPhone(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone.trim());
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  String _campTypeLabel(CampType type, AppLocalizations l10n) {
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
        return l10n.campTypeSkiTouringShort;
    }
  }

  String _statusLabel(
    Camp camp,
    CampTimeState timeState,
    AppLocalizations l10n,
  ) {
    if (camp.status == CampStatus.archived) return l10n.campStatusBadgeArchived;
    if (camp.status == CampStatus.locked) return l10n.campStatusBadgeLocked;
    switch (timeState) {
      case CampTimeState.live:
        return l10n.campStatusBadgeLive;
      case CampTimeState.upcoming:
        return l10n.campStatusBadgeUpcoming;
      case CampTimeState.past:
        return l10n.campStatusBadgePast;
    }
  }

  Color _statusColor(Camp camp, CampTimeState timeState) {
    if (camp.status == CampStatus.locked) return AppTheme.crimson;
    if (camp.status == CampStatus.archived || timeState == CampTimeState.past) {
      return const Color(0xFF607D8B);
    }
    if (timeState == CampTimeState.live) return AppTheme.emerald;
    return AppTheme.sprucePrimary;
  }

  Future<void> _openManageManagersSheet(Camp camp, AppUser actor) async {
    final s = ref.read(stringsProvider);
    final l10n = s.l10n;
    List<AppUser> users;
    try {
      final fetched = await ref.read(campRepositoryProvider).listAllUsers();
      users = fetched
          .where((u) =>
              (u.active && !u.blocked && !u.deactivated) ||
              camp.managerIds.contains(u.uid))
          .toList();
      _allUsersCache = users;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(behavior: SnackBarBehavior.floating, content: Text('$e')),
        );
      }
      return;
    }

    if (!mounted) return;
    final selectedUids = Set<String>.from(camp.managerIds);
    bool saving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            return SafeArea(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(sheetCtx).size.height * 0.78,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.campManagersSheetTitle,
                            style: Theme.of(sheetCtx).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.campManagersSheetSubtitle,
                            style: Theme.of(sheetCtx).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: users.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, idx) {
                          final u = users[idx];
                          final checked = selectedUids.contains(u.uid);
                          final isOnlyManagerSelf = !actor.isAdmin &&
                              u.uid == actor.uid &&
                              selectedUids.length <= 1;
                          return CheckboxListTile(
                            value: checked,
                            onChanged: (saving || isOnlyManagerSelf)
                                ? null
                                : (v) {
                                    setSheetState(() {
                                      if (v == true) {
                                        selectedUids.add(u.uid);
                                      } else {
                                        selectedUids.remove(u.uid);
                                      }
                                    });
                                  },
                            title: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    u.fullName,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                if (!u.active || u.blocked) ...[
                                  const SizedBox(width: 6),
                                  AccountStatusWarningButton(
                                    linkedUser: u,
                                    currentActor: actor,
                                  ),
                                ],
                              ],
                            ),
                            subtitle: Text(
                              '${u.email} · ${u.isAdmin ? l10n.roleAdminBadge : (u.isCampManager ? l10n.roleManagerBadge : l10n.roleInstructorBadge)}',
                            ),
                          );
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: FilledButton.icon(
                        key: const Key('save_camp_managers_btn'),
                        onPressed: saving
                            ? null
                            : () async {
                                setSheetState(() => saving = true);
                                try {
                                  // Ensure co-managers are also enrolled in instructorIds so they can lead a group if needed
                                  final nextInstructors = {
                                    ...camp.instructorIds,
                                    ...selectedUids,
                                  }.toList();
                                  await ref.read(campRepositoryProvider).updateCamp(
                                        updatedCamp: camp.copyWith(
                                          managerIds: selectedUids.toList(),
                                          instructorIds: nextInstructors,
                                        ),
                                        previousJoinCode: camp.joinCode,
                                        adminUser: actor,
                                      );
                                  if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                                } finally {
                                  if (sheetCtx.mounted) {
                                    setSheetState(() => saving = false);
                                  }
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
                        label: Text(s.save),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _openManageInstructorsSheet(Camp camp, AppUser adminUser) async {
    final s = ref.read(stringsProvider);
    final l10n = s.l10n;
    List<AppUser> users;
    try {
      final fetched = await ref.read(campRepositoryProvider).listAllUsers();
      users = fetched
          .where((u) =>
              (u.active && !u.blocked && !u.deactivated) ||
              camp.instructorIds.contains(u.uid))
          .toList();
      _allUsersCache = users;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(behavior: SnackBarBehavior.floating, content: Text('$e')),
        );
      }
      return;
    }

    if (!mounted) return;
    final selectedUids = Set<String>.from(camp.instructorIds);
    bool saving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            return SafeArea(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(sheetCtx).size.height * 0.78,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                      child: Text(
                        l10n.enrolledInstructorsSheetTitle,
                        style: Theme.of(sheetCtx).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ),
                    const Divider(height: 1),
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: users.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, idx) {
                          final u = users[idx];
                          final checked = selectedUids.contains(u.uid);
                          return CheckboxListTile(
                            value: checked,
                            onChanged: saving
                                ? null
                                : (v) {
                                    setSheetState(() {
                                      if (v == true) {
                                        selectedUids.add(u.uid);
                                      } else {
                                        selectedUids.remove(u.uid);
                                      }
                                    });
                                  },
                            title: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    u.fullName,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                if (!u.active || u.blocked) ...[
                                  const SizedBox(width: 6),
                                  AccountStatusWarningButton(
                                    linkedUser: u,
                                    currentActor: adminUser,
                                  ),
                                ],
                              ],
                            ),
                            subtitle: Text(
                              '${u.email}${u.role == UserRole.admin ? ' · ${l10n.roleAdminBadge}' : ''}',
                            ),
                          );
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: FilledButton.icon(
                        key: const Key('save_enrolled_instructors_btn'),
                        onPressed: saving
                            ? null
                            : () async {
                                setSheetState(() => saving = true);
                                try {
                                  await ref.read(campRepositoryProvider).updateCamp(
                                        updatedCamp: camp.copyWith(
                                          instructorIds: selectedUids.toList(),
                                        ),
                                        previousJoinCode: camp.joinCode,
                                        adminUser: adminUser,
                                      );
                                  if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                                } finally {
                                  if (sheetCtx.mounted) {
                                    setSheetState(() => saving = false);
                                  }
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
                        label: Text(s.save),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _openEditCampSheet(Camp camp, AppUser adminUser) async {
    final s = ref.read(stringsProvider);
    final l10n = s.l10n;
    final nameCtrl = TextEditingController(text: camp.name);
    final codeCtrl = TextEditingController(text: camp.joinCode);

    CampType campType = camp.campType;
    bool isLocked = camp.status == CampStatus.locked;
    final initialRange = CampLogic.extractCampDateRange(camp.skiDays);
    DateTime startDate = initialRange.startDate;
    DateTime endDate = initialRange.endDate;
    bool allowDirectInstructorJoin = camp.allowDirectInstructorJoin;
    bool obscureCode = true;
    String? saveError;

    final savingNotifier = ValueNotifier<bool>(false);
    final formTickNotifier = ValueNotifier<int>(0);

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
            l10n.editCampTitle,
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
            listenable: Listenable.merge([savingNotifier, formTickNotifier]),
            builder: (_, __) {
              final saving = savingNotifier.value;
              final codeError = FormValidators.validateCampInviteCode(
                codeCtrl.text,
                isRo: s.lang == AppLang.ro,
                l10n: l10n,
              );
              final canSave = !saving &&
                  nameCtrl.text.trim().isNotEmpty &&
                  codeError == null &&
                  !startDate.isAfter(endDate);
              return AppModalFooterBar(
                child: FilledButton.icon(
                  key: const Key('save_camp_edits_btn'),
                  onPressed: !canSave
                      ? null
                      : () async {
                          final newName = nameCtrl.text.trim();
                          if (newName.isEmpty) return;
                          final normalizedCode =
                              FormValidators.normalizeCampInviteCode(
                            codeCtrl.text,
                          );
                          final validationErr =
                              FormValidators.validateCampInviteCode(
                            normalizedCode,
                            isRo: s.lang == AppLang.ro,
                            l10n: l10n,
                          );
                          if (validationErr != null) {
                            saveError = validationErr;
                            formTickNotifier.value++;
                            return;
                          }
                          saveError = null;
                          savingNotifier.value = true;
                          formTickNotifier.value++;
                          try {
                            final skiDays = CampLogic.buildSkiDaysFromRange(
                              startDate,
                              endDate,
                            );
                            final inviteExpiry = CampLogic.defaultInviteExpiry(
                              skiDays,
                            );
                            final nextStatus = isLocked
                                ? CampStatus.locked
                                : CampStatus.active;
                            final updated = camp.copyWith(
                              name: newName,
                              campType: campType,
                              pricingCategory: campType == CampType.kids
                                  ? PricingCategory.child
                                  : PricingCategory.adult,
                              locationMode: campType == CampType.skiTouring
                                  ? 'multi_location'
                                  : 'poiana_brasov',
                              status: nextStatus,
                              skiDays: skiDays,
                              joinCode: normalizedCode,
                              allowDirectInstructorJoin:
                                  allowDirectInstructorJoin,
                            );
                            await ref.read(campRepositoryProvider).updateCamp(
                                  updatedCamp: updated,
                                  previousJoinCode: camp.joinCode,
                                  inviteExpiresAt: inviteExpiry,
                                  adminUser: adminUser,
                                );
                            if (modalContext.mounted) {
                              Navigator.of(modalContext).pop();
                            }
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  behavior: SnackBarBehavior.floating,
                                  content: Text(l10n.campUpdatedSnack),
                                ),
                              );
                            }
                          } catch (e) {
                            saveError = e.toString().replaceFirst(
                                  'FormatException: ',
                                  '',
                                );
                            formTickNotifier.value++;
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
                  label: Text(s.save),
                ),
              );
            },
          ),
          child: ModalDisposeScope(
            onDispose: () {
              nameCtrl.dispose();
              codeCtrl.dispose();
              savingNotifier.dispose();
              formTickNotifier.dispose();
            },
            child: ValueListenableBuilder<int>(
              valueListenable: formTickNotifier,
              builder: (ctx, _, __) {
                final codeError = FormValidators.validateCampInviteCode(
                  codeCtrl.text,
                  isRo: s.lang == AppLang.ro,
                  l10n: l10n,
                );
                return Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 108),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (saveError != null) ...[
                        Container(
                          key: const Key('edit_camp_error_banner'),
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
                        key: const Key('edit_camp_name_input'),
                        controller: nameCtrl,
                        textCapitalization: TextCapitalization.sentences,
                        inputFormatters: const [
                          CapitalizeFirstLetterInputFormatter(),
                        ],
                        onChanged: (_) {
                          saveError = null;
                          formTickNotifier.value++;
                        },
                        decoration: InputDecoration(
                          labelText: l10n.campNameLabel,
                        ),
                      ),
                      const SizedBox(height: 12),
                      AlpineDropdownField<CampType>(
                        key: const Key('edit_camp_type_dropdown'),
                        value: campType,
                        labelText: l10n.campTypeLabel,
                        items: buildCampTypeDropdownItems(
                          l10n: l10n,
                          labelBuilder: _campTypeLabel,
                        ),
                        onChanged: (v) {
                          campType = v;
                          formTickNotifier.value++;
                        },
                      ),
                      const SizedBox(height: 14),
                      CampDateRangeSection(
                        startDate: startDate,
                        endDate: endDate,
                        lang: s.lang,
                        onChanged: (nextStart, nextEnd) {
                          startDate = nextStart;
                          endDate = nextEnd;
                          formTickNotifier.value++;
                        },
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        key: const Key('edit_camp_code_input'),
                        controller: codeCtrl,
                        obscureText: obscureCode,
                        enableSuggestions: false,
                        autocorrect: false,
                        maxLength: 32,
                        onChanged: (_) {
                          saveError = null;
                          formTickNotifier.value++;
                        },
                        decoration: InputDecoration(
                          labelText: l10n.instructorInviteCodeLabel,
                          helperText: l10n.inviteCodeHelperHint,
                          helperMaxLines: 2,
                          errorText: codeError,
                          errorMaxLines: 2,
                          prefixIcon: const Icon(Icons.key_rounded),
                          suffixIcon: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                key: const Key(
                                  'toggle_edit_camp_code_visibility',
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
                                  formTickNotifier.value++;
                                },
                              ),
                              if (codeCtrl.text.isNotEmpty)
                                IconButton(
                                  key: const Key('clear_edit_camp_code_btn'),
                                  tooltip: l10n.clear,
                                  icon: Icon(
                                    Icons.cancel_rounded,
                                    size: 19,
                                    color: AppTheme.mutedText(ctx),
                                  ),
                                  onPressed: () {
                                    codeCtrl.clear();
                                    saveError = null;
                                    formTickNotifier.value++;
                                  },
                                ),
                            ],
                          ),
                        ),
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
                            key: const Key('edit_camp_locked_switch'),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 2,
                            ),
                            value: isLocked,
                            onChanged: (v) {
                              isLocked = v;
                              formTickNotifier.value++;
                            },
                            title: Text(
                              l10n.lockCampToggleTitle,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              l10n.lockCampToggleSubtitle,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppTheme.mutedText(ctx),
                              ),
                            ),
                          ),
                        ),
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
                            key: const Key('edit_camp_direct_join_switch'),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 2,
                            ),
                            value: allowDirectInstructorJoin,
                            onChanged: (v) {
                              allowDirectInstructorJoin = v;
                              formTickNotifier.value++;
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
                      if (adminUser.isAdmin) ...[
                        const SizedBox(height: 22),
                        const Divider(),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          key: const Key('delete_camp_btn'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.crimson,
                            side: const BorderSide(color: AppTheme.crimson),
                          ),
                          onPressed: () async {
                            final ok = await showDialog<bool>(
                              context: ctx,
                              builder: (cCtx) => AlertDialog(
                                title: Text(l10n.deleteCampDialogTitle),
                                content: Text(
                                  l10n.deleteCampDialogBody(camp.name),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.of(cCtx).pop(false),
                                    child: Text(s.cancel),
                                  ),
                                  FilledButton(
                                    key: const Key('confirm_delete_camp_btn'),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppTheme.crimson,
                                    ),
                                    onPressed: () => Navigator.of(cCtx).pop(true),
                                    child: Text(l10n.delete),
                                  ),
                                ],
                              ),
                            );
                            if (ok != true) return;

                            savingNotifier.value = true;
                            try {
                              await ref.read(campRepositoryProvider).deleteCamp(
                                    campId: camp.id,
                                    joinCode: camp.joinCode,
                                  );
                              if (ref.read(activeCampIdProvider) == camp.id) {
                                ref.read(activeCampIdProvider.notifier).state = null;
                                await persistActiveCampId(null);
                              }
                              if (modalContext.mounted) {
                                Navigator.of(modalContext).pop();
                              }
                              if (mounted) {
                                context.go('/camps');
                              }
                            } finally {
                              savingNotifier.value = false;
                            }
                          },
                          icon: const Icon(Icons.delete_forever_rounded),
                          label: Text(l10n.deleteCampBtn),
                        ),
                      ],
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

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final l10n = s.l10n;
    final user = ref.watch(currentUserProvider).valueOrNull;
    final bundleAsync = ref.watch(campBundleByIdProvider(widget.campId));
    final allPendingRequests =
        ref.watch(visiblePendingRequestsProvider).valueOrNull ?? const <AppUser>[];
    final usersMap =
        ref.watch(allUsersMapProvider).valueOrNull ?? const <String, AppUser>{};
    final theme = Theme.of(context);

    final primary = AppTheme.accentPrimary(context);
    final onPrimary = AppTheme.onAccentPrimary(context);
    final muted = AppTheme.mutedText(context);
    final border = AppTheme.subtleBorder(context);
    final topPadding = MediaQuery.paddingOf(context).top;

    return bundleAsync.when(
      loading: () => const Scaffold(
        body: SafeArea(child: Center(child: CircularProgressIndicator())),
      ),
      error: (err, _) => Scaffold(
        body: SafeArea(child: Center(child: Text('$err'))),
      ),
      data: (bundle) {
        if (bundle == null) {
          return Scaffold(
            body: SafeArea(
              child: Center(
                child: Text(l10n.campNotFound),
              ),
            ),
          );
        }

        final camp = bundle.camp;
        final canManage = camp.isManagedBy(user);

        final timeState = CampLogic.classifyCampTime(camp);
        final students =
            bundle.participants.where((p) => !p.isInstructor).toList();
        final campInstructors =
            bundle.participants.where((p) => p.isInstructor).toList();
        final unassigned = students
            .where((p) => p.currentGroupId == null || p.currentGroupId!.isEmpty)
            .toList();
        final cover = kCampCoverImages[camp.campType];
        final typeColor = AppTheme.colorForCampType(camp.campType);
        final statusColor = _statusColor(camp, timeState);

        return Scaffold(
          body: ListView(
            padding: const EdgeInsets.only(
              bottom: AppTheme.floatingDockClearance + 28,
            ),
            children: [
              // 1. Edge-to-Edge Hero Cover Header (No fixed AppBar!)
              SizedBox(
                height: 176 + topPadding,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (cover != null)
                      Image.asset(
                        cover,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          decoration: const BoxDecoration(
                            gradient: AppTheme.headerGradient,
                          ),
                        ),
                      )
                    else
                      Container(
                        decoration: const BoxDecoration(
                          gradient: AppTheme.headerGradient,
                        ),
                      ),
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.35),
                            Colors.black.withValues(alpha: 0.80),
                          ],
                        ),
                      ),
                    ),
                    // Top floating Back + Status + Edit controls
                    Positioned(
                      top: topPadding + 10,
                      left: 14,
                      right: 14,
                      child: Row(
                        children: [
                          Material(
                            color: Colors.black.withValues(alpha: 0.36),
                            borderRadius: BorderRadius.circular(10),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () => Navigator.of(context).maybePop(),
                              child: const SizedBox(
                                width: 38,
                                height: 38,
                                child: Icon(
                                  Icons.arrow_back_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: statusColor,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              _statusLabel(camp, timeState, l10n),
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          if (canManage && user != null) ...[
                            const SizedBox(width: 8),
                            Material(
                              color: Colors.black.withValues(alpha: 0.36),
                              borderRadius: BorderRadius.circular(10),
                              child: InkWell(
                                key: const Key('edit_camp_btn'),
                                borderRadius: BorderRadius.circular(10),
                                onTap: () => _openEditCampSheet(camp, user),
                                child: Tooltip(
                                  message: l10n.editCampTooltip,
                                  child: const SizedBox(
                                    width: 38,
                                    height: 38,
                                    child: Icon(
                                      Icons.edit_rounded,
                                      color: Colors.white,
                                      size: 19,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    // Bottom title & type pill
                    Positioned(
                      left: 16,
                      right: 16,
                      bottom: 14,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: typeColor.withValues(alpha: 0.90),
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: Text(
                              _campTypeLabel(camp.campType, l10n),
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            camp.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            camp.skiDays.isEmpty
                                ? camp.campCode
                                : CampLogic.formatCampPeriod(camp.skiDays),
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 2. Compact 3-Column Bento Stats
                    Row(
                      children: [
                        Expanded(
                          child: _BentoCountTile(
                            value: '${students.length}',
                            label: l10n.bentoStudentsLabel,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _BentoCountTile(
                            value: '${bundle.groups.length}',
                            label: l10n.bentoGroupsLabel,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _BentoCountTile(
                            value: '${bundle.cards.length}',
                            label: l10n.bentoCardsLabel,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Primary Action
                    FilledButton.icon(
                      key: const Key('open_camp_in_group_btn'),
                      onPressed: () async {
                        await selectActiveCamp(ref, camp);
                        if (context.mounted) {
                          context.go('/group');
                        }
                      },
                      icon: const Icon(Icons.groups_rounded),
                      label: Text(l10n.openInMyGroupBtn),
                    ),
                    const SizedBox(height: 12),

                    if (canManage && user != null) ...[
                      Builder(
                        builder: (_) {
                          final campPending = allPendingRequests
                              .where((u) => u.requestedCampId == camp.id)
                              .toList();
                          if (campPending.isEmpty) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: PendingRequestsCard(
                              key: const Key('camp_pending_requests_section'),
                              requests: campPending,
                              actor: user,
                              showCampChip: false,
                              titleOverride: l10n.campPendingInstructorsTitle(
                                campPending.length,
                              ),
                              subtitleOverride:
                                  l10n.campPendingInstructorsSubtitle,
                            ),
                          );
                        },
                      ),
                    ],

                    // 3. Camp Info, Pricing & Invite Code
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: AppTheme.cardDecoration(context),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.infoAndScheduleTitle,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: primary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (camp.skiDays.isNotEmpty) ...[
                            Builder(
                              builder: (_) {
                                final range = CampLogic.extractCampDateRange(
                                  camp.skiDays,
                                );
                                final skiSummary = l10n.campSkiDaysSummary(
                                  camp.skiDays.length,
                                  CampLogic.formatShortDayMonth(
                                    camp.skiDays.first,
                                  ),
                                  CampLogic.formatShortDayMonth(
                                    camp.skiDays.last,
                                  ),
                                );
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.date_range_rounded,
                                          size: 15,
                                          color: primary,
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            '${CampLogic.formatCampDate(range.startDate, s.lang)}  →  ${CampLogic.formatCampDate(range.endDate, s.lang)}',
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w800,
                                              fontFeatures: [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 5),
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.downhill_skiing_rounded,
                                          size: 14,
                                          color: muted,
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            skiSummary,
                                            key: const Key(
                                              'camp_detail_ski_days_summary',
                                            ),
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: muted,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                );
                              },
                            ),
                          ],
                          if (canManage && camp.joinCode.isNotEmpty) ...[
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Divider(height: 1, color: border),
                            ),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.key_rounded,
                                  size: 18,
                                  color: primary,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    '${l10n.inviteCodeLabel}: ${_showInviteCode ? camp.joinCode : '••••••••'}',
                                    key: const Key('camp_detail_invite_code_text'),
                                    softWrap: true,
                                    maxLines: _showInviteCode ? 3 : 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  key: const Key(
                                    'toggle_camp_detail_code_visibility',
                                  ),
                                  visualDensity: VisualDensity.compact,
                                  tooltip: _showInviteCode
                                      ? l10n.hideCodeTooltip
                                      : l10n.showCodeTooltip,
                                  icon: Icon(
                                    _showInviteCode
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                    size: 19,
                                    color: muted,
                                  ),
                                  onPressed: () => setState(
                                    () => _showInviteCode = !_showInviteCode,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(0, 38),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                    ),
                                  ),
                                  onPressed: () {
                                    Clipboard.setData(
                                      ClipboardData(text: camp.joinCode),
                                    );
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        behavior: SnackBarBehavior.floating,
                                        margin: const EdgeInsets.fromLTRB(
                                          16,
                                          0,
                                          16,
                                          AppTheme.floatingDockClearance + 12,
                                        ),
                                        content: Text(
                                          l10n.codeCopiedHiddenSnack,
                                        ),
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.copy_rounded, size: 15),
                                  label: Text(l10n.copy),
                                ),
                              ],
                            ),
                            if (camp.allowDirectInstructorJoin) ...[
                              const SizedBox(height: 8),
                              Container(
                                key: const Key(
                                  'camp_detail_direct_join_badge',
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.emerald
                                      .withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(7),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.bolt_rounded,
                                      size: 13,
                                      color: AppTheme.emerald,
                                    ),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        l10n.directJoinActiveBadge,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: AppTheme.emerald,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // 4. Groups & Students
                    Text(
                      l10n.groupsSectionHeader(bundle.groups.length),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: primary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (bundle.groups.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: AppTheme.cardDecoration(context),
                        child: Text(
                          l10n.noGroupsCreatedYet,
                          style: TextStyle(fontSize: 13, color: muted),
                        ),
                      )
                    else
                      ...bundle.groups.map((grp) {
                        final members = students
                            .where((p) => p.currentGroupId == grp.id)
                            .toList();
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Container(
                            decoration: AppTheme.cardDecoration(context),
                            clipBehavior: Clip.antiAlias,
                            child: Material(
                              type: MaterialType.transparency,
                              child: ExpansionTile(
                                shape: const Border(),
                                leading: ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: AppPhotoView(
                                    photoUrl: grp.photoUrl,
                                    width: 40,
                                    height: 40,
                                    fallback: Container(
                                      width: 40,
                                      height: 40,
                                      color: primary,
                                      alignment: Alignment.center,
                                      child: Text(
                                        grp.name.isNotEmpty
                                            ? grp.name[0].toUpperCase()
                                            : 'G',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: onPrimary,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                title: Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        grp.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 14.5,
                                        ),
                                      ),
                                    ),
                                    if (usersMap[grp.instructorUid] != null &&
                                        (!usersMap[grp.instructorUid]!.active ||
                                            usersMap[grp.instructorUid]!
                                                .blocked)) ...[
                                      const SizedBox(width: 6),
                                      AccountStatusWarningButton(
                                        linkedUser: usersMap[grp.instructorUid],
                                        currentActor: user,
                                        fallbackName: grp.instructorName,
                                      ),
                                    ],
                                  ],
                                ),
                                subtitle: Text(
                                  '${grp.instructorName} · ${members.length} ${l10n.studentsCountWord}',
                                  style: TextStyle(fontSize: 12, color: muted),
                                ),
                                children: members.isEmpty
                                    ? [
                                        Padding(
                                          padding: const EdgeInsets.fromLTRB(
                                              16, 0, 16, 14),
                                          child: Text(
                                            l10n.noStudentsAssignedYet,
                                            style: theme.textTheme.bodySmall,
                                          ),
                                        ),
                                      ]
                                    : members.map((st) {
                                        final hasPhone =
                                            (st.phone ?? '').trim().isNotEmpty;
                                        return ListTile(
                                          dense: true,
                                          leading: const Icon(
                                            Icons.person_outline,
                                            size: 20,
                                          ),
                                          title: Text(
                                            st.fullName,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          subtitle: hasPhone
                                              ? Text(st.phone!)
                                              : Text(
                                                  l10n.noPhone,
                                                  style:
                                                      TextStyle(color: muted),
                                                ),
                                          trailing: hasPhone
                                              ? IconButton(
                                                  icon: Icon(
                                                    Icons.call_rounded,
                                                    size: 18,
                                                    color: primary,
                                                  ),
                                                  onPressed: () =>
                                                      _callPhone(st.phone!),
                                                )
                                              : null,
                                        );
                                      }).toList(),
                              ),
                            ),
                          ),
                        );
                      }),
                    if (unassigned.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Container(
                          decoration: AppTheme.cardDecoration(context),
                          clipBehavior: Clip.antiAlias,
                          child: Material(
                            type: MaterialType.transparency,
                            child: ExpansionTile(
                              shape: const Border(),
                              leading: Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: AppTheme.amber.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.person_search_rounded,
                                  size: 20,
                                  color: AppTheme.amber,
                                ),
                              ),
                              title: Text(
                                l10n.unassignedParticipantsHeader(
                                  unassigned.length,
                                ),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                              children: unassigned
                                  .map(
                                    (st) => ListTile(
                                      dense: true,
                                      leading: const Icon(
                                        Icons.person_outline,
                                        size: 18,
                                      ),
                                      title: Text(st.fullName),
                                      subtitle:
                                          (st.phone ?? '').trim().isNotEmpty
                                              ? Text(st.phone!)
                                              : null,
                                    ),
                                  )
                                  .toList(),
                            ),
                          ),
                        ),
                      ),

                    const SizedBox(height: 14),

                    // 5. Instructors & Camp Managers section
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(
                          l10n.instructorsSectionHeader(campInstructors.length),
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: primary,
                          ),
                        ),
                        if (canManage && user != null)
                          Wrap(
                            spacing: 4,
                            runSpacing: 0,
                            children: [
                              TextButton.icon(
                                key: const Key('manage_camp_managers_btn'),
                                style: TextButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                ),
                                onPressed: () =>
                                    _openManageManagersSheet(camp, user),
                                icon: const Icon(
                                  Icons.admin_panel_settings_outlined,
                                  size: 16,
                                ),
                                label: Text(
                                  l10n.managersCountBtn(camp.managerIds.length),
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                              TextButton.icon(
                                key: const Key('manage_camp_instructors_btn'),
                                style: TextButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                ),
                                onPressed: () =>
                                    _openManageInstructorsSheet(camp, user),
                                icon: const Icon(
                                  Icons.person_add_alt_1_rounded,
                                  size: 16,
                                ),
                                label: Text(
                                  l10n.enrolledCountBtn(
                                    camp.instructorIds.length,
                                  ),
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Container(
                      decoration: AppTheme.cardDecoration(context),
                      clipBehavior: Clip.antiAlias,
                      child: Material(
                        type: MaterialType.transparency,
                        child: campInstructors.isEmpty
                            ? Padding(
                                padding: const EdgeInsets.all(14),
                                child: Text(
                                  l10n.instructorsEnrolledSummary(
                                    camp.instructorIds.length,
                                  ),
                                  style: TextStyle(fontSize: 13, color: muted),
                                ),
                              )
                            : Column(
                                children: List.generate(campInstructors.length,
                                    (idx) {
                                  final instr = campInstructors[idx];
                                  final hasPhone =
                                      (instr.phone ?? '').trim().isNotEmpty;
                                  final enrolled = instr.linkedUserId != null &&
                                      camp.instructorIds
                                          .contains(instr.linkedUserId);
                                  final linkedUid =
                                      instr.linkedUserId ?? instr.id;
                                  final linkedUser = usersMap[linkedUid];
                                  final hasAccountWarning =
                                      linkedUser != null &&
                                          (!linkedUser.active ||
                                              linkedUser.blocked);
                                  return Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (idx > 0)
                                        Divider(height: 1, color: border),
                                      ListTile(
                                        leading: Container(
                                          width: 38,
                                          height: 38,
                                          decoration: BoxDecoration(
                                            color:
                                                primary.withValues(alpha: 0.12),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          alignment: Alignment.center,
                                          child: Text(
                                            instr.firstName.isNotEmpty
                                                ? instr.firstName[0]
                                                    .toUpperCase()
                                                : 'I',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              color: primary,
                                            ),
                                          ),
                                        ),
                                        title: Row(
                                          children: [
                                            Flexible(
                                              child: Text(
                                                instr.fullName,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 14.5,
                                                ),
                                              ),
                                            ),
                                            if (hasAccountWarning) ...[
                                              const SizedBox(width: 6),
                                              AccountStatusWarningButton(
                                                linkedUser: linkedUser,
                                                currentActor: user,
                                                fallbackName: instr.fullName,
                                              ),
                                            ],
                                          ],
                                        ),
                                        subtitle: Text(
                                          [
                                            if (instr.currentGroupName !=
                                                    null &&
                                                instr.currentGroupName!
                                                    .isNotEmpty)
                                              '${l10n.groupLabel}: ${instr.currentGroupName}',
                                            if (enrolled)
                                              l10n.appEnrolledLabel,
                                            if (hasPhone) instr.phone!,
                                          ].join(' · '),
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: muted,
                                          ),
                                        ),
                                        trailing: hasPhone
                                            ? IconButton(
                                                icon: Icon(
                                                  Icons.call_rounded,
                                                  color: primary,
                                                ),
                                                onPressed: () =>
                                                    _callPhone(instr.phone!),
                                              )
                                            : null,
                                      ),
                                    ],
                                  );
                                }),
                              ),
                      ),
                    ),
                    if (_allUsersCache != null && canManage)
                      const SizedBox(height: 4),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BentoCountTile extends StatelessWidget {
  final String value;
  final String label;

  const _BentoCountTile({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final primary = AppTheme.accentPrimary(context);
    final muted = AppTheme.mutedText(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: AppTheme.cardDecoration(context),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: primary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: muted,
            ),
          ),
        ],
      ),
    );
  }
}

