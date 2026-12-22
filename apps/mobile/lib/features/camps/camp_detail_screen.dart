import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

import '../../core/constants/poiana_constants.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_avatar_image.dart';
import '../../core/ui/app_modal.dart';
import '../../domain/logic/camp_logic.dart';
import '../../domain/models/camp_models.dart';
import 'pending_requests_widgets.dart';

class CampDetailScreen extends ConsumerStatefulWidget {
  final String campId;

  const CampDetailScreen({super.key, required this.campId});

  @override
  ConsumerState<CampDetailScreen> createState() => _CampDetailScreenState();
}

class _CampDetailScreenState extends ConsumerState<CampDetailScreen> {
  DateTime? _inviteExpiry;
  String? _loadedCodeForExpiry;
  List<AppUser>? _allUsersCache;

  Future<void> _loadInviteExpiry(String joinCode) async {
    final code = joinCode.trim().toLowerCase();
    if (code.isEmpty || _loadedCodeForExpiry == code) return;
    _loadedCodeForExpiry = code;
    final exp = await ref.read(campRepositoryProvider).getCampInviteExpiry(code);
    if (mounted) {
      setState(() => _inviteExpiry = exp);
    }
  }

  Future<void> _callPhone(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone.trim());
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  String _campTypeLabel(CampType type, bool isRo) {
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
        return isRo ? 'Ski de Tură' : 'Ski Touring';
    }
  }

  String _statusLabel(Camp camp, CampTimeState timeState, bool isRo) {
    if (camp.status == CampStatus.archived) return isRo ? 'ARHIVATĂ' : 'ARCHIVED';
    if (camp.status == CampStatus.locked) return isRo ? 'BLOCATĂ' : 'LOCKED';
    switch (timeState) {
      case CampTimeState.live:
        return 'LIVE';
      case CampTimeState.upcoming:
        return isRo ? 'VIITOARE' : 'UPCOMING';
      case CampTimeState.past:
        return isRo ? 'TRECUTĂ' : 'PAST';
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

  String _fmtIso(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  Future<void> _openManageManagersSheet(Camp camp, AppUser actor) async {
    final s = ref.read(stringsProvider);
    List<AppUser> users;
    try {
      users = (await ref.read(campRepositoryProvider).listAllUsers())
          .where((u) => u.active)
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
                            s.isRo
                                ? 'Responsabili de tabără'
                                : 'Camp Managers (Co-leads)',
                            style: Theme.of(sheetCtx).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            s.isRo
                                ? 'Orice coleg activ selectat aici primește drepturi de administrare strict pe această tabără.'
                                : 'Any active colleague selected here gets camp-level management rights strictly for this camp.',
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
                            title: Text(
                              u.fullName,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text(
                              '${u.email} · ${u.isAdmin ? 'ADMIN' : (u.isCampManager ? (s.isRo ? 'RESPONSABIL' : 'MANAGER') : 'INSTRUCTOR')}',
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
                                        inviteExpiresAt: _inviteExpiry,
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
    List<AppUser> users;
    try {
      users = (await ref.read(campRepositoryProvider).listAllUsers())
          .where((u) => u.active)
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
                        s.isRo
                            ? 'Instructori înrolați în tabără'
                            : 'Enrolled Camp Instructors',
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
                            title: Text(
                              u.fullName,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text(
                              '${u.email}${u.role == UserRole.admin ? ' · ADMIN' : ''}',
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
                                        inviteExpiresAt: _inviteExpiry,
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
    final nameCtrl = TextEditingController(text: camp.name);
    final codeCtrl = TextEditingController(text: camp.joinCode);
    final priceAdultCtrl = TextEditingController(
      text: camp.pricing.fixedPointPriceAdult.toStringAsFixed(2),
    );
    final priceChildCtrl = TextEditingController(
      text: camp.pricing.fixedPointPriceChild.toStringAsFixed(2),
    );

    CampType campType = camp.campType;
    CampStatus status = camp.status;
    final skiDays = List<String>.from(camp.skiDays)..sort();

    DateTime inviteExpiry = _inviteExpiry ??
        (skiDays.isNotEmpty
            ? (DateTime.tryParse('${skiDays.last}T23:59:59Z') ?? DateTime.now().toUtc())
                .add(const Duration(days: 1))
            : DateTime.now().toUtc().add(const Duration(days: 14)));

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
          topBarTitle: Text(
            s.isRo ? 'Editează tabăra' : 'Edit Camp',
            style: Theme.of(modalContext).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          trailingNavBarWidget: IconButton(
            padding: const EdgeInsets.all(14),
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(modalContext).pop(),
          ),
          stickyActionBar: ValueListenableBuilder<bool>(
            valueListenable: savingNotifier,
            builder: (_, saving, __) => Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: FilledButton.icon(
                key: const Key('save_camp_edits_btn'),
                onPressed: saving
                    ? null
                    : () async {
                        final newName = nameCtrl.text.trim();
                        if (newName.isEmpty) return;
                        savingNotifier.value = true;
                        try {
                          final adultPrice = double.tryParse(
                                priceAdultCtrl.text.trim().replaceAll(',', '.'),
                              ) ??
                              camp.pricing.fixedPointPriceAdult;
                          final childPrice = double.tryParse(
                                priceChildCtrl.text.trim().replaceAll(',', '.'),
                              ) ??
                              camp.pricing.fixedPointPriceChild;

                          final sortedDays = [...skiDays]..sort();
                          final updated = camp.copyWith(
                            name: newName,
                            campType: campType,
                            pricingCategory: campType == CampType.kids
                                ? PricingCategory.child
                                : PricingCategory.adult,
                            status: status,
                            skiDays: sortedDays,
                            joinCode: codeCtrl.text.trim().toLowerCase(),
                            pricing: camp.pricing.copyWith(
                              fixedPointPriceAdult: adultPrice,
                              fixedPointPriceChild: childPrice,
                            ),
                          );
                          await ref.read(campRepositoryProvider).updateCamp(
                                updatedCamp: updated,
                                previousJoinCode: camp.joinCode,
                                inviteExpiresAt: inviteExpiry,
                                adminUser: adminUser,
                              );
                          if (mounted) {
                            setState(() {
                              _inviteExpiry = inviteExpiry;
                              _loadedCodeForExpiry = updated.joinCode;
                            });
                          }
                          if (modalContext.mounted) {
                            Navigator.of(modalContext).pop();
                          }
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                behavior: SnackBarBehavior.floating,
                                content: Text(
                                  s.isRo
                                      ? 'Tabăra a fost actualizată ✓'
                                      : 'Camp updated ✓',
                                ),
                              ),
                            );
                          }
                        } catch (e) {
                          if (mounted) {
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
                label: Text(s.save),
              ),
            ),
          ),
          child: ValueListenableBuilder<int>(
            valueListenable: formTickNotifier,
            builder: (ctx, _, __) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      key: const Key('edit_camp_name_input'),
                      controller: nameCtrl,
                      decoration: InputDecoration(
                        labelText: s.isRo ? 'Nume tabără' : 'Camp name',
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
                              child: Text(_campTypeLabel(t, s.isRo)),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          campType = v;
                          formTickNotifier.value++;
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<CampStatus>(
                      initialValue: status == CampStatus.draft ? CampStatus.active : status,
                      decoration: InputDecoration(
                        labelText: s.isRo ? 'Status tabără' : 'Camp status',
                      ),
                      items: [
                        DropdownMenuItem(
                          value: CampStatus.active,
                          child: Text(s.isRo ? 'Activă' : 'Active'),
                        ),
                        DropdownMenuItem(
                          value: CampStatus.locked,
                          child: Text(s.isRo ? 'Blocată (doar citire)' : 'Locked (read-only)'),
                        ),
                        DropdownMenuItem(
                          value: CampStatus.archived,
                          child: Text(s.isRo ? 'Arhivată (trecută)' : 'Archived (past)'),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) {
                          status = v;
                          formTickNotifier.value++;
                        }
                      },
                    ),
                    const SizedBox(height: 14),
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
                              firstDate: DateTime(2023),
                              lastDate: DateTime(2032),
                            );
                            if (picked != null) {
                              final iso = _fmtIso(picked);
                              if (!skiDays.contains(iso)) {
                                skiDays.add(iso);
                                skiDays.sort();
                                formTickNotifier.value++;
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
                                      formTickNotifier.value++;
                                    }
                                  : null,
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      key: const Key('edit_camp_code_input'),
                      controller: codeCtrl,
                      decoration: InputDecoration(
                        labelText: s.isRo
                            ? 'Cod invitație instructori'
                            : 'Instructor invite code',
                        prefixIcon: const Icon(Icons.key_rounded),
                      ),
                    ),
                    const SizedBox(height: 10),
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
                      subtitle: Text(_fmtIso(inviteExpiry.toLocal())),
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
                            formTickNotifier.value++;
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
                              title: Text(
                                s.isRo ? 'Ștergi definitiv tabăra?' : 'Delete camp permanently?',
                              ),
                              content: Text(
                                s.isRo
                                    ? 'Sigur vrei să ștergi „${camp.name}” cu toți participanții, grupele și urcările ei? Acțiunea nu poate fi anulată.'
                                    : 'Are you sure you want to permanently delete "${camp.name}" and all its students, groups, and lift events?',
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
                                  child: Text(s.isRo ? 'Șterge' : 'Delete'),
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
                        label: Text(s.isRo ? 'Șterge tabăra' : 'Delete camp'),
                      ),
                    ],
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
    formTickNotifier.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final user = ref.watch(currentUserProvider).valueOrNull;
    final activeCampId = ref.watch(activeCampIdProvider);
    final bundleAsync = ref.watch(campBundleByIdProvider(widget.campId));
    final allPendingRequests =
        ref.watch(visiblePendingRequestsProvider).valueOrNull ?? const <AppUser>[];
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
                child: Text(
                  s.isRo ? 'Tabăra nu a fost găsită.' : 'Camp not found.',
                ),
              ),
            ),
          );
        }

        final camp = bundle.camp;
        final canManage = camp.isManagedBy(user);
        if (canManage && camp.joinCode.isNotEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _loadInviteExpiry(camp.joinCode);
          });
        }

        final timeState = CampLogic.classifyCampTime(camp);
        final isCurrentActive = activeCampId == camp.id;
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
                              _statusLabel(camp, timeState, s.isRo),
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
                                  message:
                                      s.isRo ? 'Editează tabăra' : 'Edit camp',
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
                              _campTypeLabel(camp.campType, s.isRo),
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
                                : '${camp.skiDays.first} → ${camp.skiDays.last}',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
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
                            label: s.isRo ? 'Elevi' : 'Students',
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _BentoCountTile(
                            value: '${bundle.groups.length}',
                            label: s.isRo ? 'Grupe' : 'Groups',
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _BentoCountTile(
                            value: '${bundle.cards.length}',
                            label: s.isRo ? 'Cartele' : 'Cards',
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
                      icon: Icon(
                        isCurrentActive
                            ? Icons.check_circle_rounded
                            : Icons.groups_rounded,
                      ),
                      label: Text(
                        isCurrentActive
                            ? (s.isRo
                                ? 'Tabără activă ✓ · Mergi la Grupa Mea'
                                : 'Active camp ✓ · Go to My Group')
                            : (s.isRo
                                ? 'Deschide în Grupa Mea'
                                : 'Open in My Group'),
                      ),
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
                              titleOverride: s.isRo
                                  ? 'Instructori în așteptare (${campPending.length})'
                                  : 'Pending Instructors (${campPending.length})',
                              subtitleOverride: s.isRo
                                  ? 'Au introdus codul acestei tabere și așteaptă aprobarea ta.'
                                  : 'Entered this camp code and are waiting for your approval.',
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
                            s.isRo ? 'Informații & Program' : 'Info & Schedule',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: primary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (camp.skiDays.isNotEmpty)
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: camp.skiDays
                                  .map(
                                    (d) => Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppTheme.surfaceAltColor(context),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.calendar_today_outlined,
                                            size: 12,
                                            color: muted,
                                          ),
                                          const SizedBox(width: 5),
                                          Text(
                                            d,
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: _MiniStatTile(
                                  label: s.isRo
                                      ? 'Preț/pct Adulți'
                                      : 'Adult RON/pt',
                                  value:
                                      '${camp.pricing.fixedPointPriceAdult.toStringAsFixed(2)} RON',
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _MiniStatTile(
                                  label: s.isRo
                                      ? 'Preț/pct Copii'
                                      : 'Child RON/pt',
                                  value:
                                      '${camp.pricing.fixedPointPriceChild.toStringAsFixed(2)} RON',
                                ),
                              ),
                            ],
                          ),
                          if (canManage && camp.joinCode.isNotEmpty) ...[
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Divider(height: 1, color: border),
                            ),
                            Row(
                              children: [
                                Icon(
                                  Icons.key_rounded,
                                  size: 18,
                                  color: primary,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${s.isRo ? 'Cod invitație' : 'Invite code'}: ${camp.joinCode}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                      if (_inviteExpiry != null)
                                        Text(
                                          '${s.isRo ? 'Expiră' : 'Expires'}: ${_fmtIso(_inviteExpiry!.toLocal())}',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: muted,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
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
                                          s.isRo
                                              ? 'Cod copiat: ${camp.joinCode}'
                                              : 'Code copied: ${camp.joinCode}',
                                        ),
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.copy_rounded, size: 15),
                                  label: Text(s.isRo ? 'Copiază' : 'Copy'),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // 4. Groups & Students
                    Text(
                      '${s.isRo ? 'Grupe' : 'Groups'} (${bundle.groups.length})',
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
                          s.isRo
                              ? 'Nu există grupe create încă în această tabără.'
                              : 'No ski groups created in this camp yet.',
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
                                title: Text(
                                  grp.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14.5,
                                  ),
                                ),
                                subtitle: Text(
                                  '${grp.instructorName} · ${members.length} ${s.isRo ? 'elevi' : 'students'}',
                                  style: TextStyle(fontSize: 12, color: muted),
                                ),
                                children: members.isEmpty
                                    ? [
                                        Padding(
                                          padding: const EdgeInsets.fromLTRB(
                                              16, 0, 16, 14),
                                          child: Text(
                                            s.isRo
                                                ? 'Niciun elev alocat încă.'
                                                : 'No students assigned yet.',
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
                                                  s.isRo
                                                      ? 'Fără telefon'
                                                      : 'No phone',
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
                                '${s.isRo ? 'Participanți nealocați' : 'Unassigned participants'} (${unassigned.length})',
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
                          '${s.isRo ? 'Instructori' : 'Instructors'} (${campInstructors.length})',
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
                                  s.isRo
                                      ? 'Responsabili (${camp.managerIds.length})'
                                      : 'Managers (${camp.managerIds.length})',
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
                                  s.isRo
                                      ? 'Înrolați (${camp.instructorIds.length})'
                                      : 'Enrolled (${camp.instructorIds.length})',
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
                                  s.isRo
                                      ? '${camp.instructorIds.length} instructori înrolați în aplicație.'
                                      : '${camp.instructorIds.length} instructors enrolled in app.',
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
                                        title: Text(
                                          instr.fullName,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 14.5,
                                          ),
                                        ),
                                        subtitle: Text(
                                          [
                                            if (instr.currentGroupName !=
                                                    null &&
                                                instr.currentGroupName!
                                                    .isNotEmpty)
                                              '${s.isRo ? 'Grupa' : 'Group'}: ${instr.currentGroupName}',
                                            if (enrolled)
                                              (s.isRo
                                                  ? 'Înrolat în app'
                                                  : 'App enrolled'),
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

class _MiniStatTile extends StatelessWidget {
  final String label;
  final String value;

  const _MiniStatTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final primary = AppTheme.accentPrimary(context);
    final muted = AppTheme.mutedText(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: primary.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: muted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: primary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
